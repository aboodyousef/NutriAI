import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/features/meal_history/data/mappers/meal_mapper.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository_exception.dart';

typedef _MealDocument = ({Map<String, dynamic> data, String id});

/// Firestore-backed meal repository.
///
/// Meals live in `users/{uid}/meals/{mealId}`. Every query is built from the
/// currently authenticated UID, so the client can never address another user's
/// subcollection. Firestore rules enforce the same boundary.
class MealRepositoryImpl implements MealRepository {
  MealRepositoryImpl({
    required FirebaseAuthService authService,
    required FirestoreService firestoreService,
  }) : _authService = authService,
       _firestoreService = firestoreService;

  static const int _maxPageSize = 200;

  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  @override
  Future<Meal> createMeal(Meal meal) async {
    final uid = _requireUid();

    if (meal.userId != uid) {
      throw const MealRepositoryException(
        'A meal can only be saved to the signed-in account.',
      );
    }

    final requestedId = meal.id.trim();

    if (requestedId.isNotEmpty && !meal.clientGeneratedId) {
      throw const MealRepositoryException(
        'A new meal cannot reuse an existing meal id. Use update instead.',
      );
    }

    // A client-generated id is used only for a create that may be retried
    // after an uncertain response. A found document is returned rather than
    // overwritten, so a retry cannot create a duplicate or downgrade a meal.
    if (meal.clientGeneratedId) {
      if (requestedId.isEmpty ||
          requestedId.contains('/') ||
          requestedId.contains('\\') ||
          requestedId.contains('..')) {
        throw const MealRepositoryException(
          'The meal id is not valid for a new meal.',
        );
      }

      final existing = await _existingMealForCreate(requestedId, uid);
      if (existing != null) {
        return existing;
      }
    }

    final id = await _firestoreService.createDocument<Meal>(
      collection: _collectionFor(uid),
      documentId: meal.clientGeneratedId ? requestedId : null,
      data: meal,
      toJson: newMealPayload,
    );

    return meal.copyWith(id: id, userId: uid, clientGeneratedId: false);
  }

  Future<Meal?> _existingMealForCreate(String documentId, String uid) async {
    final data = await _firestoreService.getDocument<Map<String, dynamic>>(
      collection: _collectionFor(uid),
      documentId: documentId,
      fromJson: (data, _) => data,
    );

    if (data == null) {
      return null;
    }

    if (data['userId'] != uid) {
      throw const MealRepositoryException(
        'A meal can only be saved to the signed-in account.',
      );
    }

    final existing = _mapMeal(data, documentId, uid);
    if (existing == null) {
      throw const MealRepositoryException(
        'A meal with this id already exists and cannot be read safely.',
      );
    }

    return existing;
  }

  @override
  Future<Meal?> getMealById(String mealId) async {
    final uid = _requireUid();
    final documentId = mealId.trim();

    if (documentId.isEmpty) {
      return null;
    }

    final data = await _firestoreService.getDocument<Map<String, dynamic>>(
      collection: _collectionFor(uid),
      documentId: documentId,
      fromJson: (data, documentId) => data,
    );

    if (data == null) {
      return null;
    }

    return _mapMeal(data, documentId, uid);
  }

  @override
  Future<List<Meal>> getUserMeals({
    DateTime? start,
    DateTime? end,
    int limit = 50,
    DateTime? before,
    String? beforeId,
  }) async {
    final uid = _requireUid();
    final pageSize = limit.clamp(1, _maxPageSize).toInt();

    final documents = await _firestoreService.fetchCollection<_MealDocument>(
      collection: _collectionFor(uid),
      fromJson: (data, documentId) => (data: data, id: documentId),
      queryBuilder: (query) {
        var filtered = query;

        if (start != null) {
          filtered = filtered.where(
            'consumedAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start),
          );
        }

        if (end != null) {
          filtered = filtered.where(
            'consumedAt',
            isLessThan: Timestamp.fromDate(end),
          );
        }

        filtered = filtered
            .orderBy('consumedAt', descending: true)
            .orderBy(FieldPath.documentId, descending: true);

        if (before != null) {
          filtered = filtered.startAfter(<Object>[
            Timestamp.fromDate(before),
            beforeId ?? '',
          ]);
        }

        return filtered.limit(pageSize);
      },
    );

    return _mapMeals(documents, uid);
  }

  @override
  Future<void> updateMeal(Meal meal) async {
    final uid = _requireUid();
    final documentId = meal.id.trim();

    if (documentId.isEmpty) {
      throw const MealRepositoryException(
        'The meal must be saved before it can be updated.',
      );
    }

    if (meal.userId != uid) {
      throw const MealRepositoryException(
        'A meal can only be updated in the signed-in account.',
      );
    }

    // A confirmed meal must never be replaced by a pending or in-review AI
    // result. The check reads the stored flag directly so a document that the
    // mapper would skip still cannot be downgraded through this path.
    if (!meal.isConfirmed) {
      final stored = await _firestoreService.getDocument<Map<String, dynamic>>(
        collection: _collectionFor(uid),
        documentId: documentId,
        fromJson: (data, _) => data,
      );

      if (stored != null && _isStoredConfirmed(stored)) {
        throw const MealRepositoryException(
          'A confirmed meal cannot be replaced by an unconfirmed AI result.',
        );
      }
    }

    await _firestoreService.updateDocument(
      collection: _collectionFor(uid),
      documentId: documentId,
      data: updateMealPayload(meal),
    );
  }

  @override
  Future<void> deleteMeal(String mealId) async {
    final uid = _requireUid();
    final documentId = mealId.trim();

    if (documentId.isEmpty) {
      throw const MealRepositoryException('The meal id is missing.');
    }

    await _firestoreService.deleteDocument(
      collection: _collectionFor(uid),
      documentId: documentId,
    );
  }

  @override
  Stream<List<Meal>> watchMealsForDay(DateTime day, {int limit = 200}) {
    final String uid;

    try {
      uid = _requireUid();
    } on MealRepositoryException catch (error) {
      return Stream<List<Meal>>.error(error);
    }

    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final pageSize = limit.clamp(1, _maxPageSize).toInt();

    return _firestoreService
        .watchCollection<_MealDocument>(
          collection: _collectionFor(uid),
          fromJson: (data, documentId) => (data: data, id: documentId),
          queryBuilder: (query) => query
              .where(
                'consumedAt',
                isGreaterThanOrEqualTo: Timestamp.fromDate(start),
              )
              .where('consumedAt', isLessThan: Timestamp.fromDate(end))
              .orderBy('consumedAt', descending: true)
              .orderBy(FieldPath.documentId, descending: true)
              .limit(pageSize),
        )
        .map((documents) => _mapMeals(documents, uid));
  }

  String _requireUid() {
    final user = _authService.currentUser;

    if (user == null) {
      throw const MealRepositoryException(
        'Sign in to view or save your meals.',
      );
    }

    return user.uid;
  }

  String _collectionFor(String uid) => 'users/$uid/meals';

  bool _isStoredConfirmed(Map<String, dynamic> data) {
    return data['confirmedAt'] != null || data['confirmedByUser'] == true;
  }

  List<Meal> _mapMeals(List<_MealDocument> documents, String uid) {
    final meals = <Meal>[];

    for (final document in documents) {
      final meal = _mapMeal(document.data, document.id, uid);
      if (meal != null) {
        meals.add(meal);
      }
    }

    return meals;
  }

  Meal? _mapMeal(Map<String, dynamic> data, String documentId, String uid) {
    try {
      return mealFromFirestore(data, documentId, expectedUserId: uid);
    } catch (_) {
      // Malformed remote data must not break the whole history surface.
      return null;
    }
  }
}
