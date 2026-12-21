import 'package:nutriai/features/meal_analysis/domain/entities/food_recognition_result.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/meal_nutrition.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_storage.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal_food_item.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

import 'meal_analysis_item.dart';

/// Converts the editable review state into the persisted meal record.
///
/// Keeping this mapping outside the controller makes persistence metadata and
/// the confirmed-versus-pending distinction explicit without mixing it into
/// asynchronous UI state management.
class MealRecordMapper {
  const MealRecordMapper();

  Meal map({
    required String id,
    required String userId,
    required MealImage image,
    required UploadedMealImage uploadedImage,
    required List<MealAnalysisItem> items,
    required List<String> ingredients,
    required MealNutrition? nutrition,
    FoodRecognitionResult? recognition,
    required DateTime consumedAt,
  }) {
    final confirmed = items.isNotEmpty;
    final singleItem = confirmed && items.length == 1 ? items.single : null;
    final names = items
        .map((item) => item.displayName)
        .where((name) => name.trim().isNotEmpty)
        .toList(growable: false);

    return Meal(
      id: id,
      clientGeneratedId: true,
      userId: userId,
      foodName: confirmed ? _mealName(names) : '',
      imageUrl: uploadedImage.downloadUrl,
      imageStoragePath: uploadedImage.storagePath,
      imageSource: image.source,
      servingDescription: confirmed
          ? singleItem?.servingLabel ??
                (items.length > 1 ? '${items.length} foods' : null)
          : null,
      servingSize: singleItem?.quantity,
      servingUnit: singleItem?.unit,
      servingGrams: singleItem?.grams,
      calories: confirmed ? nutrition?.calories : null,
      proteinGrams: confirmed ? nutrition?.proteinGrams : null,
      carbohydrateGrams: confirmed ? nutrition?.carbohydrateGrams : null,
      fatGrams: confirmed ? nutrition?.fatGrams : null,
      mealType: _mealPeriodFor(consumedAt),
      consumedAt: consumedAt,
      status: confirmed ? MealStatus.analyzed : MealStatus.pending,
      detectedFoods: confirmed ? names : const <String>[],
      ingredients: confirmed
          ? ingredients.toList(growable: false)
          : const <String>[],
      foodItems: confirmed
          ? items.map((item) => item.toMealFoodItem()).toList(growable: false)
          : const <MealFoodItem>[],
      // Provider metadata is attached only when an AI result contributed to
      // the confirmed items. Manual-only reviews make no provider claim.
      aiProvider: confirmed ? recognition?.providerId : null,
      aiModel: confirmed ? recognition?.modelId : null,
      aiPromptVersion: confirmed ? recognition?.promptVersion : null,
      aiConfidence: confirmed ? recognition?.averageConfidence : null,
      aiRecognizedAt: confirmed ? recognition?.recognizedAt : null,
      confirmedAt: confirmed ? consumedAt : null,
      confirmedByUser: confirmed,
      nutritionSource:
          confirmed && nutrition != null && items.any((item) => item.hasMatch)
          ? UsdaFoodDetails.sourceName
          : null,
    );
  }

  String _mealName(List<String> names) {
    if (names.isEmpty) {
      return '';
    }
    if (names.length == 1) {
      return names.first;
    }
    return names.take(2).join(' & ');
  }

  MealPeriod _mealPeriodFor(DateTime time) {
    if (time.hour < 11) {
      return MealPeriod.breakfast;
    }
    if (time.hour < 16) {
      return MealPeriod.lunch;
    }
    if (time.hour < 21) {
      return MealPeriod.dinner;
    }
    return MealPeriod.snacks;
  }
}
