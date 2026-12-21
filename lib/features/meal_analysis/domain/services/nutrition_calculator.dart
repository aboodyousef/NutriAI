import '../entities/food_nutrition_reference.dart';
import '../entities/nutrition_estimate.dart';
import 'serving_converter.dart';

/// Scales verified reference nutrients to a serving and totals a meal.
///
/// The calculator never fills missing nutrients with zero. When any item lacks
/// a nutrient, the meal total for that nutrient stays `null`.
class NutritionCalculator {
  const NutritionCalculator({this.servingConverter = const ServingConverter()});

  final ServingConverter servingConverter;

  /// Calculates one item without requiring the rest of the meal.
  CalculatedItemNutrition calculateItem(NutritionItemInput input) {
    final reference = input.reference;
    final serving = servingConverter.resolve(
      quantity: input.quantity,
      unit: input.unit,
      gramsOverride: input.gramsOverride,
      portions: reference?.portions ?? const <FoodPortion>[],
    );

    final grams = serving.grams;
    if (reference == null || grams == null) {
      return CalculatedItemNutrition(
        nutrients: const FoodNutrientProfile(),
        serving: serving,
      );
    }

    return CalculatedItemNutrition(
      nutrients: reference.per100Grams.scaled(grams / 100),
      serving: serving,
    );
  }

  /// Calculates every item and aggregates totals only where complete.
  MealNutritionEstimate calculate(Iterable<NutritionItemInput> inputs) {
    final items = <CalculatedItemNutrition>[];
    for (final input in inputs) {
      items.add(calculateItem(input));
    }

    return MealNutritionEstimate(
      items: List<CalculatedItemNutrition>.unmodifiable(items),
      total: _total(items),
    );
  }

  FoodNutrientProfile _total(List<CalculatedItemNutrition> items) {
    if (items.isEmpty) {
      return const FoodNutrientProfile();
    }

    return FoodNutrientProfile(
      calories: _sum(items, (item) => item.nutrients.calories),
      proteinGrams: _sum(items, (item) => item.nutrients.proteinGrams),
      carbohydrateGrams: _sum(
        items,
        (item) => item.nutrients.carbohydrateGrams,
      ),
      fatGrams: _sum(items, (item) => item.nutrients.fatGrams),
    );
  }

  double? _sum(
    List<CalculatedItemNutrition> items,
    double? Function(CalculatedItemNutrition item) read,
  ) {
    var total = 0.0;

    for (final item in items) {
      final value = read(item);
      if (value == null) {
        return null;
      }
      total += value;
    }

    return total;
  }
}
