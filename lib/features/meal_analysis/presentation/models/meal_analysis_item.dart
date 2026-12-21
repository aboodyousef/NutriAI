import 'package:nutriai/features/meal_analysis/domain/entities/food_nutrition_reference.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/serving_resolution.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal_food_item.dart';

/// Editable review state for one recognized food.
///
/// This model is presentation-facing: it keeps the AI confidence, the selected
/// reference record, the serving conversion, and the calculated nutrients so a
/// user can correct identification or portions before confirming the meal.
class MealAnalysisItem {
  const MealAnalysisItem({
    required this.id,
    required this.name,
    this.quantity,
    this.unit,
    this.gramsOverride,
    this.aiConfidence = 0,
    this.aiAmbiguous = false,
    this.ambiguityReason,
    this.match,
    this.matchConfidence,
    this.matchAmbiguous = false,
    this.grams,
    this.servingSource = ServingResolutionSource.unresolved,
    this.portionEstimated = false,
    this.nutrients = const FoodNutrientProfile(),
    this.isSearching = false,
    this.searchError,
  });

  /// Stable local identifier for list operations.
  final int id;

  /// Current name, initialized from AI and editable by the user.
  final String name;

  /// Visible serving amount.
  final double? quantity;

  /// Serving unit paired with [quantity].
  final String? unit;

  /// Explicit gram weight entered by the user.
  final double? gramsOverride;

  /// AI identification confidence, from 0 to 1.
  final double aiConfidence;

  /// Whether the AI flagged this item as ambiguous.
  final bool aiAmbiguous;

  /// AI explanation for the ambiguity, when provided.
  final String? ambiguityReason;

  /// Selected USDA food, when matched.
  final UsdaFoodDetails? match;

  /// Confidence of the USDA match, from 0 to 1.
  final double? matchConfidence;

  /// Whether the matcher saw a weak score or a near tie.
  final bool matchAmbiguous;

  /// Resolved serving weight in grams.
  final double? grams;

  /// How the serving was converted to grams.
  final ServingResolutionSource servingSource;

  /// Whether a named USDA portion supplied the gram weight.
  final bool portionEstimated;

  /// Calculated nutrients for the resolved serving.
  final FoodNutrientProfile nutrients;

  /// Whether a reference lookup is currently running.
  final bool isSearching;

  /// User-safe match failure, if any.
  final String? searchError;

  String get displayName {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'Food item' : trimmed;
  }

  bool get hasMatch => match != null;

  bool get hasNutrition => nutrients.hasAny;

  bool get needsAttention =>
      aiAmbiguous || matchAmbiguous || !hasMatch || grams == null;

  String get servingLabel {
    final amount = quantity;
    final servingUnit = unit;
    if (amount == null || servingUnit == null) {
      return 'Serving not specified';
    }

    final formatted = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(1);
    return '$formatted $servingUnit';
  }

  MealFoodItem toMealFoodItem() {
    return MealFoodItem(
      name: displayName,
      matchedName: match?.description,
      fdcId: match?.fdcId,
      dataType: match?.dataType,
      source: match == null ? 'unmatched' : UsdaFoodDetails.sourceName,
      quantity: quantity,
      unit: unit,
      grams: grams,
      calories: nutrients.calories?.round(),
      proteinGrams: nutrients.proteinGrams,
      carbohydrateGrams: nutrients.carbohydrateGrams,
      fatGrams: nutrients.fatGrams,
      matchConfidence: matchConfidence,
      aiConfidence: aiConfidence,
      isPortionEstimated: portionEstimated,
      isAmbiguous: aiAmbiguous || matchAmbiguous,
    );
  }

  MealAnalysisItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    double? gramsOverride,
    bool clearServing = false,
    bool clearGramsOverride = false,
    double? aiConfidence,
    bool? aiAmbiguous,
    String? ambiguityReason,
    UsdaFoodDetails? match,
    double? matchConfidence,
    bool? matchAmbiguous,
    bool clearMatch = false,
    double? grams,
    bool clearGrams = false,
    ServingResolutionSource? servingSource,
    bool? portionEstimated,
    FoodNutrientProfile? nutrients,
    bool? isSearching,
    String? searchError,
    bool clearSearchError = false,
  }) {
    return MealAnalysisItem(
      id: id,
      name: name ?? this.name,
      quantity: clearServing ? null : quantity ?? this.quantity,
      unit: clearServing ? null : unit ?? this.unit,
      gramsOverride: clearGramsOverride
          ? null
          : gramsOverride ?? this.gramsOverride,
      aiConfidence: aiConfidence ?? this.aiConfidence,
      aiAmbiguous: aiAmbiguous ?? this.aiAmbiguous,
      ambiguityReason: clearMatch
          ? null
          : ambiguityReason ?? this.ambiguityReason,
      match: clearMatch ? null : match ?? this.match,
      matchConfidence: clearMatch
          ? null
          : matchConfidence ?? this.matchConfidence,
      matchAmbiguous: clearMatch
          ? false
          : matchAmbiguous ?? this.matchAmbiguous,
      grams: clearGrams ? null : grams ?? this.grams,
      servingSource: servingSource ?? this.servingSource,
      portionEstimated: portionEstimated ?? this.portionEstimated,
      nutrients: nutrients ?? this.nutrients,
      isSearching: isSearching ?? this.isSearching,
      searchError: clearSearchError ? null : searchError ?? this.searchError,
    );
  }
}
