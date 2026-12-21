import 'food_nutrition_reference.dart';

/// USDA FoodData Central search hit.
class UsdaFoodSummary {
  const UsdaFoodSummary({
    required this.fdcId,
    required this.description,
    this.dataType,
    this.brandOwner,
    this.brandName,
  });

  /// USDA FoodData Central identifier.
  final String fdcId;

  /// Full food description.
  final String description;

  /// Source data set such as `Foundation`, `SR Legacy`, or `Branded`.
  final String? dataType;

  /// Brand owner for branded records.
  final String? brandOwner;

  /// Brand name for branded records.
  final String? brandName;

  /// Compact label for match dialogs.
  String get displayLabel {
    final brand = brandName ?? brandOwner;
    if (brand == null || brand.trim().isEmpty) {
      return description;
    }
    return '$description · $brand';
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'fdcId': fdcId,
      'description': description,
      'dataType': dataType,
      'brandOwner': brandOwner,
      'brandName': brandName,
    };
  }

  static UsdaFoodSummary? fromJson(Object? value) {
    if (value is! Map) {
      return null;
    }

    final fdcId = _string(value['fdcId']);
    final description = _string(value['description']);
    if (fdcId == null || description == null) {
      return null;
    }

    return UsdaFoodSummary(
      fdcId: fdcId,
      description: description,
      dataType: _string(value['dataType']),
      brandOwner: _string(value['brandOwner']),
      brandName: _string(value['brandName']),
    );
  }

  static String? _string(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// Full USDA food record used for nutrition calculation.
class UsdaFoodDetails {
  const UsdaFoodDetails({
    required this.fdcId,
    required this.description,
    required this.nutrientsPer100Grams,
    this.dataType,
    this.brandOwner,
    this.brandName,
    this.portions = const <FoodPortion>[],
  });

  static const String sourceName = 'usda_fdc';

  final String fdcId;
  final String description;
  final FoodNutrientProfile nutrientsPer100Grams;
  final String? dataType;
  final String? brandOwner;
  final String? brandName;
  final List<FoodPortion> portions;

  FoodNutritionReference toNutritionReference() {
    return FoodNutritionReference(
      sourceId: fdcId,
      source: sourceName,
      description: description,
      dataType: dataType,
      per100Grams: nutrientsPer100Grams,
      portions: portions,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'fdcId': fdcId,
      'description': description,
      'dataType': dataType,
      'brandOwner': brandOwner,
      'brandName': brandName,
      'nutrientsPer100Grams': <String, dynamic>{
        'calories': nutrientsPer100Grams.calories,
        'proteinGrams': nutrientsPer100Grams.proteinGrams,
        'carbohydrateGrams': nutrientsPer100Grams.carbohydrateGrams,
        'fatGrams': nutrientsPer100Grams.fatGrams,
      },
      'portions': <Map<String, dynamic>>[
        for (final portion in portions)
          <String, dynamic>{
            'amount': portion.amount,
            'unit': portion.unit,
            'gramWeight': portion.gramWeight,
            'modifier': portion.modifier,
          },
      ],
    };
  }

  static UsdaFoodDetails? fromJson(Object? value) {
    if (value is! Map) {
      return null;
    }

    final fdcId = _string(value['fdcId']);
    final description = _string(value['description']);
    final nutrients = value['nutrientsPer100Grams'];
    if (fdcId == null || description == null || nutrients is! Map) {
      return null;
    }

    final portions = <FoodPortion>[];
    final rawPortions = value['portions'];
    if (rawPortions is Iterable) {
      for (final raw in rawPortions) {
        if (raw is! Map) {
          continue;
        }
        final amount = _double(raw['amount']);
        final gramWeight = _double(raw['gramWeight']);
        final unit = _string(raw['unit']);
        if (amount == null || gramWeight == null || unit == null) {
          continue;
        }

        final portion = FoodPortion(
          amount: amount,
          unit: unit,
          gramWeight: gramWeight,
          modifier: _string(raw['modifier']),
        );
        if (portion.isValid) {
          portions.add(portion);
        }
      }
    }

    return UsdaFoodDetails(
      fdcId: fdcId,
      description: description,
      dataType: _string(value['dataType']),
      brandOwner: _string(value['brandOwner']),
      brandName: _string(value['brandName']),
      nutrientsPer100Grams: FoodNutrientProfile(
        calories: _double(nutrients['calories']),
        proteinGrams: _double(nutrients['proteinGrams']),
        carbohydrateGrams: _double(nutrients['carbohydrateGrams']),
        fatGrams: _double(nutrients['fatGrams']),
      ),
      portions: List<FoodPortion>.unmodifiable(portions),
    );
  }

  static String? _string(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static double? _double(Object? value) {
    if (value is! num || !value.isFinite) {
      return null;
    }
    return value.toDouble();
  }
}
