import '../../../scanner/domain/entities/meal_image.dart';

/// A local meal photo that passed validation.
class ValidatedMealImage {
  const ValidatedMealImage({
    required this.path,
    required this.mimeType,
    required this.extension,
    required this.sizeBytes,
    required this.source,
  });

  final String path;
  final String mimeType;
  final String extension;
  final int sizeBytes;
  final MealImageSource source;
}
