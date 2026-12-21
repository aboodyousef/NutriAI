import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_image_cleaner.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/usecases/delete_meal_usecase.dart';

class _FakeMealRepository implements MealRepository {
  final List<String> deletedIds = <String>[];

  @override
  Future<void> deleteMeal(String mealId) async {
    deletedIds.add(mealId);
  }

  @override
  Future<Meal> createMeal(Meal meal) async => meal;

  @override
  Future<void> updateMeal(Meal meal) async {}

  @override
  Future<Meal?> getMealById(String mealId) async => null;

  @override
  Future<List<Meal>> getUserMeals({
    DateTime? start,
    DateTime? end,
    int limit = 50,
    DateTime? before,
    String? beforeId,
  }) async => const <Meal>[];

  @override
  Stream<List<Meal>> watchMealsForDay(DateTime day, {int limit = 200}) =>
      const Stream<List<Meal>>.empty();
}

class _FakeImageCleaner implements MealImageCleaner {
  Object? error;
  final List<String> calls = <String>[];

  @override
  Future<void> deleteOwnedImage({
    required String userId,
    required String storagePath,
  }) async {
    calls.add('$userId|$storagePath');
    final failure = error;
    if (failure != null) {
      throw failure;
    }
  }
}

void main() {
  group('DeleteMealUseCase', () {
    late _FakeMealRepository repository;
    late _FakeImageCleaner cleaner;
    late DeleteMealUseCase useCase;

    setUp(() {
      repository = _FakeMealRepository();
      cleaner = _FakeImageCleaner();
      useCase = DeleteMealUseCase(repository, imageCleaner: cleaner);
    });

    test('deletes the meal then its owned image', () async {
      final outcome = await useCase(
        'meal-1',
        userId: 'user-1',
        imageStoragePath: 'meal_images/user-1/2026_meal.png',
      );

      expect(repository.deletedIds, <String>['meal-1']);
      expect(cleaner.calls, <String>[
        'user-1|meal_images/user-1/2026_meal.png',
      ]);
      expect(outcome.storageCleanupAttempted, isTrue);
      expect(outcome.storageCleanupFailed, isFalse);
    });

    test('a cleanup failure does not fail the meal deletion', () async {
      cleaner.error = StateError('storage offline');

      final outcome = await useCase(
        'meal-1',
        userId: 'user-1',
        imageStoragePath: 'meal_images/user-1/2026_meal.png',
      );

      expect(repository.deletedIds, <String>['meal-1']);
      expect(outcome.storageCleanupAttempted, isTrue);
      expect(outcome.storageCleanupFailed, isTrue);
    });

    test('missing, legacy, and foreign image paths are safe no-ops', () async {
      final missing = await useCase(
        'meal-1',
        userId: 'user-1',
        imageStoragePath: null,
      );
      final legacy = await useCase(
        'meal-2',
        userId: 'user-1',
        imageStoragePath: 'https://example.com/meal.png',
      );
      final foreign = await useCase(
        'meal-3',
        userId: 'user-1',
        imageStoragePath: 'meal_images/user-2/2026_meal.png',
      );

      expect(repository.deletedIds, <String>['meal-1', 'meal-2', 'meal-3']);
      expect(cleaner.calls, isEmpty);
      expect(missing.storageCleanupAttempted, isFalse);
      expect(legacy.storageCleanupAttempted, isFalse);
      expect(foreign.storageCleanupAttempted, isFalse);
    });
  });
}
