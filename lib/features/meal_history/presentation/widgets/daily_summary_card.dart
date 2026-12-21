import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/shared/widgets/nutri_section_header.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';
import 'package:nutriai/features/meal_history/domain/entities/daily_nutrition_summary.dart';

/// Daily summary for the selected day.
///
/// Meal count is always shown. Nutrition totals are shown only when every
/// logged meal has complete real nutrition data.
class DailySummaryCard extends StatelessWidget {
  const DailySummaryCard({
    super.key,
    required this.isLoading,
    required this.summary,
    required this.note,
  });

  final bool isLoading;
  final DailyNutritionSummary summary;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final supportingNote = note;
    final calories = summary.totalCalories;
    final hasMacros = summary.hasCompleteNutrition;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NutriSectionHeader(
          eyebrow: 'Overview',
          title: 'Daily summary',
          subtitle: 'What is recorded for this day.',
          trailing: NutriPill(
            label: isLoading ? 'Loading' : '${summary.mealCount} meals',
            tone: isLoading
                ? NutriPillTone.neutral
                : summary.mealCount > 0
                ? NutriPillTone.lime
                : NutriPillTone.neutral,
            dense: true,
          ),
        ),
        const SizedBox(height: AppTheme.spaceMd),
        NutriSurface(
          tone: NutriSurfaceTone.accent,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppColors.forest, AppColors.primary],
          ),
          borderColor: AppColors.primary.withValues(alpha: 0.22),
          padding: const EdgeInsets.all(AppTheme.spaceLg),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 350;

              final mealsBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'Meals logged',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.onPrimary.withValues(alpha: 0.72),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      isLoading ? '—' : '${summary.mealCount}',
                      key: ValueKey<String>(
                        isLoading ? 'loading' : '${summary.mealCount}',
                      ),
                      style: AppTextStyles.numericLarge.copyWith(
                        color: AppColors.onPrimary,
                        fontSize: 46,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'for this day',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.onPrimary.withValues(alpha: 0.68),
                      height: 1.4,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              );

              final caloriesBlock = Container(
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                decoration: BoxDecoration(
                  color: AppColors.onPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(
                    color: AppColors.onPrimary.withValues(alpha: 0.14),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Calories',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.onPrimary.withValues(alpha: 0.72),
                            fontSize: 9.5,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          calories == null ? '—' : '$calories',
                          style: AppTextStyles.titleLarge.copyWith(
                            fontSize: 23,
                            height: 1,
                            color: AppColors.onPrimary,
                          ),
                        ),
                        if (calories != null) ...<Widget>[
                          const SizedBox(width: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              'kcal',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.onPrimary.withValues(
                                  alpha: 0.68,
                                ),
                                fontSize: 9,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      calories == null
                          ? 'Awaiting complete analysis'
                          : 'Across logged meals',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.onPrimary.withValues(alpha: 0.68),
                        height: 1.35,
                        fontSize: 9.5,
                      ),
                    ),
                    if (hasMacros) ...<Widget>[
                      const SizedBox(height: AppTheme.spaceSm),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          _MacroPill(
                            label:
                                '${_formatGrams(summary.totalProteinGrams!)} g protein',
                          ),
                          _MacroPill(
                            label:
                                '${_formatGrams(summary.totalCarbohydrateGrams!)} g carbs',
                          ),
                          _MacroPill(
                            label:
                                '${_formatGrams(summary.totalFatGrams!)} g fat',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (compact)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        mealsBlock,
                        const SizedBox(height: AppTheme.spaceMd),
                        caloriesBlock,
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Expanded(child: mealsBlock),
                        const SizedBox(width: AppTheme.spaceLg),
                        Expanded(child: caloriesBlock),
                      ],
                    ),
                  if (supportingNote != null) ...<Widget>[
                    const SizedBox(height: AppTheme.spaceMd),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: AppColors.onPrimary.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            supportingNote,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.onPrimary.withValues(
                                alpha: 0.75,
                              ),
                              height: 1.4,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  static String _formatGrams(double value) {
    final rounded = value.roundToDouble();
    return rounded == value
        ? rounded.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}

class _MacroPill extends StatelessWidget {
  const _MacroPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.onPrimary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(color: AppColors.onPrimary.withValues(alpha: 0.14)),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.onPrimary.withValues(alpha: 0.82),
          fontSize: 9.5,
          height: 1.2,
        ),
      ),
    );
  }
}
