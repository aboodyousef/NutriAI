import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_text_styles.dart';
import '../../shared/theme/app_theme.dart';

enum NutriPillTone { neutral, lime, success, warning, error }

/// Compact status or category label with a restrained accent treatment.
class NutriPill extends StatelessWidget {
  const NutriPill({
    super.key,
    required this.label,
    this.icon,
    this.tone = NutriPillTone.neutral,
    this.dense = false,
  });

  final String label;
  final IconData? icon;
  final NutriPillTone tone;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final accent = switch (tone) {
      NutriPillTone.lime => AppColors.onAccent,
      NutriPillTone.success => AppColors.success,
      NutriPillTone.warning => AppColors.warning,
      NutriPillTone.error => AppColors.error,
      NutriPillTone.neutral => AppColors.textSecondary,
    };
    final hasAccent = tone != NutriPillTone.neutral;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: tone == NutriPillTone.lime
            ? AppColors.accent
            : hasAccent
            ? accent.withValues(alpha: 0.1)
            : AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(
          color: tone == NutriPillTone.lime
              ? AppColors.accent
              : hasAccent
              ? accent.withValues(alpha: 0.24)
              : AppColors.border.withValues(alpha: 0.85),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: dense ? 11 : 13, color: accent),
            const SizedBox(width: 5),
          ] else if (hasAccent) ...<Widget>[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(
              color: hasAccent ? accent : AppColors.textSecondary,
              fontSize: dense ? 8.5 : 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
