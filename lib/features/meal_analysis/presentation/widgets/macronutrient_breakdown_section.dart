import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_inline_empty_state.dart';
import '../../domain/entities/meal_nutrition.dart';
import 'analysis_section_card.dart';

/// Visual protein, carbohydrate, and fat breakdown.
class MacronutrientBreakdownSection extends StatelessWidget {
  const MacronutrientBreakdownSection({super.key, required this.nutrition});

  final MealNutrition? nutrition;

  @override
  Widget build(BuildContext context) {
    final current = nutrition;
    final protein = current?.proteinGrams;
    final carbohydrates = current?.carbohydrateGrams;
    final fat = current?.fatGrams;
    final total = (protein ?? 0) + (carbohydrates ?? 0) + (fat ?? 0);
    final hasBreakdown =
        protein != null && carbohydrates != null && fat != null && total > 0;

    return AnalysisSectionCard(
      icon: Icons.donut_large_rounded,
      title: 'Macronutrients',
      subtitle: 'Protein · Carbohydrates · Fat',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!hasBreakdown) ...<Widget>[
            const NutriInlineEmptyState(
              icon: Icons.donut_large_rounded,
              message:
                  'A macro breakdown requires protein, carbohydrate, and '
                  'fat values from the matched reference records.',
            ),
            const SizedBox(height: AppTheme.spaceMd),
          ] else ...<Widget>[
            _MacroBar(
              protein: protein,
              carbohydrates: carbohydrates,
              fat: fat,
              total: total,
            ),
            const SizedBox(height: AppTheme.spaceLg),
          ],
          _MacroRow(
            label: 'Protein',
            color: AppColors.primary,
            grams: protein,
            total: total,
          ),
          const SizedBox(height: AppTheme.spaceSm),
          _MacroRow(
            label: 'Carbohydrates',
            color: AppColors.warning,
            grams: carbohydrates,
            total: total,
          ),
          const SizedBox(height: AppTheme.spaceSm),
          _MacroRow(
            label: 'Fat',
            color: AppColors.success,
            grams: fat,
            total: total,
          ),
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.protein,
    required this.carbohydrates,
    required this.fat,
    required this.total,
  });

  final double protein;
  final double carbohydrates;
  final double fat;
  final double total;

  @override
  Widget build(BuildContext context) {
    final proteinFlex = _flexFor(protein, total);
    final carbFlex = _flexFor(carbohydrates, total);
    final fatFlex = _flexFor(fat, total);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      child: SizedBox(
        height: 10,
        child: Row(
          children: <Widget>[
            if (proteinFlex > 0)
              Expanded(
                flex: proteinFlex,
                child: const ColoredBox(color: AppColors.primary),
              ),
            if (carbFlex > 0)
              Expanded(
                flex: carbFlex,
                child: const ColoredBox(color: AppColors.warning),
              ),
            if (fatFlex > 0)
              Expanded(
                flex: fatFlex,
                child: const ColoredBox(color: AppColors.success),
              ),
          ],
        ),
      ),
    );
  }

  static int _flexFor(double value, double total) {
    if (value <= 0 || total <= 0) {
      return 0;
    }
    return math.max(1, (value / total * 1000).round());
  }
}

class _MacroRow extends StatelessWidget {
  const _MacroRow({
    required this.label,
    required this.color,
    required this.grams,
    required this.total,
  });

  final String label;
  final Color color;
  final double? grams;
  final double total;

  @override
  Widget build(BuildContext context) {
    final value = grams;
    final percentage = (value != null && total > 0)
        ? (value / total * 100).round()
        : null;

    return Row(
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppTheme.spaceSm),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              height: 1.3,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value != null ? '${_formatGrams(value)} g' : '—',
          style: AppTextStyles.labelSmall.copyWith(
            color: value != null
                ? AppColors.textPrimary
                : AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            percentage != null ? '$percentage%' : '',
            textAlign: TextAlign.right,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.2,
            ),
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
