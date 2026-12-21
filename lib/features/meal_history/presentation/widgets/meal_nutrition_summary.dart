import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';

/// Compact nutrition chips for a meal that has real analysis data.
///
/// Callers must only render this widget when complete nutrition values exist.
/// It never provides placeholder or estimated values.
class MealNutritionSummary extends StatelessWidget {
  const MealNutritionSummary({
    super.key,
    required this.calories,
    required this.proteinGrams,
    required this.carbohydrateGrams,
    required this.fatGrams,
  });

  final int calories;
  final double proteinGrams;
  final double carbohydrateGrams;
  final double fatGrams;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        _NutritionChip(
          icon: Icons.local_fire_department_rounded,
          label: '$calories kcal',
          color: AppColors.warning,
        ),
        _NutritionChip(
          icon: Icons.fitness_center_rounded,
          label: '${_formatGrams(proteinGrams)} g protein',
          color: AppColors.primary,
        ),
        _NutritionChip(
          icon: Icons.grain_rounded,
          label: '${_formatGrams(carbohydrateGrams)} g carbs',
          color: AppColors.success,
        ),
        _NutritionChip(
          icon: Icons.water_drop_outlined,
          label: '${_formatGrams(fatGrams)} g fat',
          color: AppColors.textSecondary,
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

class _NutritionChip extends StatelessWidget {
  const _NutritionChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
