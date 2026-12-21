import 'food_nutrition_reference.dart';
import 'serving_resolution.dart';

/// Nutrition input for one food item.
class NutritionItemInput {
  const NutritionItemInput({
    this.reference,
    this.quantity,
    this.unit,
    this.gramsOverride,
  });

  /// Reference food used for per-100-gram nutrients.
  final FoodNutritionReference? reference;

  /// Serving amount estimated by AI or corrected by the user.
  final double? quantity;

  /// Serving unit paired with [quantity].
  final String? unit;

  /// Explicit gram weight supplied by the user.
  final double? gramsOverride;
}

/// Calculated nutrition for one item.
class CalculatedItemNutrition {
  const CalculatedItemNutrition({
    required this.nutrients,
    required this.serving,
  });

  /// Nutrients for the resolved serving. Missing source values stay missing.
  final FoodNutrientProfile nutrients;

  /// Serving conversion metadata, including unresolved portions.
  final ServingResolution serving;
}

/// Total nutrition for a meal and the per-item calculations behind it.
class MealNutritionEstimate {
  const MealNutritionEstimate({required this.items, required this.total});

  final List<CalculatedItemNutrition> items;

  /// Summed totals. A nutrient is only summed when every item has a value for
  /// it, which keeps an incomplete total from being presented as complete.
  final FoodNutrientProfile total;

  bool get hasAnyNutrition => total.hasAny;

  bool get hasCompleteNutrition => total.isComplete;
}
