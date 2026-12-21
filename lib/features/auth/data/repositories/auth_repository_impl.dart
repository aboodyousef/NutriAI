import 'dart:async';

import 'package:nutriai/core/firebase/exceptions/auth_exception.dart';
import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/data/mappers/account_profile_mapper.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/domain/entities/auth_session.dart';
import 'package:nutriai/features/auth/domain/repositories/auth_repository.dart';

/// Firebase-backed implementation of [AuthRepository].
///
/// Authentication failures are propagated as user-safe `AuthException` values
/// by [FirebaseAuthService]. Profile provisioning is best-effort: a valid
/// authenticated session is never discarded because the secondary Firestore
/// operation failed. [ensureUserProfile] exposes the same reconciliation step so
/// the presentation layer can restore a cold-start profile or retry a partial
/// failure.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required FirebaseAuthService authService,
    required FirestoreService firestoreService,
  }) : _authService = authService,
       _firestoreService = firestoreService;

  static const String _usersCollection = 'users';
  static const Duration _profileSyncTimeout = Duration(seconds: 8);
  static const String _profileUpdateErrorMessage =
      'Could not update your profile. Check your connection and try again.';

  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  @override
  AuthUser? get currentUser => _authService.currentUser;

  @override
  Stream<AuthUser?> get authStateChanges => _authService.authStateChanges;

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final user = await _authService.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final profile = await _reconcileProfile(user);

    return AuthSession(
      user: user,
      profile: profile,
      profileSynced: profile != null,
    );
  }

  @override
  Future<AuthSession> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final user = await _authService.registerWithEmailAndPassword(
      email: email,
      password: password,
      displayName: displayName,
    );
    final profile = await _reconcileProfile(
      user,
      preferredDisplayName: displayName,
    );

    return AuthSession(
      user: user,
      profile: profile,
      profileSynced: profile != null,
    );
  }

  @override
  Future<void> signOut() => _authService.signOut();

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _authService.sendPasswordResetEmail(email: email);
  }

  @override
  Future<AccountProfile?> ensureUserProfile() async {
    final user = _authService.currentUser;

    if (user == null) {
      return null;
    }

    return _reconcileProfile(user);
  }

  @override
  Future<AccountProfile?> updateProfileDisplayName(String displayName) async {
    final user = _authService.currentUser;
    final trimmedName = displayName.trim();

    if (user == null) {
      throw const AuthException(
        type: AuthFailureType.sessionExpired,
        message: 'Sign in again to update your profile.',
      );
    }

    if (trimmedName.isEmpty) {
      throw const AuthException(
        type: AuthFailureType.unknown,
        message: 'Enter a name before saving.',
      );
    }

    late final AccountProfile? profile;

    try {
      profile = await _reconcileProfileOrThrow(
        user,
        preferredDisplayName: trimmedName,
        overwriteDisplayName: true,
      ).timeout(_profileSyncTimeout);
    } on FirestoreException catch (error) {
      throw AuthException(
        type: AuthFailureType.unknown,
        message: error.message,
      );
    } catch (_) {
      throw const AuthException(
        type: AuthFailureType.unknown,
        message: _profileUpdateErrorMessage,
      );
    }

    if (profile == null) {
      throw const AuthException(
        type: AuthFailureType.unknown,
        message: _profileUpdateErrorMessage,
      );
    }

    try {
      await _authService.updateDisplayName(displayName: trimmedName);
    } catch (_) {
      // The Firestore profile write already succeeded. Firebase Auth's display
      // name is a fallback identity only, so it must not turn a successful
      // profile edit into a failure.
    }

    return profile;
  }

  /// Read-first profile reconciliation with a failure-safe result.
  ///
  /// Returns `null` when Firestore could not be read or written. The caller
  /// keeps the authenticated session and exposes a non-blocking sync warning.
  Future<AccountProfile?> _reconcileProfile(
    AuthUser user, {
    String? preferredDisplayName,
    bool overwriteDisplayName = false,
  }) async {
    try {
      return await _reconcileProfileOrThrow(
        user,
        preferredDisplayName: preferredDisplayName,
        overwriteDisplayName: overwriteDisplayName,
      ).timeout(_profileSyncTimeout);
    } on TimeoutException {
      return null;
    } on FirestoreException {
      return null;
    } catch (_) {
      // Firestore is a secondary system for authentication. Unexpected plugin
      // or conversion failures must not discard an otherwise valid session.
      return null;
    }
  }

  /// Reads `users/{uid}`, preserves existing user-entered values, backfills
  /// missing account fields, and creates the document when absent.
  Future<AccountProfile?> _reconcileProfileOrThrow(
    AuthUser user, {
    String? preferredDisplayName,
    bool overwriteDisplayName = false,
  }) async {
    final existingData = await _firestoreService
        .getDocument<Map<String, dynamic>>(
          collection: _usersCollection,
          documentId: user.uid,
          fromJson: (data, documentId) => data,
        );

    final authEmail = user.email?.trim() ?? '';
    final requestedName = (preferredDisplayName ?? user.displayName ?? '')
        .trim();

    if (existingData == null) {
      await _firestoreService.createDocument<Map<String, dynamic>>(
        collection: _usersCollection,
        documentId: user.uid,
        data: newAccountProfilePayload(
          uid: user.uid,
          email: authEmail,
          displayName: requestedName,
        ),
        toJson: (data) => data,
      );

      return AccountProfile(
        uid: user.uid,
        email: authEmail,
        displayName: requestedName,
      );
    }

    final existingProfile = accountProfileFromFirestore(existingData, user.uid);
    final updates = <String, Object?>{};

    if (overwriteDisplayName &&
        requestedName.isNotEmpty &&
        existingProfile.displayName != requestedName) {
      updates['displayName'] = requestedName;
    } else if (!existingProfile.hasDisplayName && requestedName.isNotEmpty) {
      updates['displayName'] = requestedName;
    }

    if (authEmail.isNotEmpty && existingProfile.email != authEmail) {
      updates['email'] = authEmail;
    }

    if (updates.isEmpty) {
      return existingProfile;
    }

    await _firestoreService.updateDocument(
      collection: _usersCollection,
      documentId: user.uid,
      data: updates,
    );

    return existingProfile.copyWith(
      email: updates.containsKey('email')
          ? updates['email'] as String
          : existingProfile.email,
      displayName: updates.containsKey('displayName')
          ? updates['displayName'] as String
          : existingProfile.displayName,
    );
  }
}
