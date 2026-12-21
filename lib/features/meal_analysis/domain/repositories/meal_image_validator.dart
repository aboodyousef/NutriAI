import '../entities/validated_meal_image.dart';
import '../../../scanner/domain/entities/meal_image.dart';

/// User-safe image validation failure.
class MealImageValidationException implements Exception {
  const MealImageValidationException(this.message);

  final String message;

  @override
  String toString() => 'MealImageValidationException: $message';
}

/// Contract used by the analysis workflow so tests can avoid file I/O.
abstract interface class MealImageValidator {
  Future<ValidatedMealImage> validate(MealImage image);
}
