import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_text_styles.dart';
import '../../shared/theme/app_theme.dart';

/// Compact nutrition metric with a clear unavailable state.
class NutriMetricTile extends StatelessWidget {
  const NutriMetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.unit,
    this.accent = AppColors.primary,
    this.available = true,
    this.compact = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? unit;
  final Color accent;
  final bool available;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final valueUnit = unit;
    final semanticsLabel = valueUnit == null
        ? '$label: $value'
        : '$label: $value $valueUnit';

    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.all(compact ? AppTheme.spaceMd : AppTheme.spaceLg),
        decoration: BoxDecoration(
          color: AppColors.background.withValues(alpha: 0.36),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: compact ? 14 : 16, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: compact ? 9.5 : 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? AppTheme.spaceSm : AppTheme.spaceMd),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleLarge.copyWith(
                    fontSize: compact ? 20 : 24,
                    height: 1,
                    letterSpacing: -0.4,
                    color: available
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
                if (valueUnit != null) ...<Widget>[
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      valueUnit,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 9.5,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
