import '../entities/meal.dart';

/// Contract for the persisted meal store.
///
/// The implementation scopes every operation to the authenticated Firebase UID
/// and must never expose another user's meals. Reads that encounter malformed
/// documents skip those documents rather than fabricating replacement values.
abstract interface class MealRepository {
  /// Creates a meal for the authenticated user and returns it with its id.
  Future<Meal> createMeal(Meal meal);

  /// Reads one meal owned by the authenticated user.
  ///
  /// Returns `null` when the document is missing or malformed.
  Future<Meal?> getMealById(String mealId);

  /// Reads the authenticated user's meals in reverse chronological order.
  ///
  /// [start] is inclusive and [end] is exclusive. [before] is an optional
  /// cursor on [Meal.consumedAt]; [beforeId] disambiguates meals sharing that
  /// timestamp so pagination never silently skips records. [limit] caps the
  /// page size.
  Future<List<Meal>> getUserMeals({
    DateTime? start,
    DateTime? end,
    int limit = 50,
    DateTime? before,
    String? beforeId,
  });

  /// Replaces the mutable fields of an existing meal owned by the user.
  Future<void> updateMeal(Meal meal);

  /// Deletes a meal owned by the authenticated user.
  Future<void> deleteMeal(String mealId);

  /// Watches the authenticated user's meals for one calendar day.
  ///
  /// [limit] is the maximum number of most-recent meals emitted. Callers can
  /// increase it to page further back without switching away from real time.
  Stream<List<Meal>> watchMealsForDay(DateTime day, {int limit = 200});
}
