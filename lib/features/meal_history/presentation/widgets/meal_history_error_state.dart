import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';

/// Honest error state for a day that could not be loaded.
class MealHistoryErrorState extends StatelessWidget {
  const MealHistoryErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return NutriSurface(
      padding: const EdgeInsets.all(AppTheme.spaceXl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const NutriPill(
            label: 'Could not load',
            icon: Icons.cloud_off_rounded,
            tone: NutriPillTone.warning,
            dense: true,
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'Meal history is unavailable',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              fontSize: 18,
              height: 1.25,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spaceXl),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
