import 'dart:async';

import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/shared/widgets/nutri_section_header.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';

import '../models/meal_period_display.dart';
import 'meal_history_card.dart';
import 'meal_history_empty_state.dart';
import 'meal_history_error_state.dart';

/// Daily meal timeline grouped by the four meal periods.
class MealTimelineSection extends StatelessWidget {
  const MealTimelineSection({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.meals,
    required this.onScanMeal,
    required this.onMealTap,
    required this.onRetry,
    this.isLoadingMore = false,
    this.hasMoreMeals = false,
    this.onLoadMore,
  });

  final bool isLoading;
  final String? errorMessage;
  final List<Meal> meals;
  final VoidCallback onScanMeal;
  final ValueChanged<Meal> onMealTap;
  final VoidCallback onRetry;
  final bool isLoadingMore;
  final bool hasMoreMeals;
  final Future<void> Function()? onLoadMore;

  @override
  Widget build(BuildContext context) {
    final periods = MealPeriod.values;
    final grouped = <MealPeriod, List<Meal>>{
      for (final period in periods)
        period: meals.where((meal) => meal.mealType == period).toList(),
    };
    final error = errorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NutriSectionHeader(
          eyebrow: 'Journal',
          title: 'Meal timeline',
          subtitle: 'Grouped by the rhythm of your day.',
          trailing: isLoading
              ? const NutriPill(label: 'Loading', dense: true)
              : NutriPill(
                  label: error != null
                      ? 'Unavailable'
                      : '${meals.length} logged',
                  tone: error != null || meals.isEmpty
                      ? NutriPillTone.neutral
                      : NutriPillTone.lime,
                  dense: true,
                ),
        ),
        const SizedBox(height: AppTheme.spaceMd),
        if (isLoading)
          const _TimelineLoading()
        else if (error != null)
          MealHistoryErrorState(message: error, onRetry: onRetry)
        else if (meals.isEmpty)
          MealHistoryEmptyState(onScanMeal: onScanMeal)
        else ...<Widget>[
          for (final period in periods)
            if (grouped[period]!.isNotEmpty) ...<Widget>[
              _MealPeriodGroup(
                period: period,
                meals: grouped[period]!,
                onMealTap: onMealTap,
              ),
              const SizedBox(height: AppTheme.spaceLg),
            ],
          OutlinedButton.icon(
            onPressed: onScanMeal,
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
            label: const Text('Scan another meal'),
          ),
          if (hasMoreMeals && onLoadMore != null) ...<Widget>[
            const SizedBox(height: AppTheme.spaceSm),
            isLoadingMore
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppTheme.spaceSm),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    ),
                  )
                : OutlinedButton.icon(
                    onPressed: () => unawaited(onLoadMore!()),
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: const Text('Load more meals'),
                  ),
          ],
        ],
      ],
    );
  }
}

class _MealPeriodGroup extends StatelessWidget {
  const _MealPeriodGroup({
    required this.period,
    required this.meals,
    required this.onMealTap,
  });

  final MealPeriod period;
  final List<Meal> meals;
  final ValueChanged<Meal> onMealTap;

  @override
  Widget build(BuildContext context) {
    final countLabel = meals.length == 1 ? '1 meal' : '${meals.length} meals';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            NutriIconTile(icon: period.icon, size: 38, iconSize: 17),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: Text(
                period.label,
                style: AppTextStyles.titleSmall.copyWith(
                  fontSize: 15,
                  height: 1.25,
                ),
              ),
            ),
            Text(
              countLabel,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Container(
          margin: const EdgeInsets.only(left: 18),
          padding: const EdgeInsets.only(left: AppTheme.spaceMd),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: AppColors.border.withValues(alpha: 0.55)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var index = 0; index < meals.length; index++) ...<Widget>[
                MealHistoryCard(
                  meal: meals[index],
                  onTap: () => onMealTap(meals[index]),
                ),
                if (index < meals.length - 1)
                  const SizedBox(height: AppTheme.spaceSm),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineLoading extends StatelessWidget {
  const _TimelineLoading();

  @override
  Widget build(BuildContext context) {
    return NutriSurface(
      padding: const EdgeInsets.all(AppTheme.spaceXl),
      child: Column(
        children: <Widget>[
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'Loading meals for this day...',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
