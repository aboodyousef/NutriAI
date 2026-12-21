import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_icon_tile.dart';

/// Friendly placeholder shown inside the preview area when the live feed is not
/// available.
class ScannerStatePanel extends StatelessWidget {
  const ScannerStatePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.iconColor = AppColors.primary,
  }) : isLoading = false;

  const ScannerStatePanel.loading({
    super.key,
    required this.title,
    required this.message,
  }) : icon = null,
       iconColor = AppColors.primary,
       isLoading = true;

  final IconData? icon;
  final String title;
  final String message;
  final Color iconColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (isLoading)
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(17),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.primary,
                  ),
                ),
              )
            else
              NutriIconTile(
                icon: icon ?? Icons.camera_alt_outlined,
                size: 56,
                color: iconColor,
              ),
            const SizedBox(height: AppTheme.spaceLg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.titleMedium.copyWith(
                fontSize: 17,
                height: 1.3,
              ),
            ),
            const SizedBox(height: AppTheme.spaceSm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
