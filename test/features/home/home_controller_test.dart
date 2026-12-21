import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/home/presentation/controllers/home_controller.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'package:nutriai/features/profile/presentation/controllers/profile_controller.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_profile_repository.dart';

class _FakeMealRepository implements MealRepository {
  Stream<List<Meal>> stream = const Stream<List<Meal>>.empty();

  @override
  Future<Meal> createMeal(Meal meal) async => meal;

  @override
  Future<void> deleteMeal(String mealId) async {}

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
  Stream<List<Meal>> watchMealsForDay(DateTime day, {int limit = 200}) =>
      stream;
}

void main() {
  group('HomeController', () {
    late FakeAuthRepository authRepository;
    late AuthController authController;
    late _FakeMealRepository mealRepository;
    late FakeProfileRepository profileRepository;
    late ProfileController profileController;
    late HomeController controller;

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
      profileRepository = FakeProfileRepository();
      profileController = ProfileController(
        repository: profileRepository,
        authController: authController,
      );
      profileController.onInit();
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      controller.onClose();
      profileController.onClose();
      authController.onClose();
      await authRepository.dispose();
    });

    test('loads today meals and exposes real summary totals', () async {
      mealRepository.stream = Stream<List<Meal>>.value(<Meal>[
        Meal(
          id: 'meal-1',
          userId: 'user-1',
          foodName: 'Oats',
          mealType: MealPeriod.breakfast,
          consumedAt: DateTime.now(),
          calories: 320,
          proteinGrams: 12,
          carbohydrateGrams: 45,
          fatGrams: 8,
          status: MealStatus.analyzed,
        ),
      ]);

      controller = HomeController(
        authController: authController,
        mealRepository: mealRepository,
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.isLoadingMeals.value, isFalse);
      expect(controller.todayMeals, hasLength(1));
      expect(controller.dailySummary.mealCount, 1);
      expect(controller.dailySummary.totalCalories, 320);
      expect(controller.dailySummary.totalProteinGrams, 12);
      expect(controller.mealError.value, isNull);
    });

    test('clears meals when the session becomes unauthenticated', () async {
      mealRepository.stream = Stream<List<Meal>>.value(<Meal>[
        Meal(
          id: 'meal-1',
          userId: 'user-1',
          foodName: 'Oats',
          mealType: MealPeriod.breakfast,
          consumedAt: DateTime.now(),
          status: MealStatus.pending,
        ),
      ]);

      controller = HomeController(
        authController: authController,
        mealRepository: mealRepository,
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      await authController.signOut();
      await Future<void>.delayed(Duration.zero);

      expect(controller.todayMeals, isEmpty);
      expect(controller.dailySummary.isEmpty, isTrue);
      expect(controller.isLoadingMeals.value, isFalse);
    });

    test('uses persisted targets to calculate remaining nutrition', () async {
      profileRepository.seed(
        'user-1',
        const UserProfile(
          dailyTargets: DailyNutritionTargets(
            calories: 2000,
            proteinGrams: 120,
            carbohydrateGrams: 220,
            fatGrams: 60,
          ),
        ),
      );
      await profileController.loadPreferences();

      mealRepository.stream = Stream<List<Meal>>.value(<Meal>[
        Meal(
          id: 'meal-1',
          userId: 'user-1',
          foodName: 'Oats',
          mealType: MealPeriod.breakfast,
          consumedAt: DateTime.now(),
          calories: 500,
          proteinGrams: 20,
          carbohydrateGrams: 70,
          fatGrams: 10,
          status: MealStatus.analyzed,
        ),
      ]);

      controller = HomeController(
        authController: authController,
        mealRepository: mealRepository,
        profileController: profileController,
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.hasConfiguredDailyTargets, isTrue);
      expect(controller.dailyTargets.calories, 2000);
      expect(controller.dailyRemaining.calories, 1500);
      expect(controller.dailyRemaining.proteinGrams, 100);
      expect(controller.dailyRemaining.carbohydrateGrams, 150);
      expect(controller.dailyRemaining.fatGrams, 50);
    });

    test(
      'keeps remaining values unavailable when targets are missing',
      () async {
        mealRepository.stream = Stream<List<Meal>>.value(<Meal>[
          Meal(
            id: 'meal-1',
            userId: 'user-1',
            foodName: 'Oats',
            mealType: MealPeriod.breakfast,
            consumedAt: DateTime.now(),
            calories: 300,
            proteinGrams: 10,
            carbohydrateGrams: 40,
            fatGrams: 6,
            status: MealStatus.analyzed,
          ),
        ]);

        controller = HomeController(
          authController: authController,
          mealRepository: mealRepository,
          profileController: profileController,
        );
        controller.onInit();
        await Future<void>.delayed(Duration.zero);

        expect(controller.hasConfiguredDailyTargets, isFalse);
        expect(controller.dailyRemaining.hasAnyValue, isFalse);
      },
    );
  });
}
