import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/features/meal_history/data/mappers/meal_mapper.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal_food_item.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

void main() {
  group('meal mapper', () {
    test('maps a complete meal document', () {
      final consumedAt = DateTime(2026, 1, 2, 13, 30);
      final createdAt = DateTime(2026, 1, 2, 13, 35);

      final meal = mealFromFirestore(
        <String, dynamic>{
          'userId': 'user-1',
          'foodName': 'Chicken bowl',
          'imageUrl': 'https://example.com/meal.jpg',
          'imageStoragePath': null,
          'imageSource': 'camera',
          'servingDescription': '1 bowl',
          'servingGrams': 420.0,
          'calories': 560,
          'proteinGrams': 42.0,
          'carbohydrateGrams': 50.0,
          'fatGrams': 18.0,
          'mealType': 'lunch',
          'consumedAt': Timestamp.fromDate(consumedAt),
          'createdAt': Timestamp.fromDate(createdAt),
          'status': 'analyzed',
          'detectedFoods': <Object>['Chicken', 'Rice'],
          'ingredients': <Object>['Chicken', 'Rice', 'Spinach'],
        },
        'meal-1',
        expectedUserId: 'user-1',
      );

      expect(meal, isNotNull);
      expect(meal!.id, 'meal-1');
      expect(meal.userId, 'user-1');
      expect(meal.foodName, 'Chicken bowl');
      expect(meal.imageUrl, 'https://example.com/meal.jpg');
      expect(meal.imageSource, MealImageSource.camera);
      expect(meal.servingDescription, '1 bowl');
      expect(meal.servingGrams, 420.0);
      expect(meal.calories, 560);
      expect(meal.proteinGrams, 42.0);
      expect(meal.carbohydrateGrams, 50.0);
      expect(meal.fatGrams, 18.0);
      expect(meal.mealType, MealPeriod.lunch);
      expect(meal.consumedAt, consumedAt);
      expect(meal.createdAt, createdAt);
      expect(meal.status, MealStatus.analyzed);
      expect(meal.detectedFoods, <String>['Chicken', 'Rice']);
      expect(meal.ingredients, <String>['Chicken', 'Rice', 'Spinach']);
      expect(meal.hasCompleteNutrition, isTrue);
    });

    test('returns null for malformed or mismatched ownership data', () {
      final base = <String, dynamic>{
        'userId': 'user-1',
        'mealType': 'dinner',
        'consumedAt': Timestamp.fromDate(DateTime(2026, 1, 2, 19)),
        'status': 'pending',
      };

      expect(
        mealFromFirestore(base, 'meal-1', expectedUserId: 'other-user'),
        isNull,
      );
      expect(
        mealFromFirestore(
          <String, dynamic>{...base}..remove('consumedAt'),
          'meal-2',
          expectedUserId: 'user-1',
        ),
        isNull,
      );
      expect(
        mealFromFirestore(
          <String, dynamic>{...base, 'mealType': 'unknown'},
          'meal-3',
          expectedUserId: 'user-1',
        ),
        isNull,
      );
    });

    test('reads canonical meal fields and ignores malformed status', () {
      final meal = mealFromFirestore(
        <String, dynamic>{
          'userId': 'user-1',
          'foodName': 'Salad',
          'servingSize': 1.5,
          'servingUnit': 'cup',
          'calories': 210,
          'protein': 12.0,
          'carbohydrates': 18.0,
          'fat': 9.0,
          'mealType': 'lunch',
          'consumedAt': Timestamp.fromDate(DateTime(2026, 1, 2, 13)),
          'analysisStatus': 'analyzed',
        },
        'meal-canonical',
        expectedUserId: 'user-1',
      );

      expect(meal, isNotNull);
      expect(meal!.servingSize, 1.5);
      expect(meal.servingUnit, 'cup');
      expect(meal.servingGrams, isNull);
      expect(meal.proteinGrams, 12);
      expect(meal.carbohydrateGrams, 18);
      expect(meal.fatGrams, 9);
      expect(meal.analysisStatus, MealStatus.analyzed);

      final withoutStatus = <String, dynamic>{
        'userId': 'user-1',
        'mealType': 'lunch',
        'consumedAt': Timestamp.fromDate(DateTime(2026, 1, 2, 13)),
      };
      final unknownStatus = <String, dynamic>{
        ...withoutStatus,
        'status': 'mystery',
      };

      expect(
        mealFromFirestore(
          withoutStatus,
          'meal-no-status',
          expectedUserId: 'user-1',
        ),
        isNull,
      );
      expect(
        mealFromFirestore(
          unknownStatus,
          'meal-bad-status',
          expectedUserId: 'user-1',
        ),
        isNull,
      );
    });

    test('maps confirmed items, AI metadata, and missing nutrients', () {
      final recognizedAt = DateTime(2026, 1, 2, 12, 50);
      final confirmedAt = DateTime(2026, 1, 2, 13);

      final meal = mealFromFirestore(
        <String, dynamic>{
          'userId': 'user-1',
          'foodName': 'Chicken and rice',
          'mealType': 'lunch',
          'consumedAt': Timestamp.fromDate(DateTime(2026, 1, 2, 13)),
          'analysisStatus': 'analyzed',
          'status': 'analyzed',
          'calories': 600,
          'proteinGrams': 45.0,
          'carbohydrateGrams': 55.0,
          'fatGrams': 16.0,
          'aiProvider': 'gemini',
          'aiModel': 'gemini-3.5-flash-lite',
          'aiPromptVersion': '2026-11-19.1',
          'aiConfidence': 0.88,
          'aiRecognizedAt': Timestamp.fromDate(recognizedAt),
          'confirmedAt': Timestamp.fromDate(confirmedAt),
          'confirmedByUser': true,
          'nutritionSource': 'usda_fdc',
          'foodItems': <Object>[
            <String, dynamic>{
              'name': 'Chicken breast',
              'matchedName': 'Chicken breast, grilled',
              'fdcId': '12345',
              'dataType': 'Foundation',
              'source': 'usda_fdc',
              'quantity': 150.0,
              'unit': 'g',
              'grams': 150.0,
              'calories': 248,
              'proteinGrams': 46.5,
              'carbohydrateGrams': 0.0,
              'fatGrams': 5.4,
              'matchConfidence': 0.95,
              'aiConfidence': 0.91,
              'isPortionEstimated': false,
              'isAmbiguous': false,
            },
            <String, dynamic>{
              'name': 'Rice',
              'source': 'unmatched',
              'quantity': 1.0,
              'unit': 'cup',
              'calories': 205,
              // Fat is intentionally missing rather than zero.
            },
          ],
        },
        'meal-1',
        expectedUserId: 'user-1',
      );

      expect(meal, isNotNull);
      expect(meal!.isConfirmed, isTrue);
      expect(meal.confirmedByUser, isTrue);
      expect(meal.confirmedAt, confirmedAt);
      expect(meal.aiProvider, 'gemini');
      expect(meal.aiModel, 'gemini-3.5-flash-lite');
      expect(meal.aiPromptVersion, '2026-11-19.1');
      expect(meal.aiConfidence, closeTo(0.88, 0.001));
      expect(meal.aiRecognizedAt, recognizedAt);
      expect(meal.nutritionSource, 'usda_fdc');
      expect(meal.foodItems, hasLength(2));

      final chicken = meal.foodItems.first;
      expect(chicken.fdcId, '12345');
      expect(chicken.isMatched, isTrue);
      expect(chicken.hasCompleteNutrition, isTrue);
      expect(chicken.calories, 248);

      final rice = meal.foodItems.last;
      expect(rice.isMatched, isFalse);
      expect(rice.fatGrams, isNull);
      expect(rice.hasCompleteNutrition, isFalse);
    });

    test('keeps review status and unconfirmed metadata honest', () {
      final meal = mealFromFirestore(
        <String, dynamic>{
          'userId': 'user-1',
          'foodName': 'Soup',
          'mealType': 'dinner',
          'consumedAt': Timestamp.fromDate(DateTime(2026, 1, 2, 19)),
          'analysisStatus': 'needsReview',
          'status': 'needsReview',
          'confirmedByUser': false,
          'confirmedAt': null,
        },
        'meal-review',
        expectedUserId: 'user-1',
      );

      expect(meal, isNotNull);
      expect(meal!.status, MealStatus.needsReview);
      expect(meal.isConfirmed, isFalse);
      expect(meal.hasCompleteNutrition, isFalse);
    });

    test('builds create and update payloads without fabricated values', () {
      final meal = Meal(
        id: 'meal-1',
        userId: 'user-1',
        foodName: '',
        imageStoragePath: '/tmp/meal.jpg',
        imageSource: MealImageSource.gallery,
        mealType: MealPeriod.breakfast,
        consumedAt: DateTime(2026, 1, 2, 8),
        status: MealStatus.pending,
        foodItems: const <MealFoodItem>[
          MealFoodItem(
            name: 'Oats',
            source: 'unmatched',
            quantity: 1,
            unit: 'cup',
          ),
        ],
        aiProvider: 'gemini',
        aiConfidence: 0.8,
      );

      final create = newMealPayload(meal);
      final update = updateMealPayload(meal);

      expect(create['userId'], 'user-1');
      expect(create['foodName'], '');
      expect(create['imageStoragePath'], '/tmp/meal.jpg');
      expect(create['imageSource'], 'gallery');
      expect(create['mealType'], 'breakfast');
      expect(create['status'], 'pending');
      expect(create['analysisStatus'], 'pending');
      expect(create.containsKey('servingSize'), isTrue);
      expect(create.containsKey('servingUnit'), isTrue);
      expect(create.containsKey('protein'), isTrue);
      expect(create.containsKey('carbohydrates'), isTrue);
      expect(create.containsKey('fat'), isTrue);
      expect(create['createdAt'], isA<FieldValue>());
      expect(create['calories'], isNull);
      expect(create['aiProvider'], 'gemini');
      expect(create['confirmedByUser'], isFalse);
      expect(create['foodItems'], hasLength(1));
      expect((create['foodItems'] as List<Object?>).single, isA<Map>());

      expect(update.containsKey('createdAt'), isFalse);
      expect(update['analysisStatus'], 'pending');
      expect(update['protein'], isNull);
      expect(update['userId'], 'user-1');
      expect(update['consumedAt'], isA<Timestamp>());
      expect(update['aiConfidence'], closeTo(0.8, 0.001));
      expect(update['nutritionSource'], isNull);
    });
  });
}
