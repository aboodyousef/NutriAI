/// A confirmed food item stored with a meal.
///
/// The item preserves the recognized name, the matched reference identity, the
/// serving, the calculated nutrients, and confidence metadata. Nullable
/// nutrients mean the reference record did not provide them; they are never
/// stored as zero unless the source actually reported zero.
class MealFoodItem {
  const MealFoodItem({
    required this.name,
    this.matchedName,
    this.fdcId,
    this.dataType,
    this.source = 'usda_fdc',
    this.quantity,
    this.unit,
    this.grams,
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
    this.matchConfidence,
    this.aiConfidence,
    this.isPortionEstimated = false,
    this.isAmbiguous = false,
  });

  /// Name the user confirmed for this item.
  final String name;

  /// Full description from the reference source, when matched.
  final String? matchedName;

  /// Reference identifier such as a USDA `fdcId`.
  final String? fdcId;

  /// Reference classification such as `Foundation` or `Branded`.
  final String? dataType;

  /// Reference source identifier, for example `usda_fdc`.
  final String source;

  /// Serving amount estimated by AI or corrected by the user.
  final double? quantity;

  /// Unit paired with [quantity].
  final String? unit;

  /// Resolved serving weight in grams, when conversion succeeded.
  final double? grams;

  /// Calculated energy for this item in kilocalories.
  final int? calories;

  /// Calculated protein for this item in grams.
  final double? proteinGrams;

  /// Calculated carbohydrates for this item in grams.
  final double? carbohydrateGrams;

  /// Calculated fat for this item in grams.
  final double? fatGrams;

  /// Confidence of the reference match, from 0 to 1.
  final double? matchConfidence;

  /// AI confidence in the original identification, from 0 to 1.
  final double? aiConfidence;

  /// Whether the gram weight came from a named reference portion.
  final bool isPortionEstimated;

  /// Whether the AI flagged the identity or portion as uncertain.
  final bool isAmbiguous;

  bool get isMatched => fdcId != null && fdcId!.trim().isNotEmpty;

  bool get hasCompleteNutrition =>
      calories != null &&
      proteinGrams != null &&
      carbohydrateGrams != null &&
      fatGrams != null;

  String get displayName {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'Food item' : trimmed;
  }
}
