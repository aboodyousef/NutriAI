import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/features/meal_analysis/domain/entities/food_nutrition_reference.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/nutrition_estimate.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/serving_resolution.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';
import 'package:nutriai/features/meal_analysis/domain/services/food_matcher.dart';
import 'package:nutriai/features/meal_analysis/domain/services/nutrition_calculator.dart';
import 'package:nutriai/features/meal_analysis/domain/services/serving_converter.dart';

FoodNutritionReference _reference({
  double calories = 200,
  double protein = 10,
  double carbohydrates = 20,
  double fat = 5,
  List<FoodPortion> portions = const <FoodPortion>[],
}) {
  return FoodNutritionReference(
    sourceId: '12345',
    source: UsdaFoodDetails.sourceName,
    description: 'Reference food',
    per100Grams: FoodNutrientProfile(
      calories: calories,
      proteinGrams: protein,
      carbohydrateGrams: carbohydrates,
      fatGrams: fat,
    ),
    portions: portions,
  );
}

FoodNutritionReference _partialReference() {
  return const FoodNutritionReference(
    sourceId: 'partial',
    source: UsdaFoodDetails.sourceName,
    description: 'Reference food with missing fat',
    per100Grams: FoodNutrientProfile(
      calories: 100,
      proteinGrams: 5,
      carbohydrateGrams: 10,
    ),
  );
}

void main() {
  group('ServingConverter', () {
    const converter = ServingConverter();

    test('converts mass units directly', () {
      final grams = converter.resolve(quantity: 150, unit: 'g');
      expect(grams.grams, 150);
      expect(grams.source, ServingResolutionSource.grams);
      expect(grams.isEstimated, isFalse);

      final ounces = converter.resolve(quantity: 2, unit: 'oz');
      expect(ounces.grams, closeTo(56.699, 0.001));
      expect(ounces.source, ServingResolutionSource.massUnit);
    });

    test('uses a named USDA portion for household units', () {
      final serving = converter.resolve(
        quantity: 0.5,
        unit: 'cup',
        portions: const <FoodPortion>[
          FoodPortion(amount: 1, unit: 'cup', gramWeight: 240),
        ],
      );

      expect(serving.grams, 120);
      expect(serving.source, ServingResolutionSource.usdaPortion);
      expect(serving.isEstimated, isTrue);
    });

    test('does not invent a density for unknown units', () {
      final serving = converter.resolve(quantity: 1, unit: 'bowl');

      expect(serving.grams, isNull);
      expect(serving.source, ServingResolutionSource.unresolved);
    });

    test('prefers an explicit user gram weight', () {
      final serving = converter.resolve(
        quantity: 1,
        unit: 'cup',
        gramsOverride: 85,
        portions: const <FoodPortion>[
          FoodPortion(amount: 1, unit: 'cup', gramWeight: 240),
        ],
      );

      expect(serving.grams, 85);
      expect(serving.source, ServingResolutionSource.userOverride);
    });

    test('rejects non-positive amounts', () {
      expect(converter.resolve(quantity: 0, unit: 'g').grams, isNull);
      expect(converter.resolve(quantity: -1, unit: 'g').grams, isNull);
      expect(converter.resolve(quantity: 1, unit: '').grams, isNull);
    });
  });

  group('NutritionCalculator', () {
    const calculator = NutritionCalculator();

    test('scales per-100-gram nutrients to the resolved serving', () {
      final item = calculator.calculateItem(
        NutritionItemInput(reference: _reference(), quantity: 150, unit: 'g'),
      );

      expect(item.serving.grams, 150);
      expect(item.nutrients.calories, closeTo(300, 0.001));
      expect(item.nutrients.proteinGrams, closeTo(15, 0.001));
      expect(item.nutrients.carbohydrateGrams, closeTo(30, 0.001));
      expect(item.nutrients.fatGrams, closeTo(7.5, 0.001));
    });

    test('totals multiple matched items', () {
      final estimate = calculator.calculate(<NutritionItemInput>[
        NutritionItemInput(reference: _reference(), quantity: 100, unit: 'g'),
        NutritionItemInput(
          reference: _reference(
            calories: 100,
            protein: 20,
            carbohydrates: 5,
            fat: 2,
          ),
          quantity: 200,
          unit: 'g',
        ),
      ]);

      expect(estimate.items, hasLength(2));
      expect(estimate.total.calories, closeTo(400, 0.001));
      expect(estimate.total.proteinGrams, closeTo(50, 0.001));
      expect(estimate.total.carbohydrateGrams, closeTo(30, 0.001));
      expect(estimate.total.fatGrams, closeTo(9, 0.001));
    });

    test('keeps a missing nutrient unavailable instead of zero', () {
      final estimate = calculator.calculate(<NutritionItemInput>[
        NutritionItemInput(reference: _reference(), quantity: 100, unit: 'g'),
        NutritionItemInput(
          reference: _partialReference(),
          quantity: 100,
          unit: 'g',
        ),
      ]);

      expect(estimate.total.calories, closeTo(300, 0.001));
      expect(estimate.total.proteinGrams, closeTo(15, 0.001));
      expect(estimate.total.carbohydrateGrams, closeTo(30, 0.001));
      expect(estimate.total.fatGrams, isNull);
      expect(estimate.hasCompleteNutrition, isFalse);
    });

    test('an unmatched item keeps every total unavailable', () {
      final estimate = calculator.calculate(<NutritionItemInput>[
        NutritionItemInput(reference: _reference(), quantity: 100, unit: 'g'),
        const NutritionItemInput(quantity: 1, unit: 'piece'),
      ]);

      expect(estimate.total.calories, isNull);
      expect(estimate.total.proteinGrams, isNull);
      expect(estimate.total.carbohydrateGrams, isNull);
      expect(estimate.total.fatGrams, isNull);
      expect(estimate.hasAnyNutrition, isFalse);
    });

    test('an unresolved serving produces no nutrition', () {
      final item = calculator.calculateItem(
        NutritionItemInput(reference: _reference(), quantity: 1, unit: 'bowl'),
      );

      expect(item.nutrients.hasAny, isFalse);
      expect(item.serving.grams, isNull);
    });

    test('rejects a zero-gram override instead of inventing a serving', () {
      final item = calculator.calculateItem(
        NutritionItemInput(reference: _reference(), gramsOverride: 0),
      );

      expect(item.nutrients.hasAny, isFalse);
      expect(item.serving.grams, isNull);
    });
  });

  group('FoodMatcher', () {
    const matcher = FoodMatcher();

    const chicken = UsdaFoodSummary(
      fdcId: '1',
      description: 'Chicken breast, grilled',
    );
    const banana = UsdaFoodSummary(fdcId: '2', description: 'Bananas, raw');

    test('returns the exact candidate with high confidence', () {
      final result = matcher.match(
        'Grilled chicken breast',
        const <UsdaFoodSummary>[chicken, banana],
      );

      expect(result.best?.fdcId, '1');
      expect(result.confidence, greaterThanOrEqualTo(0.9));
      expect(result.isAmbiguous, isFalse);
    });

    test('marks a near tie as ambiguous', () {
      final result = matcher.match('Chicken', const <UsdaFoodSummary>[
        UsdaFoodSummary(fdcId: '1', description: 'Chicken breast'),
        UsdaFoodSummary(fdcId: '2', description: 'Chicken thigh'),
      ]);

      expect(result.best, isNotNull);
      expect(result.isAmbiguous, isTrue);
    });

    test('does not match unrelated candidates', () {
      final result = matcher.match('Banana', const <UsdaFoodSummary>[chicken]);

      expect(result.best, isNull);
      expect(result.confidence, isNull);
      expect(result.isAmbiguous, isFalse);
    });

    test('returns an empty result without candidates', () {
      final result = matcher.match('Rice', const <UsdaFoodSummary>[]);

      expect(result.candidates, isEmpty);
      expect(result.best, isNull);
      expect(result.confidence, isNull);
    });
  });
}
