import '../entities/meal_image.dart';

/// Domain contract for acquiring meal photos.
abstract interface class ScannerRepository {
  /// Prepares the camera and requests permission if necessary.
  Future<void> initializeCamera();

  /// Captures a photo with the prepared camera.
  Future<MealImage> capturePhoto();

  /// Opens the photo library.
  ///
  /// Returns `null` when the user cancels the picker.
  Future<MealImage?> pickFromGallery();

  /// Releases camera resources.
  Future<void> disposeCamera();
}
