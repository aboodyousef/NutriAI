/// The dietary patterns a user may personally follow or explore.
enum DietaryPattern {
  vegetarian,
  vegan,
  pescatarian,
  omnivore,
  other,
  notSpecified;

  String get label {
    switch (this) {
      case DietaryPattern.vegetarian:
        return 'Vegetarian';
      case DietaryPattern.vegan:
        return 'Vegan';
      case DietaryPattern.pescatarian:
        return 'Pescatarian';
      case DietaryPattern.omnivore:
        return 'Omnivore';
      case DietaryPattern.other:
        return 'Other';
      case DietaryPattern.notSpecified:
        return 'Not specified';
    }
  }
}

/// Nutrition focus areas the user asked about or wants to support.
///
/// This is the persisted dietary goal. The model keeps the existing
/// `NutritionFocus` name because the Profile UI already exposes these choices as
/// "nutrition focus" areas.
enum NutritionFocus {
  balanced,
  proteinAware,
  generalWellness,
  other,
  notSpecified;

  String get label {
    switch (this) {
      case NutritionFocus.balanced:
        return 'Balanced nutrition';
      case NutritionFocus.proteinAware:
        return 'Protein awareness';
      case NutritionFocus.generalWellness:
        return 'General wellness';
      case NutritionFocus.other:
        return 'Other';
      case NutritionFocus.notSpecified:
        return 'Not specified';
    }
  }
}

/// How active the user reports being during a typical week.
enum ActivityLevel {
  sedentary,
  lightlyActive,
  moderatelyActive,
  veryActive,
  extremelyActive,
  notSpecified;

  String get label {
    switch (this) {
      case ActivityLevel.sedentary:
        return 'Sedentary';
      case ActivityLevel.lightlyActive:
        return 'Lightly active';
      case ActivityLevel.moderatelyActive:
        return 'Moderately active';
      case ActivityLevel.veryActive:
        return 'Very active';
      case ActivityLevel.extremelyActive:
        return 'Extremely active';
      case ActivityLevel.notSpecified:
        return 'Not specified';
    }
  }
}

/// Optional daily nutrition targets configured by the user.
///
/// Every value is optional. Missing values are not replaced with estimates and
/// are not persisted as zero.
class DailyNutritionTargets {
  const DailyNutritionTargets({
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
  });

  /// Optional daily energy target in kilocalories.
  final int? calories;

  /// Optional daily protein target in grams.
  final double? proteinGrams;

  /// Optional daily carbohydrate target in grams.
  final double? carbohydrateGrams;

  /// Optional daily fat target in grams.
  final double? fatGrams;

  /// Whether the user configured at least one target.
  bool get hasAnyTarget =>
      calories != null ||
      proteinGrams != null ||
      carbohydrateGrams != null ||
      fatGrams != null;

  /// Whether every target has a configured value.
  bool get isComplete =>
      calories != null &&
      proteinGrams != null &&
      carbohydrateGrams != null &&
      fatGrams != null;

  DailyNutritionTargets copyWith({
    int? calories,
    double? proteinGrams,
    double? carbohydrateGrams,
    double? fatGrams,
    bool clearCalories = false,
    bool clearProtein = false,
    bool clearCarbohydrates = false,
    bool clearFat = false,
  }) {
    return DailyNutritionTargets(
      calories: clearCalories ? null : calories ?? this.calories,
      proteinGrams: clearProtein ? null : proteinGrams ?? this.proteinGrams,
      carbohydrateGrams: clearCarbohydrates
          ? null
          : carbohydrateGrams ?? this.carbohydrateGrams,
      fatGrams: clearFat ? null : fatGrams ?? this.fatGrams,
    );
  }
}

/// Personal preference state for the user.
///
/// Account identity (UID, email, display name) is owned by the app-wide auth
/// session and the Firestore `users/{uid}` document. This entity contains only
/// the preference fields stored alongside that identity.
class UserProfile {
  const UserProfile({
    this.age,
    this.dietaryPattern = DietaryPattern.notSpecified,
    this.nutritionFocus = NutritionFocus.notSpecified,
    this.allergens = const <String>[],
    this.activityLevel = ActivityLevel.notSpecified,
    this.dailyTargets = const DailyNutritionTargets(),
    this.languageCode = 'en',
    this.notificationsEnabled = false,
  });

  /// The user's age in years, when supplied by the user.
  final int? age;

  /// The personally followed or explored dietary pattern.
  final DietaryPattern dietaryPattern;

  /// The nutrition focus area the user cares about. Persisted as the dietary
  /// goal.
  final NutritionFocus nutritionFocus;

  /// The allergens the user self-reported.
  final List<String> allergens;

  /// The activity level reported by the user.
  final ActivityLevel activityLevel;

  /// Optional daily nutrition targets configured by the user.
  final DailyNutritionTargets dailyTargets;

  /// The display language chosen by the user.
  final String languageCode;

  /// Whether the user wants notifications. Delivery is not implemented yet.
  final bool notificationsEnabled;

  /// Whether the user reported at least one known allergy.
  bool get hasKnownAllergies => allergens.isNotEmpty;

  /// Whether the user configured at least one daily nutrition target.
  bool get hasDailyTargets => dailyTargets.hasAnyTarget;

  /// Common food allergens users can self-report.
  static const List<String> commonAllergens = <String>[
    'Peanuts',
    'Tree nuts',
    'Dairy',
    'Eggs',
    'Gluten',
    'Soy',
    'Shellfish',
    'Fish',
  ];

  UserProfile copyWith({
    int? age,
    DietaryPattern? dietaryPattern,
    NutritionFocus? nutritionFocus,
    List<String>? allergens,
    ActivityLevel? activityLevel,
    DailyNutritionTargets? dailyTargets,
    String? languageCode,
    bool? notificationsEnabled,
  }) {
    return UserProfile(
      age: age ?? this.age,
      dietaryPattern: dietaryPattern ?? this.dietaryPattern,
      nutritionFocus: nutritionFocus ?? this.nutritionFocus,
      allergens: allergens ?? this.allergens,
      activityLevel: activityLevel ?? this.activityLevel,
      dailyTargets: dailyTargets ?? this.dailyTargets,
      languageCode: languageCode ?? this.languageCode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }
}
