import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_metric_tile.dart';
import '../../../../shared/widgets/nutri_inline_empty_state.dart';
import '../../domain/entities/meal_nutrition.dart';
import 'analysis_section_card.dart';

/// Calories and macronutrient totals for the analyzed meal.
///
/// Each tile is available only when its nutrient was present for every matched
/// item. Missing reference values stay visible as unavailable, never as zero.
class NutritionOverviewSection extends StatelessWidget {
  const NutritionOverviewSection({super.key, required this.nutrition});

  final MealNutrition? nutrition;

  @override
  Widget build(BuildContext context) {
    final current = nutrition;
    final calories = current?.calories;
    final protein = current?.proteinGrams;
    final carbohydrates = current?.carbohydrateGrams;
    final fat = current?.fatGrams;
    final hasAny = current?.hasAnyNutrition ?? false;

    return AnalysisSectionCard(
      icon: Icons.monitor_heart_outlined,
      title: 'Nutrition overview',
      subtitle: hasAny
          ? 'Estimated from AI portions and USDA reference data'
          : 'Reference-backed totals for this meal',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!hasAny) ...<Widget>[
            const NutriInlineEmptyState(
              icon: Icons.insights_rounded,
              message:
                  'Nutrition totals appear when matched USDA records '
                  'provide values for every reviewed item.',
            ),
            const SizedBox(height: AppTheme.spaceMd),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 500 ? 4 : 2;
              final spacing = AppTheme.spaceSm;
              final tileWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: <Widget>[
                  SizedBox(
                    width: tileWidth,
                    child: NutriMetricTile(
                      label: 'Calories',
                      value: calories == null ? '—' : '$calories',
                      unit: calories == null ? null : 'kcal',
                      icon: Icons.local_fire_department_rounded,
                      accent: AppColors.warning,
                      available: calories != null,
                      compact: true,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: NutriMetricTile(
                      label: 'Protein',
                      value: protein == null ? '—' : _formatGrams(protein),
                      unit: protein == null ? null : 'g',
                      icon: Icons.fitness_center_rounded,
                      accent: AppColors.primary,
                      available: protein != null,
                      compact: true,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: NutriMetricTile(
                      label: 'Carbs',
                      value: carbohydrates == null
                          ? '—'
                          : _formatGrams(carbohydrates),
                      unit: carbohydrates == null ? null : 'g',
                      icon: Icons.grain_rounded,
                      accent: AppColors.success,
                      available: carbohydrates != null,
                      compact: true,
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: NutriMetricTile(
                      label: 'Fat',
                      value: fat == null ? '—' : _formatGrams(fat),
                      unit: fat == null ? null : 'g',
                      icon: Icons.water_drop_outlined,
                      accent: AppColors.textSecondary,
                      available: fat != null,
                      compact: true,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static String _formatGrams(double value) {
    final rounded = value.roundToDouble();
    return rounded == value
        ? rounded.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}
