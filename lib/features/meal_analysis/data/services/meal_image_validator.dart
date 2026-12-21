import 'dart:io';

import 'package:nutriai/core/media/image_format.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/validated_meal_image.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_validator.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

/// Validates that a selected file is a supported, non-empty image.
///
/// Validation happens against file contents, not the user-supplied extension,
/// before any bytes are sent to an AI provider or uploaded to Storage.
class LocalMealImageValidator implements MealImageValidator {
  const LocalMealImageValidator({this.maxBytes = 10 * 1024 * 1024});

  final int maxBytes;

  @override
  Future<ValidatedMealImage> validate(MealImage image) async {
    final path = image.path.trim();
    if (path.isEmpty) {
      throw const MealImageValidationException(
        'Select a meal photo before continuing.',
      );
    }

    final file = File(path);
    if (!await file.exists()) {
      throw const MealImageValidationException(
        'The selected photo is no longer available. Choose it again.',
      );
    }

    final size = await file.length();
    if (size <= 0) {
      throw const MealImageValidationException(
        'The selected photo is empty. Choose another image.',
      );
    }

    if (size > maxBytes) {
      throw MealImageValidationException(
        'The photo is too large. Choose an image under '
        '${(maxBytes / (1024 * 1024)).round()} MB.',
      );
    }

    final header = await _readHeader(file);
    final format = detectImageFormat(header);
    if (format == null) {
      throw const MealImageValidationException(
        'Choose a JPEG, PNG, WebP, or HEIC meal photo.',
      );
    }

    return ValidatedMealImage(
      path: path,
      mimeType: format.mimeType,
      extension: format.extension,
      sizeBytes: size,
      source: image.source,
    );
  }

  Future<List<int>> _readHeader(File file) async {
    final handle = await file.open();
    try {
      return await handle.read(32);
    } finally {
      await handle.close();
    }
  }
}
