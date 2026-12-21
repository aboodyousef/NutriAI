import 'recognized_food.dart';

/// Provider-independent result of AI food recognition.
///
/// The result contains identities, visible ingredients, and portion guesses.
/// Nutrition is intentionally absent because nutrition must come from a
/// verified reference source such as USDA FoodData Central.
class FoodRecognitionResult {
  const FoodRecognitionResult({
    required this.foods,
    required this.visibleIngredients,
    required this.providerId,
    required this.modelId,
    required this.promptVersion,
    required this.recognizedAt,
  });

  /// Foods identified in the photo, in provider order.
  final List<RecognizedFood> foods;

  /// Ingredients visible in the photo.
  final List<String> visibleIngredients;

  /// Stable provider identifier, for example `gemini`.
  final String providerId;

  /// Exact model identifier used for the request.
  final String modelId;

  /// Prompt contract version stored with the meal for traceability.
  final String promptVersion;

  /// When the recognition result was received.
  final DateTime recognizedAt;

  /// Average item confidence, or `null` when no foods were returned.
  double? get averageConfidence {
    if (foods.isEmpty) {
      return null;
    }

    final total = foods.fold<double>(0, (sum, food) => sum + food.confidence);
    return total / foods.length;
  }

  /// Whether at least one item needs the user's attention.
  bool get hasAmbiguousItems => foods.any((food) => food.isAmbiguous);
}
