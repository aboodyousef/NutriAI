import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';

import '../models/meal_period_display.dart';

/// Friendly empty state for a day with no recorded meals.
class MealHistoryEmptyState extends StatelessWidget {
  const MealHistoryEmptyState({super.key, required this.onScanMeal});

  final VoidCallback onScanMeal;

  @override
  Widget build(BuildContext context) {
    final periods = MealPeriod.values;

    return NutriSurface(
      padding: const EdgeInsets.all(AppTheme.spaceXl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              for (var index = 0; index < periods.length; index++) ...<Widget>[
                Expanded(child: _PeriodMarker(period: periods[index])),
                if (index < periods.length - 1)
                  Container(
                    width: 12,
                    height: 1,
                    color: AppColors.border.withValues(alpha: 0.6),
                  ),
              ],
            ],
          ),
          const SizedBox(height: AppTheme.spaceXl),
          const NutriPill(
            label: '0 meals',
            icon: Icons.menu_book_outlined,
            dense: true,
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'A fresh page for this day',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              fontSize: 19,
              height: 1.25,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(
              'No meals are recorded for this day. Scan a meal to begin your '
              'nutrition journal.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spaceXl),
          ElevatedButton.icon(
            onPressed: onScanMeal,
            icon: const Icon(Icons.photo_camera_rounded, size: 19),
            label: const Text('Scan a Meal'),
          ),
        ],
      ),
    );
  }
}

class _PeriodMarker extends StatelessWidget {
  const _PeriodMarker({required this.period});

  final MealPeriod period;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        NutriIconTile(
          icon: period.icon,
          size: 36,
          iconSize: 16,
          color: AppColors.textSecondary,
        ),
        const SizedBox(height: 5),
        Text(
          period.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 8.5,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}
