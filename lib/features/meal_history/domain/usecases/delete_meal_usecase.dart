import '../repositories/meal_image_cleaner.dart';
import '../repositories/meal_repository.dart';

/// Result of removing a persisted meal and its optional stored image.
class MealDeletionOutcome {
  const MealDeletionOutcome({
    this.storageCleanupAttempted = false,
    this.storageCleanupFailed = false,
  });

  /// Whether an owner-scoped Storage delete was attempted.
  final bool storageCleanupAttempted;

  /// Whether Storage cleanup failed after the Firestore meal was deleted.
  ///
  /// The meal deletion is still successful. Callers can report this for a
  /// later cleanup pass without showing the whole operation as failed.
  final bool storageCleanupFailed;
}

/// Deletes a persisted meal owned by the authenticated user.
class DeleteMealUseCase {
  const DeleteMealUseCase(this._repository, {MealImageCleaner? imageCleaner})
    : _imageCleaner = imageCleaner;

  final MealRepository _repository;
  final MealImageCleaner? _imageCleaner;

  /// Deletes the Firestore record, then best-effort deletes its owned image.
  ///
  /// [userId] must come from the current authenticated session. It is passed
  /// to the cleaner, which rejects foreign owners and non-meal paths.
  Future<MealDeletionOutcome> call(
    String mealId, {
    String? userId,
    String? imageStoragePath,
  }) async {
    await _repository.deleteMeal(mealId);

    final cleaner = _imageCleaner;
    final owner = userId?.trim();
    final path = imageStoragePath?.trim();
    final ownedPrefix = owner == null ? '' : 'meal_images/$owner/';
    if (cleaner == null ||
        owner == null ||
        owner.isEmpty ||
        path == null ||
        path.isEmpty ||
        path.contains('..') ||
        path.contains('\\') ||
        !path.startsWith(ownedPrefix)) {
      // Missing, legacy, or foreign paths never reach Storage.
      return const MealDeletionOutcome();
    }

    try {
      await cleaner.deleteOwnedImage(userId: owner, storagePath: path);
      return const MealDeletionOutcome(storageCleanupAttempted: true);
    } catch (_) {
      // The meal is already gone. Surface the failure separately so it can be
      // retried by a later cleanup pass without failing the meal deletion.
      return const MealDeletionOutcome(
        storageCleanupAttempted: true,
        storageCleanupFailed: true,
      );
    }
  }
}
