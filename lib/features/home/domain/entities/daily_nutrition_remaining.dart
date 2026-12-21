import 'package:nutriai/features/meal_history/domain/entities/daily_nutrition_summary.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';

/// Remaining allowance for each configured daily nutrition target.
///
/// Every value is nullable. A remaining value exists only when the user set
/// that target and the day's meals contain complete nutrition data. Missing
/// targets and incomplete days are reported as `null` rather than zero.
class DailyNutritionRemaining {
  const DailyNutritionRemaining({
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
  });

  factory DailyNutritionRemaining.from({
    required DailyNutritionSummary summary,
    required DailyNutritionTargets targets,
  }) {
    if (!summary.hasCompleteNutrition) {
      return const DailyNutritionRemaining();
    }

    return DailyNutritionRemaining(
      calories: _remainingInt(targets.calories, summary.totalCalories),
      proteinGrams: _remainingDouble(
        targets.proteinGrams,
        summary.totalProteinGrams,
      ),
      carbohydrateGrams: _remainingDouble(
        targets.carbohydrateGrams,
        summary.totalCarbohydrateGrams,
      ),
      fatGrams: _remainingDouble(targets.fatGrams, summary.totalFatGrams),
    );
  }

  final int? calories;
  final double? proteinGrams;
  final double? carbohydrateGrams;
  final double? fatGrams;

  /// Whether at least one remaining value can be shown.
  bool get hasAnyValue =>
      calories != null ||
      proteinGrams != null ||
      carbohydrateGrams != null ||
      fatGrams != null;

  static int? _remainingInt(int? target, int? consumed) {
    if (target == null || consumed == null) {
      return null;
    }

    return target - consumed;
  }

  static double? _remainingDouble(double? target, double? consumed) {
    if (target == null || consumed == null) {
      return null;
    }

    return target - consumed;
  }
}
