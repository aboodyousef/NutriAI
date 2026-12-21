/// User-safe categories for reference-data failures.
enum FoodReferenceFailureType {
  missingApiKey,
  invalidApiKey,
  invalidRequest,
  notFound,
  timeout,
  rateLimited,
  network,
  malformedResponse,
  unavailable,
}

/// Failure raised while reading a food reference source.
///
/// Messages are safe for users and never include API keys or request URLs.
class FoodReferenceException implements Exception {
  const FoodReferenceException({
    required this.type,
    required this.message,
    this.retryAfter,
  });

  final FoodReferenceFailureType type;
  final String message;

  /// Suggested wait before retrying, when the service supplied one.
  final Duration? retryAfter;

  @override
  String toString() => 'FoodReferenceException(${type.name}): $message';
}
