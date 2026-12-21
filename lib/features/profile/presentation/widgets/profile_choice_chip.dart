import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';

/// Selectable pill used by the Profile preference sections.
class ProfileChoiceChip extends StatelessWidget {
  const ProfileChoiceChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final iconData = icon;
    final leadingIcon = isSelected ? Icons.check_rounded : iconData;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.background.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          border: Border.all(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.75)
                : AppColors.border.withValues(alpha: 0.72),
          ),
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onSelected,
            splashColor: AppColors.primary.withValues(alpha: 0.07),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceMd,
                vertical: 9,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (leadingIcon != null) ...<Widget>[
                    Icon(
                      leadingIcon,
                      size: 13,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isSelected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
