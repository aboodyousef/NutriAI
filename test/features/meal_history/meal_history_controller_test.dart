import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository_exception.dart';
import 'package:nutriai/features/meal_history/domain/usecases/delete_meal_usecase.dart';
import 'package:nutriai/features/meal_history/presentation/controllers/meal_history_controller.dart';

import '../../helpers/fake_auth_repository.dart';

class _FakeMealRepository implements MealRepository {
  List<Meal> _streamedMeals = const <Meal>[];
  Object? streamError;

  /// A fresh stream is created for every watch so pagination and refresh can
  /// re-listen without hitting a single-subscription stream error.
  List<Meal> get streamedMeals => _streamedMeals;
  set streamedMeals(List<Meal> value) {
    _streamedMeals = value;
    streamError = null;
  }

  final List<String> deletedIds = <String>[];
  final List<int> watchLimits = <int>[];
  String? failDeleteFor;

  @override
  Future<Meal> createMeal(Meal meal) async => meal;

  @override
  Future<void> deleteMeal(String mealId) async {
    deletedIds.add(mealId);
    if (mealId == failDeleteFor) {
      throw const MealRepositoryException('Meal could not be removed.');
    }
  }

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
  Future<void> updateMeal(Meal meal) async {}

  @override
  Stream<List<Meal>> watchMealsForDay(DateTime day, {int limit = 200}) {
    watchLimits.add(limit);
    final failure = streamError;
    if (failure != null) {
      return Stream<List<Meal>>.error(failure);
    }
    return Stream<List<Meal>>.value(List<Meal>.of(_streamedMeals));
  }
}

void main() {
  group('MealHistoryController', () {
    late FakeAuthRepository authRepository;
    late AuthController authController;
    late _FakeMealRepository mealRepository;
    late MealHistoryController controller;

    setUp(() async {
      authRepository = FakeAuthRepository(
        nextProfile: const AccountProfile(
          uid: 'user-1',
          email: 'ada@example.com',
          displayName: 'Ada',
        ),
      );
      authController = createAuthController(authRepository);
      authController.onInit();

      await authRepository.emitAuthState(
        const AuthUser(uid: 'user-1', email: 'ada@example.com'),
      );
      await authController.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );

      mealRepository = _FakeMealRepository();
    });

    tearDown(() async {
      controller.onClose();
      authController.onClose();
      await authRepository.dispose();
    });

    test('loads real meals for the selected day', () async {
      final meal = Meal(
        id: 'meal-1',
        userId: 'user-1',
        foodName: 'Oats',
        mealType: MealPeriod.breakfast,
        consumedAt: DateTime.now(),
        status: MealStatus.pending,
      );
      mealRepository.streamedMeals = <Meal>[meal];

      controller = MealHistoryController(
        repository: mealRepository,
        authController: authController,
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.isLoading.value, isFalse);
      expect(controller.meals, hasLength(1));
      expect(controller.meals.single.foodName, 'Oats');
      expect(controller.dailySummary.mealCount, 1);
      expect(controller.errorMessage.value, isNull);
    });

    test('shows a genuine empty state when no meals exist', () async {
      mealRepository.streamedMeals = const <Meal>[];

      controller = MealHistoryController(
        repository: mealRepository,
        authController: authController,
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.isLoading.value, isFalse);
      expect(controller.meals, isEmpty);
      expect(controller.dailySummary.isEmpty, isTrue);
      expect(controller.summaryNote, contains('No meals recorded'));
    });

    test('exposes a user-safe error state when loading fails', () async {
      mealRepository.streamError = const MealRepositoryException(
        'Meals could not be loaded.',
      );

      controller = MealHistoryController(
        repository: mealRepository,
        authController: authController,
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.isLoading.value, isFalse);
      expect(controller.meals, isEmpty);
      expect(controller.errorMessage.value, 'Meals could not be loaded.');
    });

    test('loads a larger bounded page on demand', () async {
      mealRepository.streamedMeals = List<Meal>.generate(
        50,
        (index) => Meal(
          id: 'meal-$index',
          userId: 'user-1',
          foodName: 'Meal $index',
          mealType: MealPeriod.lunch,
          consumedAt: DateTime.now(),
          status: MealStatus.pending,
        ),
      );

      controller = MealHistoryController(
        repository: mealRepository,
        authController: authController,
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.hasMoreMeals.value, isTrue);
      await controller.loadMoreMeals();

      expect(mealRepository.watchLimits, <int>[50, 100]);
      expect(controller.isLoadingMore.value, isFalse);
    });

    test(
      'deletes a confirmed meal and removes it from the visible list',
      () async {
        final meal = Meal(
          id: 'meal-1',
          userId: 'user-1',
          foodName: 'Oats',
          mealType: MealPeriod.breakfast,
          consumedAt: DateTime.now(),
          status: MealStatus.pending,
        );
        mealRepository.streamedMeals = <Meal>[meal];

        controller = MealHistoryController(
          repository: mealRepository,
          deleteMealUseCase: DeleteMealUseCase(mealRepository),
          authController: authController,
        );
        controller.onInit();
        await Future<void>.delayed(Duration.zero);

        await controller.deleteMeal(meal);

        expect(mealRepository.deletedIds, <String>['meal-1']);
        expect(controller.meals, isEmpty);
        expect(controller.isDeleting.value, isFalse);
        expect(controller.deleteError.value, isNull);
      },
    );

    test(
      'exposes a user-safe deletion error without dropping other meals',
      () async {
        final failingMeal = Meal(
          id: 'bad-meal',
          userId: 'user-1',
          foodName: 'Oats',
          mealType: MealPeriod.breakfast,
          consumedAt: DateTime.now(),
          status: MealStatus.pending,
        );
        mealRepository.streamedMeals = <Meal>[failingMeal];
        mealRepository.failDeleteFor = 'bad-meal';

        controller = MealHistoryController(
          repository: mealRepository,
          deleteMealUseCase: DeleteMealUseCase(mealRepository),
          authController: authController,
        );
        controller.onInit();
        await Future<void>.delayed(Duration.zero);

        await controller.deleteMeal(failingMeal);

        expect(controller.deleteError.value, 'Meal could not be removed.');
        expect(controller.meals, hasLength(1));
        expect(controller.isDeleting.value, isFalse);
      },
    );
  });
}
