import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';

class _FakeAuthService extends FirebaseAuthService {
  _FakeAuthService(this.user);

  AuthUser? user;

  @override
  AuthUser? get currentUser => user;
}

class _FakeFirestoreService extends FirestoreService {
  final Map<String, Map<String, dynamic>> documents =
      <String, Map<String, dynamic>>{};

  Map<String, Object?>? lastUpdate;
  final List<Map<String, Object?>> mergePayloads = <Map<String, Object?>>[];

  bool throwNotFoundOnMissingUpdate = false;
  void Function()? afterGet;
  void Function()? beforeMerge;

  @override
  Future<T?> getDocument<T>({
    required String collection,
    required String documentId,
    required FirestoreFromJson<T> fromJson,
  }) async {
    afterGet?.call();
    final data = documents['$collection/$documentId'];
    return data == null
        ? null
        : fromJson(Map<String, dynamic>.of(data), documentId);
  }

  @override
  Future<void> updateDocument({
    required String collection,
    required String documentId,
    required Map<String, Object?> data,
  }) async {
    final key = '$collection/$documentId';
    if (throwNotFoundOnMissingUpdate && !documents.containsKey(key)) {
      throw const FirestoreException(
        type: FirestoreFailureType.notFound,
        message: 'The requested document was not found.',
      );
    }

    lastUpdate = Map<String, Object?>.of(data);
    final current = documents[key] ?? <String, dynamic>{};
    current.addAll(data);
    documents[key] = current;
  }

  @override
  Future<void> mergeDocument({
    required String collection,
    required String documentId,
    required Map<String, Object?> data,
  }) async {
    beforeMerge?.call();
    mergePayloads.add(Map<String, Object?>.of(data));
    final key = '$collection/$documentId';
    final current = documents[key] ?? <String, dynamic>{};
    current.addAll(data);
    documents[key] = current;
  }
}

void main() {
  group('ProfileRepositoryImpl preferences', () {
    late _FakeAuthService authService;
    late _FakeFirestoreService firestoreService;
    late ProfileRepositoryImpl repository;

    setUp(() {
      authService = _FakeAuthService(
        const AuthUser(uid: 'user-1', email: 'ada@example.com'),
      );
      firestoreService = _FakeFirestoreService();
      repository = ProfileRepositoryImpl(
        authService: authService,
        firestoreService: firestoreService,
      );
    });

    test('returns safe defaults when no profile document exists', () async {
      final profile = await repository.loadPreferences('user-1');

      expect(profile.dietaryPattern, DietaryPattern.notSpecified);
      expect(profile.nutritionFocus, NutritionFocus.notSpecified);
      expect(profile.allergens, isEmpty);
      expect(profile.activityLevel, ActivityLevel.notSpecified);
      expect(profile.dailyTargets.hasAnyTarget, isFalse);
      expect(profile.languageCode, 'en');
      expect(profile.notificationsEnabled, isFalse);
    });

    test(
      'restores saved preference fields and ignores malformed values',
      () async {
        firestoreService.documents['users/user-1'] = <String, dynamic>{
          'uid': 'user-1',
          'email': 'ada@example.com',
          'displayName': 'Ada',
          'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
          'dietaryPattern': 'vegan',
          'dietaryGoal': 'proteinAware',
          'allergens': <Object>['Peanuts', 'Dairy', 3],
          'activityLevel': 'veryActive',
          'dailyNutritionTargets': <String, Object?>{
            'calories': 2200,
            'proteinGrams': 140.0,
            'carbohydrateGrams': null,
            'fatGrams': 70,
          },
          'languageCode': 'ar',
          'notificationsEnabled': true,
          'age': -2,
        };

        final profile = await repository.loadPreferences('user-1');

        expect(profile.dietaryPattern, DietaryPattern.vegan);
        expect(profile.nutritionFocus, NutritionFocus.proteinAware);
        expect(profile.allergens, <String>['Peanuts', 'Dairy']);
        expect(profile.activityLevel, ActivityLevel.veryActive);
        expect(profile.dailyTargets.calories, 2200);
        expect(profile.dailyTargets.proteinGrams, 140);
        expect(profile.dailyTargets.carbohydrateGrams, isNull);
        expect(profile.dailyTargets.fatGrams, 70);
        expect(profile.languageCode, 'ar');
        expect(profile.notificationsEnabled, isTrue);
        expect(profile.age, isNull);
      },
    );

    test('saves preferences without touching identity fields', () async {
      firestoreService.documents['users/user-1'] = <String, dynamic>{
        'uid': 'user-1',
        'email': 'ada@example.com',
        'displayName': 'Ada',
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      };

      await repository.savePreferences(
        'user-1',
        const UserProfile(
          dietaryPattern: DietaryPattern.vegetarian,
          nutritionFocus: NutritionFocus.balanced,
          allergens: <String>['Gluten'],
          activityLevel: ActivityLevel.moderatelyActive,
          dailyTargets: DailyNutritionTargets(calories: 2000),
          languageCode: 'ar',
          notificationsEnabled: true,
        ),
      );

      expect(firestoreService.lastUpdate, isNotNull);
      expect(firestoreService.lastUpdate!.containsKey('uid'), isFalse);
      expect(firestoreService.lastUpdate!.containsKey('email'), isFalse);
      expect(firestoreService.lastUpdate!.containsKey('displayName'), isFalse);
      expect(firestoreService.lastUpdate!.containsKey('createdAt'), isFalse);
      expect(firestoreService.lastUpdate!['dietaryPattern'], 'vegetarian');
      expect(firestoreService.lastUpdate!['dietaryGoal'], 'balanced');
      expect(firestoreService.lastUpdate!['allergens'], <String>['Gluten']);
      expect(firestoreService.lastUpdate!['activityLevel'], 'moderatelyActive');
      expect(firestoreService.lastUpdate!['languageCode'], 'ar');
      expect(firestoreService.lastUpdate!['notificationsEnabled'], isTrue);
      expect(firestoreService.documents['users/user-1']?['displayName'], 'Ada');
    });

    test('rejects writes for a different authenticated user', () async {
      await expectLater(
        repository.savePreferences('user-2', const UserProfile()),
        throwsA(isA<FirestoreException>()),
      );
    });

    test(
      'provisions a missing profile with identity and all preferences',
      () async {
        firestoreService.throwNotFoundOnMissingUpdate = true;

        await repository.savePreferences(
          'user-1',
          const UserProfile(
            age: 31,
            dietaryPattern: DietaryPattern.omnivore,
            nutritionFocus: NutritionFocus.generalWellness,
            allergens: <String>['Fish'],
            activityLevel: ActivityLevel.extremelyActive,
            dailyTargets: DailyNutritionTargets(
              calories: 2400,
              proteinGrams: 150,
              carbohydrateGrams: 260,
              fatGrams: 75,
            ),
            languageCode: 'ar',
            notificationsEnabled: true,
          ),
        );

        expect(firestoreService.mergePayloads, hasLength(1));
        final payload = firestoreService.mergePayloads.single;
        expect(payload['uid'], 'user-1');
        expect(payload['email'], 'ada@example.com');
        expect(payload['createdAt'], isA<FieldValue>());
        expect(payload['dietaryGoal'], 'generalWellness');
        expect(payload['activityLevel'], 'extremelyActive');
        expect(payload['age'], 31);
        expect(payload['dailyNutritionTargets'], <String, Object?>{
          'calories': 2400,
          'proteinGrams': 150.0,
          'carbohydrateGrams': 260.0,
          'fatGrams': 75.0,
        });
      },
    );

    test('does not provision a document after the account changes', () async {
      firestoreService.throwNotFoundOnMissingUpdate = true;
      firestoreService.afterGet = () {
        authService.user = const AuthUser(uid: 'user-2');
      };

      await expectLater(
        repository.savePreferences(
          'user-1',
          const UserProfile(dietaryPattern: DietaryPattern.vegan),
        ),
        throwsA(
          isA<FirestoreException>().having(
            (error) => error.type,
            'type',
            FirestoreFailureType.permissionDenied,
          ),
        ),
      );

      expect(firestoreService.mergePayloads, isEmpty);
    });
  });
}
