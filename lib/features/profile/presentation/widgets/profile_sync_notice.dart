import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';

/// Inline status for loading, saving, and preference sync failures.
class ProfileSyncNotice extends StatelessWidget {
  const ProfileSyncNotice({
    super.key,
    required this.isLoading,
    required this.isSaving,
    required this.errorMessage,
    required this.onRetry,
  });

  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final error = errorMessage;
    final isError = error != null && error.isNotEmpty;

    if (!isLoading && !isSaving && !isError) {
      return const SizedBox.shrink();
    }

    final color = isError ? AppColors.warning : AppColors.primary;
    final icon = isError
        ? Icons.cloud_off_rounded
        : isSaving
        ? Icons.cloud_upload_outlined
        : Icons.sync_rounded;
    final message = isError
        ? error
        : isSaving
        ? 'Saving your preferences...'
        : 'Loading your saved preferences...';

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 15, color: color),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
                fontSize: 10.5,
              ),
            ),
          ),
          if (isError) ...<Widget>[
            const SizedBox(width: AppTheme.spaceSm),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: AppTextStyles.labelSmall.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ],
      ),
    );
  }
}
