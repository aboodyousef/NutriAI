import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';

import '../models/meal_date_format.dart';
import '../models/meal_period_display.dart';
import 'meal_image_view.dart';
import 'meal_nutrition_summary.dart';

/// Prepared meal card for the daily timeline.
///
/// The card shows the stored image, name, and logged date/time. Nutrition is
/// rendered only when the entry contains complete real nutrition data.
class MealHistoryCard extends StatelessWidget {
  const MealHistoryCard({super.key, required this.meal, required this.onTap});

  final Meal meal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = meal.displayName;
    final hasNutrition = meal.hasCompleteNutrition;
    final nutritionLabel = hasNutrition
        ? '${meal.calories} calories'
        : meal.isConfirmed
        ? 'Confirmed · nutrition incomplete'
        : meal.status.isNeedsReview
        ? 'Needs review'
        : 'Pending analysis';

    return Semantics(
      button: true,
      label:
          '${meal.mealType.label}. $title. ${MealDateFormat.mealDateTime(meal.consumedAt)}. $nutritionLabel.',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.65)),
        ),
        child: InkWell(
          onTap: onTap,
          splashColor: AppColors.primary.withValues(alpha: 0.05),
          highlightColor: AppColors.primary.withValues(alpha: 0.03),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceSm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _MealThumbnail(meal: meal),
                const SizedBox(width: AppTheme.spaceMd),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: AppTheme.spaceSm,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            NutriPill(
                              label: meal.mealType.label,
                              icon: meal.mealType.icon,
                              dense: true,
                            ),
                            Text(
                              MealDateFormat.mealTime(meal.consumedAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                                height: 1.2,
                              ),
                            ),
                            if (meal.isConfirmed)
                              const NutriPill(
                                label: 'Confirmed',
                                tone: NutriPillTone.success,
                                dense: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleSmall.copyWith(
                            fontSize: 14,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (hasNutrition)
                          MealNutritionSummary(
                            calories: meal.calories!,
                            proteinGrams: meal.proteinGrams!,
                            carbohydrateGrams: meal.carbohydrateGrams!,
                            fatGrams: meal.fatGrams!,
                          )
                        else
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.hourglass_top_rounded,
                                size: 12,
                                color: AppColors.textSecondary.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  nutritionLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                    fontSize: 10,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Padding(
                  padding: const EdgeInsets.only(top: AppTheme.spaceSm),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MealThumbnail extends StatelessWidget {
  const _MealThumbnail({required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      child: SizedBox(
        width: 82,
        height: 82,
        child: MealImageView(
          meal: meal,
          cacheWidth: 400,
          fallback: ColoredBox(
            color: AppColors.background,
            child: Center(
              child: NutriIconTile(
                icon: Icons.restaurant_outlined,
                size: 34,
                iconSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
