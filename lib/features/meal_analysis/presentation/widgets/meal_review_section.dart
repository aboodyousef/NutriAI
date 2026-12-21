import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_inline_empty_state.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';

import '../models/meal_analysis_item.dart';
import 'analysis_section_card.dart';

/// Editable review of the recognized and matched foods.
///
/// Confirmation is explicit. The section never presents a match or a portion as
/// laboratory-verified; all nutrition shown here is a reference-backed estimate.
class MealReviewSection extends StatelessWidget {
  const MealReviewSection({
    super.key,
    required this.items,
    required this.isConfirmed,
    required this.isMatching,
    required this.onEdit,
    required this.onFindMatch,
    required this.onClearMatch,
    required this.onRemove,
    required this.onAddItem,
    required this.onToggleConfirmed,
  });

  final List<MealAnalysisItem> items;
  final bool isConfirmed;
  final bool isMatching;
  final void Function(int index) onEdit;
  final void Function(int index) onFindMatch;
  final void Function(int index) onClearMatch;
  final void Function(int index) onRemove;
  final VoidCallback onAddItem;
  final ValueChanged<bool> onToggleConfirmed;

  @override
  Widget build(BuildContext context) {
    return AnalysisSectionCard(
      icon: Icons.fact_check_outlined,
      title: 'Review items',
      subtitle: 'Correct foods, portions, and USDA matches before saving',
      trailing: items.isEmpty
          ? null
          : NutriPill(
              label: '${items.length}',
              tone: isConfirmed ? NutriPillTone.success : NutriPillTone.warning,
              dense: true,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (items.isEmpty)
            const NutriInlineEmptyState(
              icon: Icons.playlist_add_rounded,
              message:
                  'No reviewable foods yet. Run analysis again or add a '
                  'food manually.',
            )
          else
            for (var index = 0; index < items.length; index++) ...<Widget>[
              _ItemCard(
                item: items[index],
                onEdit: () => onEdit(index),
                onFindMatch: () => onFindMatch(index),
                onClearMatch: () => onClearMatch(index),
                onRemove: () => onRemove(index),
              ),
              if (index != items.length - 1)
                const SizedBox(height: AppTheme.spaceSm),
            ],
          const SizedBox(height: AppTheme.spaceMd),
          OutlinedButton.icon(
            onPressed: onAddItem,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add food manually'),
          ),
          const SizedBox(height: AppTheme.spaceLg),
          _ConfirmationTile(
            isConfirmed: isConfirmed,
            isMatching: isMatching,
            enabled: items.isNotEmpty && !isMatching,
            onChanged: onToggleConfirmed,
          ),
          const SizedBox(height: AppTheme.spaceSm),
          Text(
            'Nutrition values are estimates calculated from USDA FoodData '
            'Central reference records and the portions you confirm. They are '
            'not laboratory measurements.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary.withValues(alpha: 0.85),
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.onEdit,
    required this.onFindMatch,
    required this.onClearMatch,
    required this.onRemove,
  });

  final MealAnalysisItem item;
  final VoidCallback onEdit;
  final VoidCallback onFindMatch;
  final VoidCallback onClearMatch;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final aiConfidence = (item.aiConfidence * 100).round();
    final matchTone = item.hasMatch
        ? NutriPillTone.success
        : NutriPillTone.warning;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  item.displayName,
                  style: AppTextStyles.titleSmall.copyWith(
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spaceSm),
              if (item.aiConfidence > 0)
                NutriPill(
                  label: item.aiAmbiguous ? 'AI unsure' : 'AI $aiConfidence%',
                  tone: item.aiAmbiguous
                      ? NutriPillTone.warning
                      : NutriPillTone.neutral,
                  dense: true,
                ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceXs),
          Text(
            item.servingLabel,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11.5,
              height: 1.3,
            ),
          ),
          if (item.grams != null)
            Text(
              '${_formatGrams(item.grams!)} g resolved'
              '${item.portionEstimated ? ' · estimated from a named portion' : ''}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.3,
              ),
            )
          else
            Text(
              'Gram weight unavailable. Edit the serving or choose a USDA '
              'portion to calculate nutrition.',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.warning,
                fontSize: 10,
                height: 1.3,
              ),
            ),
          const SizedBox(height: AppTheme.spaceSm),
          Row(
            children: <Widget>[
              NutriPill(
                label: item.hasMatch ? 'USDA matched' : 'Not matched',
                tone: matchTone,
                dense: true,
              ),
              if (item.matchConfidence != null) ...<Widget>[
                const SizedBox(width: AppTheme.spaceXs),
                NutriPill(
                  label: 'Match ${(item.matchConfidence! * 100).round()}%',
                  dense: true,
                ),
              ],
              if (item.isSearching) ...<Widget>[
                const SizedBox(width: AppTheme.spaceSm),
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.6),
                ),
              ],
            ],
          ),
          if (item.match != null) ...<Widget>[
            const SizedBox(height: AppTheme.spaceXs),
            Text(
              item.match!.description,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ],
          if (item.aiAmbiguous && item.ambiguityReason != null) ...<Widget>[
            const SizedBox(height: AppTheme.spaceXs),
            Text(
              item.ambiguityReason!,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.warning,
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ],
          if (item.searchError != null) ...<Widget>[
            const SizedBox(height: AppTheme.spaceXs),
            Text(
              item.searchError!,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.error,
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: AppTheme.spaceXs),
          Text(
            _nutritionLabel(item),
            style: AppTextStyles.labelSmall.copyWith(
              color: item.hasNutrition
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: AppTheme.spaceXs),
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceXs,
            children: <Widget>[
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: onFindMatch,
                icon: const Icon(Icons.search_rounded, size: 15),
                label: Text(item.hasMatch ? 'Change match' : 'Find match'),
              ),
              if (item.hasMatch)
                TextButton(
                  onPressed: onClearMatch,
                  child: const Text('Clear match'),
                ),
              IconButton(
                onPressed: onRemove,
                tooltip: 'Remove item',
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: AppColors.error,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _nutritionLabel(MealAnalysisItem item) {
    final nutrients = item.nutrients;
    if (!nutrients.hasAny) {
      return 'Nutrition unavailable for this item';
    }

    final parts = <String>[];
    if (nutrients.calories != null) {
      parts.add('${nutrients.calories!.round()} kcal');
    }
    if (nutrients.proteinGrams != null) {
      parts.add('P ${_formatGrams(nutrients.proteinGrams!)} g');
    }
    if (nutrients.carbohydrateGrams != null) {
      parts.add('C ${_formatGrams(nutrients.carbohydrateGrams!)} g');
    }
    if (nutrients.fatGrams != null) {
      parts.add('F ${_formatGrams(nutrients.fatGrams!)} g');
    }

    return parts.join(' · ');
  }

  static String _formatGrams(double value) {
    final rounded = value.roundToDouble();
    return rounded == value
        ? rounded.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}

class _ConfirmationTile extends StatelessWidget {
  const _ConfirmationTile({
    required this.isConfirmed,
    required this.isMatching,
    required this.enabled,
    required this.onChanged,
  });

  final bool isConfirmed;
  final bool isMatching;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = isConfirmed ? AppColors.success : AppColors.primary;
    final description = isMatching
        ? 'Waiting for USDA matching to finish before confirmation.'
        : isConfirmed
        ? 'Confirmed. You can now save the meal.'
        : 'Required before saving analyzed nutrition.';

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Checkbox(
            value: isConfirmed,
            onChanged: enabled ? (value) => onChanged(value ?? false) : null,
          ),
          const SizedBox(width: AppTheme.spaceXs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'I reviewed these foods and portions',
                  style: AppTextStyles.titleSmall.copyWith(
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
