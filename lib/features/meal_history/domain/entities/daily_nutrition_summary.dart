import 'meal.dart';

/// Aggregated nutrition for all meals in one calendar day.
///
/// Totals are produced only when every meal has complete nutrition values. A
/// partial total would misrepresent the day, so [totalCalories] and the macro
/// totals stay `null` when any meal is still pending analysis.
class DailyNutritionSummary {
  const DailyNutritionSummary({
    required this.mealCount,
    this.totalCalories,
    this.totalProteinGrams,
    this.totalCarbohydrateGrams,
    this.totalFatGrams,
  });

  factory DailyNutritionSummary.fromMeals(Iterable<Meal> meals) {
    var count = 0;
    var complete = true;
    var calories = 0;
    var protein = 0.0;
    var carbohydrates = 0.0;
    var fat = 0.0;

    for (final meal in meals) {
      count += 1;

      if (!meal.hasCompleteNutrition) {
        complete = false;
        continue;
      }

      calories += meal.calories!;
      protein += meal.proteinGrams!;
      carbohydrates += meal.carbohydrateGrams!;
      fat += meal.fatGrams!;
    }

    if (count == 0 || !complete) {
      return DailyNutritionSummary(mealCount: count);
    }

    return DailyNutritionSummary(
      mealCount: count,
      totalCalories: calories,
      totalProteinGrams: protein,
      totalCarbohydrateGrams: carbohydrates,
      totalFatGrams: fat,
    );
  }

  /// Number of meals recorded for the day.
  final int mealCount;

  /// Total energy in kilocalories, or `null` when the total is incomplete.
  final int? totalCalories;

  /// Total protein in grams, or `null` when the total is incomplete.
  final double? totalProteinGrams;

  /// Total carbohydrates in grams, or `null` when the total is incomplete.
  final double? totalCarbohydrateGrams;

  /// Total fat in grams, or `null` when the total is incomplete.
  final double? totalFatGrams;

  /// Whether there are no meals for the day.
  bool get isEmpty => mealCount == 0;

  /// Whether every meal has complete nutrition data.
  bool get hasCompleteNutrition => totalCalories != null;

  /// Whether at least one meal is still awaiting nutrition data.
  bool get hasPendingNutrition => mealCount > 0 && !hasCompleteNutrition;
}
