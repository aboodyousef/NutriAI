import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nutriai/features/profile/domain/entities/user_profile.dart';

/// Maps the preference fields of a Firestore `users/{uid}` document.
///
/// Account identity fields are intentionally ignored here. They remain owned by
/// the auth profile reconciliation flow.
UserProfile userProfileFromFirestore(Map<String, dynamic> data) {
  return UserProfile(
    age: _positiveInt(data['age']),
    dietaryPattern: _enumByName(
      DietaryPattern.values,
      data['dietaryPattern'],
      DietaryPattern.notSpecified,
    ),
    nutritionFocus: _enumByName(
      NutritionFocus.values,
      data['dietaryGoal'],
      NutritionFocus.notSpecified,
    ),
    allergens: _stringList(data['allergens']),
    activityLevel: _enumByName(
      ActivityLevel.values,
      data['activityLevel'],
      ActivityLevel.notSpecified,
    ),
    dailyTargets: _targets(data['dailyNutritionTargets']),
    languageCode: _string(data['languageCode']) ?? 'en',
    notificationsEnabled: data['notificationsEnabled'] is bool
        ? data['notificationsEnabled'] as bool
        : false,
  );
}

/// Builds only the preference fields for a Firestore update.
Map<String, Object?> userProfileToFirestore(UserProfile profile) {
  return <String, Object?>{
    'age': profile.age,
    'dietaryPattern': profile.dietaryPattern.name,
    'dietaryGoal': profile.nutritionFocus.name,
    'allergens': profile.allergens,
    'activityLevel': profile.activityLevel.name,
    'dailyNutritionTargets': _targetsPayload(profile.dailyTargets),
    'languageCode': profile.languageCode,
    'notificationsEnabled': profile.notificationsEnabled,
  };
}

Map<String, Object?> _targetsPayload(DailyNutritionTargets targets) {
  return <String, Object?>{
    'calories': targets.calories,
    'proteinGrams': targets.proteinGrams,
    'carbohydrateGrams': targets.carbohydrateGrams,
    'fatGrams': targets.fatGrams,
  };
}

DailyNutritionTargets _targets(Object? value) {
  if (value is! Map) {
    return const DailyNutritionTargets();
  }

  return DailyNutritionTargets(
    calories: _positiveInt(value['calories']),
    proteinGrams: _positiveDouble(value['proteinGrams']),
    carbohydrateGrams: _positiveDouble(value['carbohydrateGrams']),
    fatGrams: _positiveDouble(value['fatGrams']),
  );
}

T _enumByName<T extends Enum>(List<T> values, Object? value, T fallback) {
  if (value is String) {
    for (final candidate in values) {
      if (candidate.name == value) {
        return candidate;
      }
    }
  }

  return fallback;
}

int? _positiveInt(Object? value) {
  final number = value is num ? value.toInt() : null;
  return number != null && number > 0 ? number : null;
}

double? _positiveDouble(Object? value) {
  final number = value is num ? value.toDouble() : null;
  return number != null && number > 0 ? number : null;
}

String? _string(Object? value) {
  if (value is! String) {
    return null;
  }

  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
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

/// Ensures a Firestore timestamp sequence remains available to callers that
/// need a typed date without importing Firestore themselves.
DateTime? timestampToDateTime(Object? value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  return null;
}
