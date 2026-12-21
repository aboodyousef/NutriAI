import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/meal_history/data/repositories/meal_repository_impl.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository_exception.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

typedef _Document = ({Map<String, dynamic> data, String id});

class _FakeAuthService extends FirebaseAuthService {
  _FakeAuthService(this.user);

  AuthUser? user;

  @override
  AuthUser? get currentUser => user;
}

class _QueryCall {
  const _QueryCall(
    this.name, {
    this.positional = const <Object?>[],
    this.named = const <String, Object?>{},
  });

  final String name;
  final List<Object?> positional;
  final Map<String, Object?> named;

  Object? namedValue(String name) => named[name];
}

/// Records Firestore query calls without needing an initialized Firebase app.
class _RecordingQuery implements FirestoreQuery {
  final List<_QueryCall> calls = <_QueryCall>[];

  @override
  FirestoreQuery where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    calls.add(
      _QueryCall(
        'where',
        positional: <Object?>[field],
        named: <String, Object?>{
          'isEqualTo': isEqualTo,
          'isNotEqualTo': isNotEqualTo,
          'isLessThan': isLessThan,
          'isLessThanOrEqualTo': isLessThanOrEqualTo,
          'isGreaterThan': isGreaterThan,
          'isGreaterThanOrEqualTo': isGreaterThanOrEqualTo,
          'arrayContains': arrayContains,
          'arrayContainsAny': arrayContainsAny,
          'whereIn': whereIn,
          'whereNotIn': whereNotIn,
          'isNull': isNull,
        },
      ),
    );

    return this;
  }

  @override
  FirestoreQuery orderBy(Object field, {bool descending = false}) {
    calls.add(
      _QueryCall(
        'orderBy',
        positional: <Object?>[field],
        named: <String, Object?>{'descending': descending},
      ),
    );

    return this;
  }

  @override
  FirestoreQuery startAfter(Iterable<Object?> values) {
    calls.add(_QueryCall('startAfter', positional: <Object?>[values]));

    return this;
  }

  @override
  FirestoreQuery limit(int limit) {
    calls.add(_QueryCall('limit', positional: <Object?>[limit]));

    return this;
  }
}

class _FakeFirestoreService extends FirestoreService {
  final Map<String, Map<String, dynamic>> documents =
      <String, Map<String, dynamic>>{};
  final List<String> createdCollections = <String>[];
  final List<String> createdIds = <String>[];
  final List<Map<String, Object?>> createdPayloads = <Map<String, Object?>>[];
  final List<String> updatedCollections = <String>[];
  final List<String> updatedIds = <String>[];
  final List<Map<String, Object?>> updatedPayloads = <Map<String, Object?>>[];
  final List<String> deletedCollections = <String>[];
  final List<String> deletedIds = <String>[];
  final List<String> readCollections = <String>[];
  final List<String> readIds = <String>[];
  final List<_QueryCall> fetchCalls = <_QueryCall>[];
  final List<_QueryCall> watchCalls = <_QueryCall>[];

  List<_Document> fetchResults = <_Document>[];
  List<_Document> watchResults = <_Document>[];

  @override
  Future<String> createDocument<T>({
    required String collection,
    String? documentId,
    required T data,
    required FirestoreToJson<T> toJson,
  }) async {
    createdCollections.add(collection);
    final id = documentId ?? 'generated-meal';
    createdIds.add(id);
    createdPayloads.add(Map<String, Object?>.from(toJson(data)));
    documents['$collection/$id'] = Map<String, dynamic>.from(toJson(data));
    return id;
  }

  @override
  Future<T?> getDocument<T>({
    required String collection,
    required String documentId,
    required FirestoreFromJson<T> fromJson,
  }) async {
    readCollections.add(collection);
    readIds.add(documentId);
    final data = documents['$collection/$documentId'];
    if (data == null) {
      return null;
    }

    return fromJson(data, documentId);
  }

  @override
  Future<void> updateDocument({
    required String collection,
    required String documentId,
    required Map<String, Object?> data,
  }) async {
    updatedCollections.add(collection);
    updatedIds.add(documentId);
    updatedPayloads.add(Map<String, Object?>.of(data));
  }

  @override
  Future<void> deleteDocument({
    required String collection,
    required String documentId,
  }) async {
    deletedCollections.add(collection);
    deletedIds.add(documentId);
  }

  @override
  Future<List<T>> fetchCollection<T>({
    required String collection,
    required FirestoreFromJson<T> fromJson,
    FirestoreQueryBuilder? queryBuilder,
  }) async {
    final query = _RecordingQuery();
    queryBuilder?.call(query);
    fetchCalls.addAll(query.calls);

    return fetchResults
        .map((document) => fromJson(document.data, document.id))
        .toList(growable: false);
  }

  @override
  Stream<List<T>> watchCollection<T>({
    required String collection,
    required FirestoreFromJson<T> fromJson,
    FirestoreQueryBuilder? queryBuilder,
    bool includeMetadataChanges = false,
  }) {
    final query = _RecordingQuery();
    queryBuilder?.call(query);
    watchCalls.addAll(query.calls);

    return Stream<List<T>>.value(
      watchResults
          .map((document) => fromJson(document.data, document.id))
          .toList(growable: false),
    );
  }
}

_Document _document({
  required String id,
  required String userId,
  required DateTime consumedAt,
  String status = 'analyzed',
}) {
  return (
    id: id,
    data: <String, dynamic>{
      'userId': userId,
      'foodName': 'Stored meal $id',
      'mealType': 'lunch',
      'consumedAt': Timestamp.fromDate(consumedAt),
      'createdAt': Timestamp.fromDate(consumedAt),
      'analysisStatus': status,
      'status': status,
    },
  );
}

Meal _draft({String id = '', String userId = 'user-1'}) {
  return Meal(
    id: id,
    userId: userId,
    imageStoragePath: '/tmp/meal.jpg',
    imageSource: MealImageSource.camera,
    mealType: MealPeriod.lunch,
    consumedAt: DateTime(2026, 1, 2, 12),
    status: MealStatus.pending,
  );
}

void main() {
  group('MealRepositoryImpl', () {
    late _FakeAuthService authService;
    late _FakeFirestoreService firestoreService;
    late MealRepositoryImpl repository;

    setUp(() {
      authService = _FakeAuthService(
        const AuthUser(uid: 'user-1', email: 'ada@example.com'),
      );
      firestoreService = _FakeFirestoreService();
      repository = MealRepositoryImpl(
        authService: authService,
        firestoreService: firestoreService,
      );
    });

    test('creates only drafts in the signed-in user subcollection', () async {
      final saved = await repository.createMeal(_draft());

      expect(saved.id, 'generated-meal');
      expect(saved.userId, 'user-1');
      expect(firestoreService.createdCollections, <String>[
        'users/user-1/meals',
      ]);
      expect(firestoreService.createdIds, <String>['generated-meal']);

      final payload = firestoreService.createdPayloads.single;
      expect(payload['userId'], 'user-1');
      expect(payload['servingSize'], isNull);
      expect(payload['servingUnit'], isNull);
      expect(payload['calories'], isNull);
      expect(payload['protein'], isNull);
      expect(payload['proteinGrams'], isNull);
      expect(payload['analysisStatus'], 'pending');
      expect(payload['status'], 'pending');
    });

    test(
      'rejects cross-user and existing-id creates before any write',
      () async {
        await expectLater(
          repository.createMeal(_draft(userId: 'user-2')),
          throwsA(isA<MealRepositoryException>()),
        );
        await expectLater(
          repository.createMeal(_draft(id: 'existing-meal')),
          throwsA(isA<MealRepositoryException>()),
        );

        expect(firestoreService.createdPayloads, isEmpty);
      },
    );

    test(
      'uses a stable client id without persisting the create guard',
      () async {
        final draft = _draft().copyWith(
          id: 'client-id',
          clientGeneratedId: true,
        );

        final saved = await repository.createMeal(draft);

        expect(saved.id, 'client-id');
        expect(saved.clientGeneratedId, isFalse);
        expect(firestoreService.createdIds, <String>['client-id']);
        expect(
          firestoreService.createdPayloads.single.containsKey(
            'clientGeneratedId',
          ),
          isFalse,
        );
      },
    );

    test(
      'a retried create returns the existing meal instead of duplicating it',
      () async {
        final draft = _draft().copyWith(
          id: 'client-id',
          clientGeneratedId: true,
        );
        final stored = _document(
          id: 'client-id',
          userId: 'user-1',
          consumedAt: DateTime(2026, 1, 2, 12),
        );
        firestoreService.documents['users/user-1/meals/client-id'] =
            Map<String, dynamic>.from(stored.data);

        final retried = await repository.createMeal(draft);

        expect(retried.id, 'client-id');
        expect(retried.foodName, 'Stored meal client-id');
        expect(firestoreService.createdPayloads, isEmpty);
        expect(firestoreService.readIds, <String>['client-id']);
      },
    );

    test('reads and maps only the authenticated user meals', () async {
      firestoreService.fetchResults = <_Document>[
        _document(
          id: 'meal-1',
          userId: 'user-1',
          consumedAt: DateTime(2026, 1, 2, 12),
        ),
        _document(
          id: 'foreign',
          userId: 'user-2',
          consumedAt: DateTime(2026, 1, 2, 13),
        ),
      ];

      final meals = await repository.getUserMeals(
        start: DateTime(2026, 1, 2),
        end: DateTime(2026, 1, 3),
      );

      expect(meals, hasLength(1));
      expect(meals.single.id, 'meal-1');
      expect(meals.single.userId, 'user-1');
    });

    test('uses a stable date and document-id cursor for pagination', () async {
      final before = DateTime(2026, 1, 2, 12);

      await repository.getUserMeals(
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 3),
        limit: 25,
        before: before,
        beforeId: 'meal-9',
      );

      final greaterThan = firestoreService.fetchCalls.firstWhere(
        (call) =>
            call.name == 'where' &&
            call.namedValue('isGreaterThanOrEqualTo') != null,
      );
      final lessThan = firestoreService.fetchCalls.firstWhere(
        (call) => call.name == 'where' && call.namedValue('isLessThan') != null,
      );
      final orderFields = firestoreService.fetchCalls
          .where((call) => call.name == 'orderBy')
          .map((call) => call.positional.first)
          .toList();
      final cursor = firestoreService.fetchCalls.firstWhere(
        (call) => call.name == 'startAfter',
      );
      final pageLimit = firestoreService.fetchCalls.firstWhere(
        (call) => call.name == 'limit',
      );

      expect(
        greaterThan.namedValue('isGreaterThanOrEqualTo'),
        Timestamp.fromDate(DateTime(2026, 1, 1)),
      );
      expect(
        lessThan.namedValue('isLessThan'),
        Timestamp.fromDate(DateTime(2026, 1, 3)),
      );
      expect(orderFields.first, 'consumedAt');
      expect(orderFields.last, FieldPath.documentId);
      expect(cursor.positional.single, <Object>[
        Timestamp.fromDate(before),
        'meal-9',
      ]);
      expect(pageLimit.positional.single, 25);
    });

    test('updates only owned meals with canonical and legacy fields', () async {
      final meal = _draft(id: 'meal-1').copyWith(
        calories: 410,
        proteinGrams: 30,
        carbohydrateGrams: 40,
        fatGrams: 12,
        analysisStatus: MealStatus.analyzed,
      );

      await repository.updateMeal(meal);

      expect(firestoreService.updatedCollections, <String>[
        'users/user-1/meals',
      ]);
      expect(firestoreService.updatedIds, <String>['meal-1']);
      final payload = firestoreService.updatedPayloads.single;
      expect(payload.containsKey('createdAt'), isFalse);
      expect(payload['calories'], 410);
      expect(payload['protein'], 30);
      expect(payload['carbohydrateGrams'], 40);
      expect(payload['fat'], 12);
      expect(payload['analysisStatus'], 'analyzed');
      expect(payload['status'], 'analyzed');
    });

    test('refuses to update an unsaved or foreign-owned meal', () async {
      await expectLater(
        repository.updateMeal(_draft()),
        throwsA(isA<MealRepositoryException>()),
      );
      await expectLater(
        repository.updateMeal(_draft(id: 'meal-1', userId: 'user-2')),
        throwsA(isA<MealRepositoryException>()),
      );

      expect(firestoreService.updatedPayloads, isEmpty);
    });

    test(
      'never downgrades a confirmed meal to an unconfirmed result',
      () async {
        firestoreService.documents['users/user-1/meals/meal-1'] =
            <String, dynamic>{
              'confirmedByUser': true,
              'confirmedAt': Timestamp.fromDate(DateTime(2026, 1, 2, 12)),
            };

        final unconfirmed = _draft(
          id: 'meal-1',
        ).copyWith(analysisStatus: MealStatus.needsReview, calories: 10);

        await expectLater(
          repository.updateMeal(unconfirmed),
          throwsA(
            isA<MealRepositoryException>().having(
              (error) => error.message,
              'message',
              contains('confirmed meal'),
            ),
          ),
        );

        expect(firestoreService.readIds, <String>['meal-1']);
        expect(firestoreService.updatedPayloads, isEmpty);
      },
    );

    test(
      'allows a confirmed meal to be updated while it stays confirmed',
      () async {
        final confirmed = _draft(id: 'meal-1').copyWith(
          analysisStatus: MealStatus.analyzed,
          confirmedByUser: true,
          confirmedAt: DateTime(2026, 1, 2, 12),
          calories: 410,
        );

        await repository.updateMeal(confirmed);

        expect(firestoreService.updatedPayloads, hasLength(1));
        final payload = firestoreService.updatedPayloads.single;
        expect(payload['confirmedByUser'], isTrue);
        expect(payload['analysisStatus'], 'analyzed');
        expect(payload['calories'], 410);
        // A confirmed payload never needs the read-before-write guard.
        expect(firestoreService.readIds, isEmpty);
      },
    );

    test('deletes from the authenticated user subcollection only', () async {
      await repository.deleteMeal('meal-1');

      expect(firestoreService.deletedCollections, <String>[
        'users/user-1/meals',
      ]);
      expect(firestoreService.deletedIds, <String>['meal-1']);
    });

    test(
      'watches a bounded day range in reverse chronological order',
      () async {
        firestoreService.watchResults = <_Document>[
          _document(
            id: 'meal-1',
            userId: 'user-1',
            consumedAt: DateTime(2026, 1, 2, 12),
          ),
        ];

        final meals = await repository
            .watchMealsForDay(DateTime(2026, 1, 2), limit: 75)
            .first;

        expect(meals, hasLength(1));
        final whereCalls = firestoreService.watchCalls
            .where((call) => call.name == 'where')
            .toList();
        expect(
          whereCalls.first.namedValue('isGreaterThanOrEqualTo'),
          Timestamp.fromDate(DateTime(2026, 1, 2)),
        );
        expect(
          whereCalls.last.namedValue('isLessThan'),
          Timestamp.fromDate(DateTime(2026, 1, 3)),
        );
        final orderFields = firestoreService.watchCalls
            .where((call) => call.name == 'orderBy')
            .map((call) => call.positional.first)
            .toList();
        expect(orderFields.first, 'consumedAt');
        expect(orderFields.last, FieldPath.documentId);
        expect(
          firestoreService.watchCalls
              .firstWhere((call) => call.name == 'limit')
              .positional
              .single,
          75,
        );
      },
    );

    test('requires an authenticated account for every operation', () async {
      authService.user = null;

      await expectLater(
        repository.getUserMeals(),
        throwsA(isA<MealRepositoryException>()),
      );
      await expectLater(
        repository.createMeal(_draft()),
        throwsA(isA<MealRepositoryException>()),
      );
      await expectLater(
        repository.deleteMeal('meal-1'),
        throwsA(isA<MealRepositoryException>()),
      );
    });
  });
}
