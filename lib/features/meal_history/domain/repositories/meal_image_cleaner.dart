/// Deletes stored meal images that belong to an authenticated user.
///
/// Implementations must only delete storage objects owned by [userId] and
/// ignore paths that are empty, foreign, or not valid meal image storage paths.
abstract interface class MealImageCleaner {
  Future<void> deleteOwnedImage({
    required String userId,
    required String storagePath,
  });
}
