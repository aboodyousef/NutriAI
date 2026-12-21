import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_text_styles.dart';
import '../../shared/theme/app_theme.dart';
import 'nutri_icon_tile.dart';
import 'nutri_pill.dart';

/// Designed empty state that stays inviting without inventing data.
class NutriEmptyState extends StatelessWidget {
  const NutriEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.badge,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? badge;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final badgeLabel = badge;
    final actionWidget = action;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? AppTheme.spaceLg : AppTheme.spaceXl),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          NutriIconTile(
            icon: icon,
            size: compact ? 44 : 56,
            color: AppColors.primary,
          ),
          SizedBox(height: compact ? AppTheme.spaceMd : AppTheme.spaceLg),
          if (badgeLabel != null) ...<Widget>[
            NutriPill(label: badgeLabel, tone: NutriPillTone.lime, dense: true),
            const SizedBox(height: AppTheme.spaceSm),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleSmall.copyWith(
              fontSize: compact ? 14 : 16,
              height: 1.3,
            ),
          ),
          const SizedBox(height: AppTheme.spaceXs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
              ),
            ),
          ),
          if (actionWidget != null) ...<Widget>[
            SizedBox(height: compact ? AppTheme.spaceMd : AppTheme.spaceLg),
            actionWidget,
          ],
        ],
      ),
    );
  }
}
