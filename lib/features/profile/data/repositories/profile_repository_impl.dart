import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/features/profile/data/mappers/user_profile_mapper.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'package:nutriai/features/profile/domain/repositories/profile_repository.dart';

/// Firestore-backed profile preference store.
///
/// Preferences are fields on the existing `users/{uid}` document, so they are
/// reconciled with the account profile without creating a second profile
/// collection. Identity fields are never written by this repository.
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    required FirebaseAuthService authService,
    required FirestoreService firestoreService,
  }) : _authService = authService,
       _firestoreService = firestoreService;

  static const String _usersCollection = 'users';
  static const Duration _timeout = Duration(seconds: 8);

  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  @override
  Future<UserProfile> loadPreferences(String uid) async {
    _assertOwner(uid);

    try {
      final data = await _firestoreService
          .getDocument<Map<String, dynamic>>(
            collection: _usersCollection,
            documentId: uid,
            fromJson: (data, documentId) => data,
          )
          .timeout(_timeout);

      if (data == null) {
        return const UserProfile();
      }

      return userProfileFromFirestore(data);
    } on FirestoreException {
      rethrow;
    } on TimeoutException {
      throw const FirestoreException(
        type: FirestoreFailureType.deadlineExceeded,
        message: 'Loading your preferences timed out. Please try again.',
      );
    } catch (_) {
      throw const FirestoreException(
        type: FirestoreFailureType.unknown,
        message: 'Could not load your preferences. Please try again.',
      );
    }
  }

  @override
  Future<void> savePreferences(String uid, UserProfile preferences) async {
    _assertOwner(uid);

    final payload = userProfileToFirestore(preferences);

    try {
      await _firestoreService
          .updateDocument(
            collection: _usersCollection,
            documentId: uid,
            data: payload,
          )
          .timeout(_timeout);
    } on FirestoreException catch (error) {
      if (error.type != FirestoreFailureType.notFound) {
        rethrow;
      }

      await _saveWhenProfileDocumentIsMissing(uid, payload);
    } on TimeoutException {
      throw const FirestoreException(
        type: FirestoreFailureType.deadlineExceeded,
        message: 'Saving your preferences timed out. Please try again.',
      );
    } catch (_) {
      throw const FirestoreException(
        type: FirestoreFailureType.unknown,
        message: 'Could not save your preferences. Please try again.',
      );
    }
  }

  /// Provisions a missing `users/{uid}` document without overwriting existing
  /// identity or preference fields.
  Future<void> _saveWhenProfileDocumentIsMissing(
    String uid,
    Map<String, Object?> preferences,
  ) async {
    _assertOwner(uid);

    final existing = await _firestoreService
        .getDocument<Map<String, dynamic>>(
          collection: _usersCollection,
          documentId: uid,
          fromJson: (data, documentId) => data,
        )
        .timeout(_timeout);

    if (existing != null) {
      await _firestoreService
          .updateDocument(
            collection: _usersCollection,
            documentId: uid,
            data: preferences,
          )
          .timeout(_timeout);
      return;
    }

    // Re-check ownership after the asynchronous read before provisioning.
    _assertOwner(uid);
    final user = _authService.currentUser;
    if (user == null || user.uid != uid) {
      throw const FirestoreException(
        type: FirestoreFailureType.permissionDenied,
        message: 'Your account changed before preferences could be saved.',
      );
    }

    await _firestoreService
        .mergeDocument(
          collection: _usersCollection,
          documentId: uid,
          data: <String, Object?>{
            'uid': uid,
            'email': user.email ?? '',
            'displayName': user.displayName ?? '',
            'createdAt': FieldValue.serverTimestamp(),
            ...preferences,
          },
        )
        .timeout(_timeout);
  }

  void _assertOwner(String uid) {
    final user = _authService.currentUser;

    if (user == null) {
      throw const FirestoreException(
        type: FirestoreFailureType.unauthenticated,
        message: 'Sign in to load or save your preferences.',
      );
    }

    if (user.uid != uid) {
      throw const FirestoreException(
        type: FirestoreFailureType.permissionDenied,
        message: 'Your account changed before preferences could be saved.',
      );
    }
  }
}
