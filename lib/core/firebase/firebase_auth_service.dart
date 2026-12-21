import 'package:firebase_auth/firebase_auth.dart';

import 'exceptions/auth_exception.dart';
import 'models/auth_user.dart';

/// Reusable wrapper around Firebase Authentication.
///
/// Feature code should depend on this service instead of calling the Firebase
/// Auth SDK directly. Failures are translated into [AuthException] values with
/// messages that are safe to show to users.
///
/// Firebase must be initialized by the application bootstrap before any method
/// that talks to the SDK is used. The underlying [FirebaseAuth] instance is
/// resolved lazily, so merely constructing the service does not require an
/// initialized Firebase app. Tests can inject a prepared [FirebaseAuth]
/// instance instead.
class FirebaseAuthService {
  FirebaseAuthService({FirebaseAuth? auth}) : _auth = auth;

  final FirebaseAuth? _auth;

  FirebaseAuth get _firebaseAuth => _auth ?? FirebaseAuth.instance;

  /// The currently signed-in user, or `null` when no user is signed in.
  ///
  /// Throws an [AuthException] when Firebase Authentication is unavailable.
  AuthUser? get currentUser {
    try {
      final user = _firebaseAuth.currentUser;

      return user == null ? null : _toAuthUser(user);
    } on FirebaseException catch (error) {
      throw AuthException.fromCode(error.code);
    }
  }

  /// Emits the current user and every subsequent sign-in or sign-out event.
  ///
  /// Stream errors caused by Firebase Authentication are surfaced as
  /// [AuthException].
  Stream<AuthUser?> get authStateChanges async* {
    try {
      await for (final user in _firebaseAuth.authStateChanges()) {
        yield user == null ? null : _toAuthUser(user);
      }
    } on FirebaseException catch (error) {
      throw AuthException.fromCode(error.code);
    }
  }

  /// Registers a new account with an email address and password.
  ///
  /// When [displayName] is supplied, it is also persisted on the Firebase Auth
  /// profile. That update is best-effort: the account already exists at that
  /// point, so a display-name failure must not turn a successful registration
  /// into an error.
  ///
  /// Returns the newly authenticated user. Throws an [AuthException] when the
  /// email is invalid, already in use, or the password is rejected.
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;

      if (user == null) {
        throw AuthException.fromCode('unknown');
      }

      final name = displayName?.trim() ?? '';
      if (name.isEmpty) {
        return _toAuthUser(user);
      }

      try {
        await user.updateDisplayName(name);
        await user.reload();
      } catch (_) {
        // The account already exists, so a profile-display-name failure must
        // not turn a successful registration into an error. The data layer
        // still receives the name for the Firestore user document.
      }

      return _toAuthUser(user);
    } on FirebaseException catch (error) {
      throw AuthException.fromCode(error.code);
    }
  }

  /// Updates the Firebase Auth display name for the signed-in account.
  ///
  /// Firestore remains the profile source of truth. This method keeps the
  /// Firebase Auth fallback coherent after a profile name edit, but callers may
  /// treat a failure as non-fatal once the Firestore write has succeeded.
  ///
  /// Throws an [AuthException] when there is no signed-in user or the update
  /// cannot be completed.
  Future<void> updateDisplayName({required String displayName}) async {
    try {
      final user = _firebaseAuth.currentUser;

      if (user == null) {
        throw AuthException.fromCode('user-token-expired');
      }

      await user.updateDisplayName(displayName.trim());
      await user.reload();
    } on FirebaseException catch (error) {
      throw AuthException.fromCode(error.code);
    }
  }

  /// Signs in an existing account with an email address and password.
  ///
  /// Returns the authenticated user. Throws an [AuthException] when the
  /// credentials are invalid or the account cannot sign in.
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      return _userFromCredential(credential);
    } on FirebaseException catch (error) {
      throw AuthException.fromCode(error.code);
    }
  }

  /// Signs the current user out of the application.
  ///
  /// Throws an [AuthException] when Firebase Authentication cannot complete
  /// the sign-out request.
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on FirebaseException catch (error) {
      throw AuthException.fromCode(error.code);
    }
  }

  /// Sends a password reset email to [email].
  ///
  /// Throws an [AuthException] when the email is invalid or the request cannot
  /// be completed.
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseException catch (error) {
      throw AuthException.fromCode(error.code);
    }
  }

  AuthUser _userFromCredential(UserCredential credential) {
    final user = credential.user;

    if (user == null) {
      throw AuthException.fromCode('unknown');
    }

    return _toAuthUser(user);
  }

  AuthUser _toAuthUser(User user) {
    final metadata = user.metadata;

    return AuthUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
      creationTime: metadata.creationTime,
      lastSignInTime: metadata.lastSignInTime,
    );
  }
}
