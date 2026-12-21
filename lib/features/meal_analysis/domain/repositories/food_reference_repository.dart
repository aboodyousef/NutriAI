import '../entities/usda_food.dart';

/// Contract for searching and reading verified food reference data.
abstract interface class FoodReferenceRepository {
  /// Searches for foods matching [query].
  ///
  /// Empty queries return an empty list without a network request.
  Future<List<UsdaFoodSummary>> searchFoods(String query, {int pageSize = 8});

  /// Reads full nutrition and portion data for [fdcId].
  ///
  /// Returns `null` for an invalid identifier or a response that cannot produce
  /// a usable record. Provider failures, including a record reported as not
  /// found, surface as `FoodReferenceException`. Incomplete nutrient data is
  /// returned as-is with missing values marked `null`.
  Future<UsdaFoodDetails?> getFood(String fdcId);
}
