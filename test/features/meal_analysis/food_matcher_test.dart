import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';
import 'package:nutriai/features/meal_analysis/domain/services/food_matcher.dart';

UsdaFoodSummary _food(String fdcId, String description, {String? dataType}) {
  return UsdaFoodSummary(
    fdcId: fdcId,
    description: description,
    dataType: dataType,
  );
}

/// Mirrors the controller's automatic-match decision so these tests prove a
/// result cannot be applied without explicit user review.
bool _canAutoMatch(FoodMatchResult result) {
  final confidence = result.confidence;
  return result.best != null &&
      confidence != null &&
      confidence >= FoodMatcher.autoMatchThreshold &&
      !result.isAmbiguous;
}

void main() {
  const matcher = FoodMatcher();

  group('FoodMatcher matching precision', () {
    test('does not automatically match Apple to Apple Pie', () {
      final result = matcher.match('Apple', <UsdaFoodSummary>[
        _food('pie', 'Apple pie', dataType: 'SR Legacy'),
      ]);

      expect(result.confidence, lessThan(FoodMatcher.autoMatchThreshold));
      expect(result.confidence, lessThan(0.6));
      expect(result.isAmbiguous, isTrue);
      expect(_canAutoMatch(result), isFalse);
    });

    test('does not automatically match Rice to Rice Noodles', () {
      final result = matcher.match('Rice', <UsdaFoodSummary>[
        _food('noodles', 'Rice noodles', dataType: 'SR Legacy'),
      ]);

      expect(result.confidence, lessThan(FoodMatcher.autoMatchThreshold));
      expect(result.isAmbiguous, isTrue);
      expect(_canAutoMatch(result), isFalse);
    });

    test('does not automatically match Chicken to Chicken Nuggets', () {
      final result = matcher.match('Chicken', <UsdaFoodSummary>[
        _food('nuggets', 'Chicken nuggets', dataType: 'SR Legacy'),
      ]);

      expect(result.confidence, lessThan(FoodMatcher.autoMatchThreshold));
      expect(result.isAmbiguous, isTrue);
      expect(_canAutoMatch(result), isFalse);
    });

    test('exact Apple ranks above Apple Pie', () {
      final result = matcher.match('Apple', <UsdaFoodSummary>[
        _food('pie', 'Apple pie', dataType: 'SR Legacy'),
        _food('apple', 'Apple', dataType: 'Foundation'),
      ]);

      expect(result.candidates.first.food.fdcId, 'apple');
      expect(result.candidates[1].food.fdcId, 'pie');
      expect(result.best?.fdcId, 'apple');
    });

    test('exact Rice ranks above Rice Noodles', () {
      final result = matcher.match('Rice', <UsdaFoodSummary>[
        _food('noodles', 'Rice noodles', dataType: 'SR Legacy'),
        _food('rice', 'Rice', dataType: 'Foundation'),
      ]);

      expect(result.candidates.first.food.fdcId, 'rice');
      expect(result.candidates[1].food.fdcId, 'noodles');
      expect(result.best?.fdcId, 'rice');
    });

    test(
      'a generic food is not displaced by a branded prepared alternative',
      () {
        final result = matcher.match('Apple', <UsdaFoodSummary>[
          _food('branded-pie', 'Apple pie', dataType: 'Branded'),
          _food('foundation-apple', 'Apple, raw', dataType: 'Foundation'),
        ]);

        expect(result.best?.fdcId, 'foundation-apple');
        expect(_canAutoMatch(result), isTrue);
      },
    );

    test(
      'a better branded identity is not displaced by a weaker Foundation one',
      () {
        final result = matcher.match('Apple', <UsdaFoodSummary>[
          _food('foundation-pie', 'Apple pie', dataType: 'Foundation'),
          _food('branded-apple', 'Apple', dataType: 'Branded'),
        ]);

        expect(result.best?.fdcId, 'branded-apple');
      },
    );

    test('an exact match is still eligible for automatic matching', () {
      final result = matcher.match('Apple', <UsdaFoodSummary>[
        _food('apple', 'Apple', dataType: 'Foundation'),
      ]);

      expect(result.best?.fdcId, 'apple');
      expect(result.confidence, greaterThanOrEqualTo(0.9));
      expect(result.isAmbiguous, isFalse);
      expect(_canAutoMatch(result), isTrue);
    });

    test(
      'a reordered near-exact name is still eligible for automatic matching',
      () {
        final result = matcher.match(
          'Grilled chicken breast',
          <UsdaFoodSummary>[
            _food('chicken', 'Chicken breast, grilled', dataType: 'Foundation'),
          ],
        );

        expect(result.best?.fdcId, 'chicken');
        expect(result.isAmbiguous, isFalse);
        expect(_canAutoMatch(result), isTrue);
      },
    );

    test('a generic ingredient still matches a plain prepared-state entry', () {
      final result = matcher.match('Rice', <UsdaFoodSummary>[
        _food('rice', 'Rice, cooked', dataType: 'Foundation'),
      ]);

      expect(result.best?.fdcId, 'rice');
      expect(_canAutoMatch(result), isTrue);
    });
  });
}
