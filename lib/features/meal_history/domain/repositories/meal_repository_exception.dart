/// A user-safe meal persistence or ownership failure.
class MealRepositoryException implements Exception {
  const MealRepositoryException(this.message);

  final String message;

  @override
  String toString() => 'MealRepositoryException: $message';
}
