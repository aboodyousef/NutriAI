import '../entities/food_recognition_result.dart';

/// Provider-independent contract for identifying foods in a meal photo.
///
/// Implementations may call Gemini, OpenAI, or another multimodal provider.
/// They must return identities and visible portions only; they must never
/// fabricate nutrition values.
abstract interface class FoodRecognitionProvider {
  /// Stable provider identifier persisted with confirmed meals.
  String get providerId;

  /// Exact model identifier persisted with confirmed meals.
  String get modelId;

  /// Prompt contract version persisted with confirmed meals.
  String get promptVersion;

  /// Identifies foods in the local image at [imagePath].
  ///
  /// Throws a typed `FoodRecognitionException` for missing configuration,
  /// timeouts, rate limits, network failures, malformed responses, or photos
  /// with no recognizable food.
  Future<FoodRecognitionResult> recognizeFoods(String imagePath);
}
