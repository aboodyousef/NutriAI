import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_inline_empty_state.dart';
import 'analysis_section_card.dart';

/// Section for ingredients detected in the meal.
class IngredientsSection extends StatelessWidget {
  const IngredientsSection({super.key, required this.ingredients});

  final List<String> ingredients;

  @override
  Widget build(BuildContext context) {
    return AnalysisSectionCard(
      icon: Icons.eco_outlined,
      title: 'Ingredients',
      subtitle: 'What goes into the meal',
      trailing: ingredients.isEmpty
          ? null
          : Text(
              '${ingredients.length}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
      child: ingredients.isEmpty
          ? const NutriInlineEmptyState(
              icon: Icons.inventory_2_outlined,
              message:
                  'Visible ingredients will appear here after the AI '
                  'provider returns a result.',
            )
          : Wrap(
              spacing: AppTheme.spaceSm,
              runSpacing: AppTheme.spaceSm,
              children: <Widget>[
                for (final ingredient in ingredients)
                  _IngredientChip(label: ingredient),
              ],
            ),
    );
  }
}

class _IngredientChip extends StatelessWidget {
  const _IngredientChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.spa_outlined, size: 12, color: AppColors.success),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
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
