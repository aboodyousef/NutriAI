import '../entities/food_nutrition_reference.dart';
import '../entities/serving_resolution.dart';

/// Converts an estimated serving into grams.
///
/// Only defined mass units are converted directly. Volume units such as cups or
/// millilitres are converted only when the reference source supplies a matching
/// portion with a gram weight; this avoids inventing a density.
class ServingConverter {
  const ServingConverter();

  static const double _gramsPerOunce = 28.349523125;
  static const double _gramsPerPound = 453.59237;

  ServingResolution resolve({
    double? quantity,
    String? unit,
    double? gramsOverride,
    List<FoodPortion> portions = const <FoodPortion>[],
  }) {
    if (gramsOverride != null) {
      if (gramsOverride <= 0) {
        return const ServingResolution.unresolved();
      }

      return ServingResolution(
        grams: gramsOverride,
        source: ServingResolutionSource.userOverride,
      );
    }

    final amount = quantity;
    if (amount == null || !amount.isFinite || amount <= 0) {
      return const ServingResolution.unresolved();
    }

    final normalized = _normalizeUnit(unit);
    if (normalized.isEmpty) {
      return const ServingResolution.unresolved();
    }

    final massGrams = _gramsForMassUnit(normalized, amount);
    if (massGrams != null) {
      return ServingResolution(
        grams: massGrams,
        source: normalized == 'g'
            ? ServingResolutionSource.grams
            : ServingResolutionSource.massUnit,
      );
    }

    final portion = _bestPortion(normalized, portions);
    if (portion == null) {
      return const ServingResolution.unresolved();
    }

    return ServingResolution(
      grams: amount / portion.amount * portion.gramWeight,
      source: ServingResolutionSource.usdaPortion,
      isEstimated: true,
    );
  }

  double? _gramsForMassUnit(String unit, double amount) {
    return switch (unit) {
      'g' => amount,
      'kg' => amount * 1000,
      'mg' => amount / 1000,
      'oz' => amount * _gramsPerOunce,
      'lb' => amount * _gramsPerPound,
      _ => null,
    };
  }

  FoodPortion? _bestPortion(String unit, List<FoodPortion> portions) {
    FoodPortion? best;
    var bestScore = 0;

    for (final portion in portions) {
      if (!portion.isValid) {
        continue;
      }

      final score = _portionScore(unit, portion);
      if (score > bestScore) {
        best = portion;
        bestScore = score;
      }
    }

    return best;
  }

  int _portionScore(String unit, FoodPortion portion) {
    final portionUnit = _normalizeUnit(portion.unit);
    if (portionUnit.isEmpty) {
      return 0;
    }

    if (portionUnit == unit) {
      return 2;
    }

    final modifier = _normalizeUnit(portion.modifier);
    if (modifier.isEmpty) {
      return 0;
    }

    for (final token in modifier.split(' ')) {
      if (_singular(token) == unit) {
        return 1;
      }
    }

    return 0;
  }

  static String _normalizeUnit(String? value) {
    if (value == null) {
      return '';
    }

    var normalized = value
        .toLowerCase()
        .replaceAll('.', '')
        .replaceAll(',', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (normalized.isEmpty) {
      return '';
    }

    if (normalized.contains(' ')) {
      // Multi-word units keep their full form; only single-word aliases are
      // collapsed below.
      return normalized;
    }

    return switch (normalized) {
      'g' || 'gram' || 'grams' || 'gm' || 'gms' => 'g',
      'kg' || 'kilogram' || 'kilograms' || 'kilo' || 'kilos' => 'kg',
      'mg' || 'milligram' || 'milligrams' => 'mg',
      'oz' || 'ounce' || 'ounces' => 'oz',
      'lb' || 'lbs' || 'pound' || 'pounds' => 'lb',
      'l' || 'liter' || 'liters' || 'litre' || 'litres' => 'l',
      'ml' ||
      'milliliter' ||
      'milliliters' ||
      'millilitre' ||
      'millilitres' => 'ml',
      _ => _singular(normalized),
    };
  }

  static String _singular(String value) {
    if (value.endsWith('ies') && value.length > 4) {
      return '${value.substring(0, value.length - 3)}y';
    }
    if (value.length > 4 &&
        (value.endsWith('sses') ||
            value.endsWith('shes') ||
            value.endsWith('ches') ||
            value.endsWith('xes') ||
            value.endsWith('zes'))) {
      return value.substring(0, value.length - 2);
    }
    if (value.endsWith('s') && !value.endsWith('ss') && value.length > 3) {
      return value.substring(0, value.length - 1);
    }
    return value;
  }
}
