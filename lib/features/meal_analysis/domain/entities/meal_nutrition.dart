import 'food_nutrition_reference.dart';

/// Aggregated nutrition values for a single analyzed meal.
///
/// Each value is independently nullable. A missing value means the source did
/// not provide it; it is never substituted with zero.
class MealNutrition {
  const MealNutrition({
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
  });

  factory MealNutrition.fromProfile(FoodNutrientProfile profile) {
    return MealNutrition(
      calories: profile.calories?.round(),
      proteinGrams: profile.proteinGrams,
      carbohydrateGrams: profile.carbohydrateGrams,
      fatGrams: profile.fatGrams,
    );
  }

  /// Total estimated energy for the meal, in kilocalories.
  final int? calories;

  /// Total protein for the meal, in grams.
  final double? proteinGrams;

  /// Total carbohydrates for the meal, in grams.
  final double? carbohydrateGrams;

  /// Total fat for the meal, in grams.
  final double? fatGrams;

  bool get hasAnyNutrition =>
      calories != null ||
      proteinGrams != null ||
      carbohydrateGrams != null ||
      fatGrams != null;

  bool get isComplete =>
      calories != null &&
      proteinGrams != null &&
      carbohydrateGrams != null &&
      fatGrams != null;
}
