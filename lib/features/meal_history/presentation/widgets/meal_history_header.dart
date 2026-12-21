import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_pill.dart';

/// Top section of the Meal History screen.
class MealHistoryHeader extends StatelessWidget {
  const MealHistoryHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                onPressed: onBack,
                tooltip: 'Back to Home',
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.textPrimary,
                  side: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.8),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
            ),
            const Spacer(),
            const NutriPill(
              label: 'Account journal',
              icon: Icons.cloud_outlined,
              dense: true,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceXl),
        Row(
          children: <Widget>[
            Container(
              width: 24,
              height: 2,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'NUTRITION JOURNAL',
              style: AppTextStyles.eyebrow.copyWith(
                fontSize: 9.5,
                letterSpacing: 1.7,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Semantics(
          header: true,
          child: Text(
            'Meal History',
            style: AppTextStyles.displaySmall.copyWith(
              fontSize: 34,
              height: 1.04,
              letterSpacing: -1,
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spaceXs),
        Text(
          'A quiet record of what you eat, day by day.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
            height: 1.5,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}
