import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/firebase/exceptions/auth_exception.dart';
import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/data/repositories/auth_repository_impl.dart';

class _FakeAuthService extends FirebaseAuthService {
  _FakeAuthService(this.user);

  AuthUser? user;
  String? updatedDisplayName;

  @override
  AuthUser? get currentUser => user;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final current = user ?? AuthUser(uid: 'user-1', email: email);
    user = current;
    return current;
  }

  @override
  Future<void> updateDisplayName({required String displayName}) async {
    updatedDisplayName = displayName;
    final current = user;
    if (current != null) {
      user = AuthUser(
        uid: current.uid,
        email: current.email,
        displayName: displayName,
        photoUrl: current.photoUrl,
        emailVerified: current.emailVerified,
        creationTime: current.creationTime,
        lastSignInTime: current.lastSignInTime,
      );
    }
  }
}

class _FakeFirestoreService extends FirestoreService {
  final Map<String, Map<String, dynamic>> documents =
      <String, Map<String, dynamic>>{};
  final List<Map<String, Object?>> updates = <Map<String, Object?>>[];

  bool failReads = false;
  bool failWrites = false;

  @override
  Future<T?> getDocument<T>({
    required String collection,
    required String documentId,
    required FirestoreFromJson<T> fromJson,
  }) async {
    if (failReads) {
      throw const FirestoreException(
        type: FirestoreFailureType.unavailable,
        message: 'Test read failure.',
      );
    }

    final data = documents['$collection/$documentId'];
    return data == null
        ? null
        : fromJson(Map<String, dynamic>.of(data), documentId);
  }

  @override
  Future<String> createDocument<T>({
    required String collection,
    String? documentId,
    required T data,
    required FirestoreToJson<T> toJson,
  }) async {
    if (failWrites) {
      throw const FirestoreException(
        type: FirestoreFailureType.unavailable,
        message: 'Test write failure.',
      );
    }

    final id = documentId ?? 'generated-id';
    documents['$collection/$id'] = toJson(data);
    return id;
  }

  @override
  Future<void> updateDocument({
    required String collection,
    required String documentId,
    required Map<String, Object?> data,
  }) async {
    if (failWrites) {
      throw const FirestoreException(
        type: FirestoreFailureType.unavailable,
        message: 'Test write failure.',
      );
    }

    updates.add(Map<String, Object?>.of(data));
    final key = '$collection/$documentId';
    final current = documents[key] ?? <String, dynamic>{};
    current.addAll(data);
    documents[key] = current;
  }
}

void main() {
  group('AuthRepositoryImpl profile reconciliation', () {
    late _FakeAuthService authService;
    late _FakeFirestoreService firestoreService;
    late AuthRepositoryImpl repository;

    setUp(() {
      authService = _FakeAuthService(
        const AuthUser(
          uid: 'user-1',
          email: 'auth@example.com',
          displayName: 'Auth Name',
        ),
      );
      firestoreService = _FakeFirestoreService();
      repository = AuthRepositoryImpl(
        authService: authService,
        firestoreService: firestoreService,
      );
    });

    test('creates a missing profile with the authenticated identity', () async {
      final profile = await repository.ensureUserProfile();

      expect(profile?.uid, 'user-1');
      expect(profile?.email, 'auth@example.com');
      expect(profile?.displayName, 'Auth Name');
      expect(firestoreService.documents['users/user-1']?['uid'], 'user-1');
      expect(
        firestoreService.documents['users/user-1']?['createdAt'],
        isNotNull,
      );
    });

    test(
      'preserves user-entered names while backfilling the auth email',
      () async {
        firestoreService.documents['users/user-1'] = <String, dynamic>{
          'uid': 'user-1',
          'email': 'old@example.com',
          'displayName': 'Chef Ada',
          'createdAt': null,
        };

        final profile = await repository.ensureUserProfile();

        expect(profile?.displayName, 'Chef Ada');
        expect(profile?.email, 'auth@example.com');
        expect(firestoreService.updates, hasLength(1));
        expect(firestoreService.updates.single, <String, Object?>{
          'email': 'auth@example.com',
        });
      },
    );

    test(
      'does not overwrite saved preferences during reconciliation',
      () async {
        final savedPreferences = <String, Object?>{
          'dietaryPattern': 'vegan',
          'dietaryGoal': 'proteinAware',
          'allergens': <String>['Peanuts'],
          'activityLevel': 'veryActive',
          'dailyNutritionTargets': <String, Object?>{
            'calories': 2200,
            'proteinGrams': 140.0,
          },
          'languageCode': 'ar',
          'notificationsEnabled': true,
        };
        firestoreService.documents['users/user-1'] = <String, dynamic>{
          'uid': 'user-1',
          'email': 'auth@example.com',
          'displayName': 'Chef Ada',
          'createdAt': null,
          ...savedPreferences,
        };

        final profile = await repository.ensureUserProfile();

        expect(profile?.displayName, 'Chef Ada');
        expect(firestoreService.updates, isEmpty);
        for (final entry in savedPreferences.entries) {
          expect(
            firestoreService.documents['users/user-1']?[entry.key],
            entry.value,
          );
        }
      },
    );

    test(
      'returns null without throwing when Firestore is unavailable',
      () async {
        firestoreService.failReads = true;

        final profile = await repository.ensureUserProfile();

        expect(profile, isNull);
      },
    );

    test(
      'sign-in keeps the session when profile reconciliation fails',
      () async {
        firestoreService.failReads = true;

        final session = await repository.signIn(
          email: 'auth@example.com',
          password: 'secret123',
        );

        expect(session.user.uid, 'user-1');
        expect(session.profile, isNull);
        expect(session.profileSynced, isFalse);
      },
    );

    test('updates a profile display name and best-effort auth name', () async {
      firestoreService.documents['users/user-1'] = <String, dynamic>{
        'uid': 'user-1',
        'email': 'auth@example.com',
        'displayName': 'Auth Name',
        'createdAt': null,
      };

      final profile = await repository.updateProfileDisplayName('Ada Lovelace');

      expect(profile?.displayName, 'Ada Lovelace');
      expect(
        firestoreService.documents['users/user-1']?['displayName'],
        'Ada Lovelace',
      );
      expect(authService.updatedDisplayName, 'Ada Lovelace');
    });

    test(
      'surfaces a user-safe exception when name persistence fails',
      () async {
        firestoreService.documents['users/user-1'] = <String, dynamic>{
          'uid': 'user-1',
          'email': 'auth@example.com',
          'displayName': 'Auth Name',
        };
        firestoreService.failWrites = true;

        await expectLater(
          repository.updateProfileDisplayName('Ada Lovelace'),
          throwsA(isA<AuthException>()),
        );
      },
    );
  });
}
