/// Macronutrient values for a known quantity of food.
///
/// Each field is independently nullable. A missing value means the source did
/// not provide that nutrient; it is never treated as zero.
class FoodNutrientProfile {
  const FoodNutrientProfile({
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
  });

  /// Energy in kilocalories.
  final double? calories;

  /// Protein in grams.
  final double? proteinGrams;

  /// Carbohydrates in grams.
  final double? carbohydrateGrams;

  /// Fat in grams.
  final double? fatGrams;

  bool get hasAny =>
      calories != null ||
      proteinGrams != null ||
      carbohydrateGrams != null ||
      fatGrams != null;

  /// Whether every value required by the app's daily totals is present.
  bool get isComplete =>
      calories != null &&
      proteinGrams != null &&
      carbohydrateGrams != null &&
      fatGrams != null;

  /// Scales every available value by [factor].
  ///
  /// Missing values stay missing. A factor of zero keeps available values at
  /// zero because a zero-gram portion genuinely contains no nutrients.
  FoodNutrientProfile scaled(double factor) {
    if (factor < 0) {
      throw ArgumentError.value(factor, 'factor', 'Cannot be negative.');
    }

    return FoodNutrientProfile(
      calories: calories == null ? null : calories! * factor,
      proteinGrams: proteinGrams == null ? null : proteinGrams! * factor,
      carbohydrateGrams: carbohydrateGrams == null
          ? null
          : carbohydrateGrams! * factor,
      fatGrams: fatGrams == null ? null : fatGrams! * factor,
    );
  }
}

/// A named portion with a known gram weight from a nutrition reference source.
class FoodPortion {
  const FoodPortion({
    required this.amount,
    required this.unit,
    required this.gramWeight,
    this.modifier,
  });

  /// Number of units in this reference portion.
  final double amount;

  /// Unit label such as `cup`, `piece`, or `slice`.
  final String unit;

  /// Weight of [amount] units of this portion, in grams.
  final double gramWeight;

  /// Optional source description such as `1 cup, sliced`.
  final String? modifier;

  bool get isValid => amount > 0 && gramWeight > 0 && unit.trim().isNotEmpty;
}

/// A food record that can be used to calculate nutrition for a serving.
///
/// [sourceId] and [source] preserve provenance so a confirmed meal can always
/// be traced back to the reference record that produced its values.
class FoodNutritionReference {
  const FoodNutritionReference({
    required this.sourceId,
    required this.source,
    required this.description,
    required this.per100Grams,
    this.dataType,
    this.portions = const <FoodPortion>[],
  });

  /// Identifier in the reference source, for example a USDA `fdcId`.
  final String sourceId;

  /// Stable source identifier, for example `usda_fdc`.
  final String source;

  /// Full description from the reference source.
  final String description;

  /// Nutrient values per 100 grams of the food.
  final FoodNutrientProfile per100Grams;

  /// Optional source classification such as `Foundation` or `Branded`.
  final String? dataType;

  /// Named portions that can be converted to grams.
  final List<FoodPortion> portions;
}
