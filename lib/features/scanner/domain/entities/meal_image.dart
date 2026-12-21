/// Identifies where a meal photo was acquired.
enum MealImageSource { camera, gallery }

/// A meal photo selected by the user for future nutrition analysis.
///
/// The entity intentionally contains no nutrition data. Analysis will be added
/// in a later feature once the AI service is available.
class MealImage {
  const MealImage({required this.path, required this.source});

  /// Local file path of the selected image.
  final String path;

  /// Whether the image came from the camera or the photo library.
  final MealImageSource source;
}
