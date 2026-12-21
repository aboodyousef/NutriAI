import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal_food_item.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

/// Maps a Firestore meal document into the domain entity.
///
/// Returns `null` when required fields are missing, malformed, or owned by a
/// different user. Skipping malformed documents keeps the history honest instead
/// of fabricating replacement meals.
Meal? mealFromFirestore(
  Map<String, dynamic> data,
  String documentId, {
  required String expectedUserId,
}) {
  final userId = _string(data['userId']);
  if (userId == null || userId != expectedUserId) {
    return null;
  }

  final consumedAt = _date(data['consumedAt']);
  if (consumedAt == null) {
    return null;
  }

  final mealType = _enumByName(MealPeriod.values, data['mealType']);
  if (mealType == null) {
    return null;
  }

  // A missing or unknown status is not silently treated as a real pending
  // meal. Such documents are skipped instead of having a state invented.
  final status = _enumByName(
    MealStatus.values,
    data['analysisStatus'] ?? data['status'],
  );
  if (status == null) {
    return null;
  }

  final canonicalServing = _nonNegativeDouble(data['servingSize']);
  final legacyServingGrams = _nonNegativeDouble(data['servingGrams']);
  final servingUnit =
      _string(data['servingUnit']) ??
      (canonicalServing == null && legacyServingGrams != null ? 'g' : null);
  final servingGrams =
      legacyServingGrams ?? (servingUnit == 'g' ? canonicalServing : null);

  return Meal(
    id: documentId,
    userId: userId,
    foodName: _string(data['foodName']) ?? '',
    imageUrl: _string(data['imageUrl']),
    imageStoragePath: _string(data['imageStoragePath']),
    imageSource: _enumByName(MealImageSource.values, data['imageSource']),
    servingDescription: _string(data['servingDescription']),
    servingSize: canonicalServing ?? legacyServingGrams,
    servingUnit: servingUnit,
    servingGrams: servingGrams,
    calories: _nonNegativeInt(data['calories']),
    proteinGrams: _nonNegativeDouble(data['protein'] ?? data['proteinGrams']),
    carbohydrateGrams: _nonNegativeDouble(
      data['carbohydrates'] ?? data['carbohydrateGrams'],
    ),
    fatGrams: _nonNegativeDouble(data['fat'] ?? data['fatGrams']),
    mealType: mealType,
    consumedAt: consumedAt,
    createdAt: _date(data['createdAt']),
    analysisStatus: status,
    detectedFoods: _stringList(data['detectedFoods']),
    ingredients: _stringList(data['ingredients']),
    foodItems: _foodItems(data['foodItems']),
    aiProvider: _string(data['aiProvider']),
    aiModel: _string(data['aiModel']),
    aiPromptVersion: _string(data['aiPromptVersion']),
    aiConfidence: _confidence(data['aiConfidence']),
    aiRecognizedAt: _date(data['aiRecognizedAt']),
    confirmedAt: _date(data['confirmedAt']),
    confirmedByUser: data['confirmedByUser'] == true,
    nutritionSource: _string(data['nutritionSource']),
  );
}

/// Builds the Firestore payload for a new meal.
///
/// Canonical field names are written alongside their legacy aliases so older
/// readers and already-deployed rules continue to work during migration.
Map<String, Object?> newMealPayload(Meal meal) {
  return <String, Object?>{
    ..._mealPayload(meal),
    'createdAt': FieldValue.serverTimestamp(),
  };
}

/// Builds the mutable Firestore payload for an existing meal.
Map<String, Object?> updateMealPayload(Meal meal) => _mealPayload(meal);

Map<String, Object?> _mealPayload(Meal meal) {
  return <String, Object?>{
    'userId': meal.userId,
    'foodName': meal.foodName,
    'imageUrl': meal.imageUrl,
    'imageStoragePath': meal.imageStoragePath,
    'imageSource': meal.imageSource?.name,
    'servingDescription': meal.servingDescription,
    'servingSize': meal.servingSize,
    'servingUnit': meal.servingUnit,
    'servingGrams': meal.servingGrams,
    'calories': meal.calories,
    'protein': meal.proteinGrams,
    'carbohydrates': meal.carbohydrateGrams,
    'fat': meal.fatGrams,
    'proteinGrams': meal.proteinGrams,
    'carbohydrateGrams': meal.carbohydrateGrams,
    'fatGrams': meal.fatGrams,
    'mealType': meal.mealType.name,
    'consumedAt': Timestamp.fromDate(meal.consumedAt),
    'analysisStatus': meal.analysisStatus.name,
    'status': meal.status.name,
    'detectedFoods': meal.detectedFoods,
    'ingredients': meal.ingredients,
    'foodItems': <Map<String, Object?>>[
      for (final item in meal.foodItems)
        <String, Object?>{
          'name': item.name,
          'matchedName': item.matchedName,
          'fdcId': item.fdcId,
          'dataType': item.dataType,
          'source': item.source,
          'quantity': item.quantity,
          'unit': item.unit,
          'grams': item.grams,
          'calories': item.calories,
          'proteinGrams': item.proteinGrams,
          'carbohydrateGrams': item.carbohydrateGrams,
          'fatGrams': item.fatGrams,
          'matchConfidence': item.matchConfidence,
          'aiConfidence': item.aiConfidence,
          'isPortionEstimated': item.isPortionEstimated,
          'isAmbiguous': item.isAmbiguous,
        },
    ],
    'aiProvider': meal.aiProvider,
    'aiModel': meal.aiModel,
    'aiPromptVersion': meal.aiPromptVersion,
    'aiConfidence': meal.aiConfidence,
    'aiRecognizedAt': meal.aiRecognizedAt == null
        ? null
        : Timestamp.fromDate(meal.aiRecognizedAt!),
    'confirmedAt': meal.confirmedAt == null
        ? null
        : Timestamp.fromDate(meal.confirmedAt!),
    'confirmedByUser': meal.confirmedByUser,
    'nutritionSource': meal.nutritionSource,
  };
}

T? _enumByName<T extends Enum>(List<T> values, Object? value) {
  if (value is! String) {
    return null;
  }

  for (final candidate in values) {
    if (candidate.name == value) {
      return candidate;
    }
  }

  return null;
}

String? _string(Object? value) {
  if (value is! String) {
    return null;
  }

  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _date(Object? value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  return null;
}

int? _nonNegativeInt(Object? value) {
  if (value is int && value >= 0) {
    return value;
  }

  // A fractional calorie value is not rounded into a different nutrition
  // result. It is treated as malformed instead of being invented.
  if (value is double && value >= 0 && value == value.roundToDouble()) {
    return value.toInt();
  }

  return null;
}

double? _nonNegativeDouble(Object? value) {
  if (value is! num) {
    return null;
  }

  final number = value.toDouble();
  return number >= 0 ? number : null;
}

List<String> _stringList(Object? value) {
  if (value is! Iterable) {
    return const <String>[];
  }

  return <String>{
    for (final entry in value)
      if (entry is String && entry.trim().isNotEmpty) entry.trim(),
  }.toList(growable: false);
}

List<MealFoodItem> _foodItems(Object? value) {
  if (value is! Iterable) {
    return const <MealFoodItem>[];
  }

  final items = <MealFoodItem>[];
  for (final entry in value) {
    if (entry is! Map) {
      continue;
    }

    final name = _string(entry['name']);
    if (name == null) {
      continue;
    }

    items.add(
      MealFoodItem(
        name: name,
        matchedName: _string(entry['matchedName']),
        fdcId: _string(entry['fdcId']),
        dataType: _string(entry['dataType']),
        source: _string(entry['source']) ?? 'usda_fdc',
        quantity: _nonNegativeDouble(entry['quantity']),
        unit: _string(entry['unit']),
        grams: _nonNegativeDouble(entry['grams']),
        calories: _nonNegativeInt(entry['calories']),
        proteinGrams: _nonNegativeDouble(entry['proteinGrams']),
        carbohydrateGrams: _nonNegativeDouble(entry['carbohydrateGrams']),
        fatGrams: _nonNegativeDouble(entry['fatGrams']),
        matchConfidence: _confidence(entry['matchConfidence']),
        aiConfidence: _confidence(entry['aiConfidence']),
        isPortionEstimated: entry['isPortionEstimated'] == true,
        isAmbiguous: entry['isAmbiguous'] == true,
      ),
    );
  }

  return List<MealFoodItem>.unmodifiable(items);
}

double? _confidence(Object? value) {
  if (value is! num || !value.isFinite) {
    return null;
  }

  final confidence = value.toDouble();
  if (confidence < 0 || confidence > 1) {
    return null;
  }

  return confidence;
}
