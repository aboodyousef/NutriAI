import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/features/home/domain/entities/daily_nutrition_remaining.dart';
import 'package:nutriai/features/meal_history/domain/entities/daily_nutrition_summary.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';

void main() {
  group('DailyNutritionRemaining', () {
    test('subtracts real totals from every configured target', () {
      const summary = DailyNutritionSummary(
        mealCount: 2,
        totalCalories: 750,
        totalProteinGrams: 45,
        totalCarbohydrateGrams: 70,
        totalFatGrams: 25,
      );
      const targets = DailyNutritionTargets(
        calories: 2200,
        proteinGrams: 140,
        carbohydrateGrams: 250,
        fatGrams: 70,
      );

      final remaining = DailyNutritionRemaining.from(
        summary: summary,
        targets: targets,
      );

      expect(remaining.calories, 1450);
      expect(remaining.proteinGrams, 95);
      expect(remaining.carbohydrateGrams, 180);
      expect(remaining.fatGrams, 45);
      expect(remaining.hasAnyValue, isTrue);
    });

    test('keeps unset targets and incomplete days unavailable', () {
      final incomplete = DailyNutritionSummary.fromMeals(const <Meal>[]);
      const targets = DailyNutritionTargets(calories: 2000);

      final missingDay = DailyNutritionRemaining.from(
        summary: incomplete,
        targets: targets,
      );
      expect(missingDay.calories, isNull);
      expect(missingDay.hasAnyValue, isFalse);

      final completeSummary = DailyNutritionSummary(
        mealCount: 1,
        totalCalories: 500,
        totalProteinGrams: 30,
        totalCarbohydrateGrams: 50,
        totalFatGrams: 15,
      );
      final partialTargets = DailyNutritionRemaining.from(
        summary: completeSummary,
        targets: const DailyNutritionTargets(calories: 2000),
      );

      expect(partialTargets.calories, 1500);
      expect(partialTargets.proteinGrams, isNull);
      expect(partialTargets.carbohydrateGrams, isNull);
      expect(partialTargets.fatGrams, isNull);
    });
  });
}
