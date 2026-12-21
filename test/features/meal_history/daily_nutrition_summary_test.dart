import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/features/meal_history/domain/entities/daily_nutrition_summary.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';

Meal _meal({
  required String id,
  required MealPeriod period,
  int? calories,
  double? protein,
  double? carbs,
  double? fat,
}) {
  return Meal(
    id: id,
    userId: 'user-1',
    mealType: period,
    consumedAt: DateTime(2026, 1, 1, 8),
    calories: calories,
    proteinGrams: protein,
    carbohydrateGrams: carbs,
    fatGrams: fat,
  );
}

void main() {
  group('DailyNutritionSummary', () {
    test('returns an empty summary when there are no meals', () {
      final summary = DailyNutritionSummary.fromMeals(const <Meal>[]);

      expect(summary.isEmpty, isTrue);
      expect(summary.mealCount, 0);
      expect(summary.hasCompleteNutrition, isFalse);
      expect(summary.totalCalories, isNull);
    });

    test('sums totals only when every meal has complete nutrition', () {
      final summary = DailyNutritionSummary.fromMeals(<Meal>[
        _meal(
          id: '1',
          period: MealPeriod.breakfast,
          calories: 300,
          protein: 20,
          carbs: 30,
          fat: 10,
        ),
        _meal(
          id: '2',
          period: MealPeriod.lunch,
          calories: 450,
          protein: 25,
          carbs: 40,
          fat: 15,
        ),
      ]);

      expect(summary.mealCount, 2);
      expect(summary.hasCompleteNutrition, isTrue);
      expect(summary.totalCalories, 750);
      expect(summary.totalProteinGrams, 45);
      expect(summary.totalCarbohydrateGrams, 70);
      expect(summary.totalFatGrams, 25);
    });

    test('does not fabricate totals when any meal is incomplete', () {
      final summary = DailyNutritionSummary.fromMeals(<Meal>[
        _meal(
          id: '1',
          period: MealPeriod.breakfast,
          calories: 300,
          protein: 20,
          carbs: 30,
          fat: 10,
        ),
        _meal(id: '2', period: MealPeriod.lunch),
      ]);

      expect(summary.mealCount, 2);
      expect(summary.hasCompleteNutrition, isFalse);
      expect(summary.totalCalories, isNull);
      expect(summary.totalProteinGrams, isNull);
    });
  });
}
