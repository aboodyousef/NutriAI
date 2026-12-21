import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../models/scanner_status.dart';

/// Primary and secondary actions for the Scanner screen.
class ScannerActionButtons extends StatelessWidget {
  const ScannerActionButtons({
    super.key,
    required this.status,
    required this.canCapture,
    required this.onCapture,
    required this.onPickGallery,
    required this.onRetry,
    required this.onScanAnother,
  });

  final ScannerStatus status;
  final bool canCapture;
  final VoidCallback onCapture;
  final VoidCallback onPickGallery;
  final VoidCallback onRetry;
  final VoidCallback onScanAnother;

  @override
  Widget build(BuildContext context) {
    final isImageReady = status == ScannerStatus.imageReady;
    final isFailure =
        status == ScannerStatus.permissionDenied ||
        status == ScannerStatus.cameraUnavailable ||
        status == ScannerStatus.error;
    final isBusy =
        status == ScannerStatus.initializing ||
        status == ScannerStatus.processing;

    if (isFailure) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.photo_camera_front_rounded, size: 20),
            label: const Text('Try Camera Again'),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          OutlinedButton.icon(
            onPressed: onPickGallery,
            icon: const Icon(Icons.photo_library_outlined, size: 19),
            label: const Text('Choose from Gallery'),
          ),
        ],
      );
    }

    if (isImageReady) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ElevatedButton.icon(
            onPressed: onScanAnother,
            icon: const Icon(Icons.refresh_rounded, size: 20),
            label: const Text('Scan Another Meal'),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          OutlinedButton.icon(
            onPressed: onPickGallery,
            icon: const Icon(Icons.photo_library_outlined, size: 19),
            label: const Text('Choose Another Photo'),
          ),
        ],
      );
    }

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: Alignment.center,
                child: _RoundAction(
                  icon: Icons.photo_library_outlined,
                  label: 'Gallery',
                  onTap: isBusy ? null : onPickGallery,
                ),
              ),
            ),
            _ShutterButton(
              isBusy: isBusy,
              canCapture: canCapture,
              onTap: canCapture ? onCapture : null,
            ),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Text(
          isBusy
              ? status == ScannerStatus.processing
                    ? 'Preparing photo...'
                    : 'Starting camera...'
              : 'Tap the shutter to capture your meal',
          textAlign: TextAlign.center,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10.5,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({
    required this.isBusy,
    required this.canCapture,
    required this.onTap,
  });

  final bool isBusy;
  final bool canCapture;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = canCapture && !isBusy;

    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Capture meal photo',
      onTap: onTap,
      excludeSemantics: true,
      child: SizedBox(
        width: 88,
        height: 88,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: enabled
                      ? AppColors.primary.withValues(alpha: 0.35)
                      : AppColors.border,
                  width: 1.5,
                ),
              ),
            ),
            Material(
              color: enabled ? AppColors.primary : AppColors.surfaceSecondary,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap == null
                    ? null
                    : () {
                        unawaited(HapticFeedback.mediumImpact());
                        onTap!();
                      },
                customBorder: const CircleBorder(),
                splashColor: AppColors.onPrimary.withValues(alpha: 0.12),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: Center(
                    child: isBusy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.primary,
                            ),
                          )
                        : Icon(
                            Icons.photo_camera_rounded,
                            color: enabled
                                ? AppColors.onPrimary
                                : AppColors.textSecondary,
                            size: 28,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null
        ? AppColors.textSecondary.withValues(alpha: 0.55)
        : AppColors.textPrimary;

    return Semantics(
      button: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceSm,
            vertical: AppTheme.spaceSm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.7),
                  ),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: color,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
