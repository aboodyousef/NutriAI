/// User-safe categories for AI food-recognition failures.
enum FoodRecognitionFailureType {
  missingApiKey,
  invalidApiKey,
  invalidRequest,
  unsupportedImage,
  timeout,
  rateLimited,
  network,
  malformedResponse,
  noFoodDetected,
  unavailable,
}

/// Failure raised by an AI food-recognition provider.
///
/// [message] is safe to show to users. It never contains API keys, request
/// URLs, image bytes, or raw provider payloads.
class FoodRecognitionException implements Exception {
  const FoodRecognitionException({
    required this.type,
    required this.message,
    this.retryAfter,
  });

  final FoodRecognitionFailureType type;
  final String message;

  /// Suggested wait before retrying, when the provider supplied one.
  final Duration? retryAfter;

  @override
  String toString() => 'FoodRecognitionException(${type.name}): $message';
}
