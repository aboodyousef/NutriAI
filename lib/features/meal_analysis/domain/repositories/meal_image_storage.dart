import '../entities/validated_meal_image.dart';

/// A meal photo stored in the app's secure image bucket.
class UploadedMealImage {
  const UploadedMealImage({
    required this.storagePath,
    required this.downloadUrl,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String storagePath;
  final String downloadUrl;
  final String mimeType;
  final int sizeBytes;
}

/// User-safe Storage upload failure.
class MealImageStorageException implements Exception {
  const MealImageStorageException(this.message, {this.cause});

  final String message;

  /// The original SDK error, retained for diagnostics without showing it to
  /// the user. Cleanup failures must never replace this cause.
  final Object? cause;

  @override
  String toString() => cause == null
      ? 'MealImageStorageException: $message'
      : 'MealImageStorageException: $message (caused by $cause)';
}

/// Contract for storing meal photos under the authenticated user's path.
abstract interface class MealImageStorage {
  Future<UploadedMealImage> upload({
    required String userId,
    required ValidatedMealImage image,
  });

  Future<void> delete(String storagePath);
}
