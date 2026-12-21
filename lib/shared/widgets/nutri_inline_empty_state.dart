import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';

/// Compact, honest empty state used inside a content section.
class NutriInlineEmptyState extends StatelessWidget {
  const NutriInlineEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.auto_awesome_rounded,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          NutriIconTile(icon: icon, size: 34, iconSize: 15),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
