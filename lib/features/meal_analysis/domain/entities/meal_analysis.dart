import 'package:nutriai/features/meal_history/domain/entities/meal_food_item.dart';

import 'meal_nutrition.dart';

/// Confirmed-or-in-review nutrition analysis for a meal photo.
///
/// The entity carries reference-backed items and calculated totals. AI
/// recognition metadata is retained for traceability. It never contains
/// provider-invented nutrition values.
class MealAnalysis {
  const MealAnalysis({
    required this.items,
    required this.ingredients,
    required this.nutrition,
    required this.providerId,
    required this.modelId,
    required this.promptVersion,
    required this.recognizedAt,
    this.overallConfidence,
  });

  /// Foods recognized and (where possible) matched to a reference source.
  final List<MealFoodItem> items;

  /// Visible ingredients returned by the AI provider.
  final List<String> ingredients;

  /// Calculated totals. Nutrient values stay `null` when any item is missing
  /// them or when an item is unmatched.
  final MealNutrition? nutrition;

  final String providerId;
  final String modelId;
  final String promptVersion;
  final DateTime recognizedAt;
  final double? overallConfidence;

  List<String> get detectedFoods =>
      List<String>.unmodifiable(items.map((item) => item.displayName));

  bool get hasItems => items.isNotEmpty;

  bool get hasNutrition => nutrition?.hasAnyNutrition ?? false;
}
