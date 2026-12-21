import '../../../scanner/domain/entities/meal_image.dart';
import 'meal_food_item.dart';

/// The meal periods used to group a day's history.
enum MealPeriod {
  breakfast(label: 'Breakfast'),
  lunch(label: 'Lunch'),
  dinner(label: 'Dinner'),
  snacks(label: 'Snacks');

  const MealPeriod({required this.label});

  final String label;
}

/// Persistence state of a meal.
///
/// A pending meal is a real saved record whose nutrition analysis has not been
/// produced yet. It is never filled with estimated values.
enum MealStatus {
  pending,
  needsReview,
  analyzed;

  bool get isAnalyzed => this == MealStatus.analyzed;

  bool get isNeedsReview => this == MealStatus.needsReview;
}

/// A persisted meal belonging to one authenticated user.
///
/// Nutrition values are nullable and are only present when a real analysis
/// exists. The entity never substitutes zeroes or estimates for missing data.
class Meal {
  const Meal({
    this.id = '',
    required this.userId,
    this.foodName = '',
    this.imageUrl,
    this.imageStoragePath,
    this.imageSource,
    this.servingDescription,
    double? servingSize,
    String? servingUnit,
    this.servingGrams,
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
    required this.mealType,
    required this.consumedAt,
    this.createdAt,
    MealStatus? status,
    MealStatus? analysisStatus,
    this.detectedFoods = const <String>[],
    this.ingredients = const <String>[],
    this.foodItems = const <MealFoodItem>[],
    this.aiProvider,
    this.aiModel,
    this.aiPromptVersion,
    this.aiConfidence,
    this.aiRecognizedAt,
    this.confirmedAt,
    this.confirmedByUser = false,
    this.nutritionSource,
    this.clientGeneratedId = false,
  }) : _servingSize = servingSize ?? servingGrams,
       _servingUnit = servingUnit ?? (servingGrams == null ? null : 'g'),
       _status = analysisStatus ?? status ?? MealStatus.pending;

  /// Firestore document id. Empty for an unsaved draft.
  final String id;

  /// The authenticated UID that owns this meal.
  final String userId;

  /// The user-facing food name. Empty while a draft awaits analysis.
  final String foodName;

  /// Remote image URL when available.
  final String? imageUrl;

  /// Cloud Storage object path, or a local file path until upload exists.
  final String? imageStoragePath;

  /// Whether the image came from the camera or the photo library.
  final MealImageSource? imageSource;

  /// Human-readable serving information, when provided.
  final String? servingDescription;

  /// Canonical serving amount persisted with the meal, when provided.
  final double? _servingSize;

  /// Unit paired with [servingSize], when provided.
  final String? _servingUnit;

  /// Serving weight in grams, retained for legacy records and UI callers.
  final double? servingGrams;

  /// The canonical serving amount for persistence.
  double? get servingSize => _servingSize;

  /// The canonical serving unit for persistence.
  String? get servingUnit => _servingUnit;

  /// Energy in kilocalories, only when real analysis data exists.
  final int? calories;

  /// Protein in grams, only when real analysis data exists.
  final double? proteinGrams;

  /// Carbohydrates in grams, only when real analysis data exists.
  final double? carbohydrateGrams;

  /// Fat in grams, only when real analysis data exists.
  final double? fatGrams;

  /// The meal period this meal belongs to.
  final MealPeriod mealType;

  /// When the meal was consumed.
  final DateTime consumedAt;

  /// When the Firestore record was created.
  final DateTime? createdAt;

  /// Persistence/analysis state, kept as the canonical `analysisStatus` value.
  final MealStatus _status;

  /// The canonical analysis status persisted with the meal.
  MealStatus get analysisStatus => _status;

  /// Backwards-compatible name used by existing presentation code.
  MealStatus get status => _status;

  /// Names returned by a real analysis provider.
  final List<String> detectedFoods;

  /// Ingredients returned by a real analysis provider.
  final List<String> ingredients;

  /// Confirmed food items with reference identities and calculated nutrients.
  final List<MealFoodItem> foodItems;

  /// AI provider identifier persisted for traceability.
  final String? aiProvider;

  /// Exact AI model identifier persisted for traceability.
  final String? aiModel;

  /// Prompt contract version used for recognition.
  final String? aiPromptVersion;

  /// Average AI confidence across recognized foods, from 0 to 1.
  final double? aiConfidence;

  /// When the AI recognition result was received.
  final DateTime? aiRecognizedAt;

  /// When the user explicitly confirmed the analyzed items.
  final DateTime? confirmedAt;

  /// Whether the user reviewed and confirmed the items and portions.
  final bool confirmedByUser;

  /// Reference source for the nutrition values, for example `usda_fdc`.
  final String? nutritionSource;

  /// Marks an unsaved meal whose non-empty id was generated by the client.
  ///
  /// This is a create-time guard only: it is not persisted by the mapper. It
  /// lets a retried save target the same document instead of creating a
  /// duplicate when the first response was uncertain.
  final bool clientGeneratedId;

  /// Whether this meal has not been written to Firestore yet.
  bool get isDraft => id.trim().isEmpty;

  /// Whether the user explicitly confirmed the analyzed food data.
  bool get isConfirmed => confirmedAt != null && confirmedByUser;

  /// Whether every nutrition value needed for aggregation is present.
  bool get hasCompleteNutrition =>
      calories != null &&
      proteinGrams != null &&
      carbohydrateGrams != null &&
      fatGrams != null;

  /// Whether nutrition values are available.
  bool get hasNutrition => hasCompleteNutrition;

  /// A safe label that never invents a food name.
  String get displayName {
    final storedName = foodName.trim();
    if (storedName.isNotEmpty) {
      return storedName;
    }

    if (detectedFoods.isNotEmpty) {
      return detectedFoods.take(2).join(' & ');
    }

    if (foodItems.isNotEmpty) {
      return foodItems.take(2).map((item) => item.displayName).join(' & ');
    }

    return 'Meal';
  }

  Meal copyWith({
    String? id,
    String? userId,
    String? foodName,
    String? imageUrl,
    String? imageStoragePath,
    MealImageSource? imageSource,
    String? servingDescription,
    double? servingSize,
    String? servingUnit,
    double? servingGrams,
    int? calories,
    double? proteinGrams,
    double? carbohydrateGrams,
    double? fatGrams,
    MealPeriod? mealType,
    DateTime? consumedAt,
    DateTime? createdAt,
    MealStatus? status,
    MealStatus? analysisStatus,
    List<String>? detectedFoods,
    List<String>? ingredients,
    List<MealFoodItem>? foodItems,
    String? aiProvider,
    String? aiModel,
    String? aiPromptVersion,
    double? aiConfidence,
    DateTime? aiRecognizedAt,
    DateTime? confirmedAt,
    bool? confirmedByUser,
    String? nutritionSource,
    bool? clientGeneratedId,
  }) {
    return Meal(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      foodName: foodName ?? this.foodName,
      imageUrl: imageUrl ?? this.imageUrl,
      imageStoragePath: imageStoragePath ?? this.imageStoragePath,
      imageSource: imageSource ?? this.imageSource,
      servingDescription: servingDescription ?? this.servingDescription,
      servingSize: servingSize ?? _servingSize,
      servingUnit: servingUnit ?? _servingUnit,
      servingGrams: servingGrams ?? this.servingGrams,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbohydrateGrams: carbohydrateGrams ?? this.carbohydrateGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      mealType: mealType ?? this.mealType,
      consumedAt: consumedAt ?? this.consumedAt,
      createdAt: createdAt ?? this.createdAt,
      analysisStatus: analysisStatus ?? status ?? _status,
      detectedFoods: detectedFoods ?? this.detectedFoods,
      ingredients: ingredients ?? this.ingredients,
      foodItems: foodItems ?? this.foodItems,
      aiProvider: aiProvider ?? this.aiProvider,
      aiModel: aiModel ?? this.aiModel,
      aiPromptVersion: aiPromptVersion ?? this.aiPromptVersion,
      aiConfidence: aiConfidence ?? this.aiConfidence,
      aiRecognizedAt: aiRecognizedAt ?? this.aiRecognizedAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      confirmedByUser: confirmedByUser ?? this.confirmedByUser,
      nutritionSource: nutritionSource ?? this.nutritionSource,
      clientGeneratedId: clientGeneratedId ?? this.clientGeneratedId,
    );
  }
}
