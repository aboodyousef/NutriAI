import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_inline_empty_state.dart';
import 'analysis_section_card.dart';

/// Section for foods recognized in the meal photo.
class DetectedFoodsSection extends StatelessWidget {
  const DetectedFoodsSection({super.key, required this.foods});

  final List<String> foods;

  @override
  Widget build(BuildContext context) {
    return AnalysisSectionCard(
      icon: Icons.restaurant_menu_rounded,
      title: 'Detected foods',
      subtitle: 'Foods recognized in your photo',
      trailing: foods.isEmpty
          ? null
          : Text(
              '${foods.length}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
      child: foods.isEmpty
          ? const NutriInlineEmptyState(
              message:
                  'Recognized foods will appear here after the AI '
                  'provider returns reviewable items.',
            )
          : Wrap(
              spacing: AppTheme.spaceSm,
              runSpacing: AppTheme.spaceSm,
              children: <Widget>[
                for (final food in foods) _FoodChip(label: food),
              ],
            ),
    );
  }
}

class _FoodChip extends StatelessWidget {
  const _FoodChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.check_rounded, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                height: 1.2,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
