import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import '../../domain/entities/meal_image.dart';
import '../models/scanner_status.dart';
import 'scanner_frame_overlay.dart';
import 'scanner_state_panel.dart';

/// The main camera/photo preview surface.
class ScannerPreviewPanel extends StatelessWidget {
  const ScannerPreviewPanel({
    super.key,
    required this.status,
    required this.cameraController,
    required this.selectedImage,
    required this.message,
  });

  final ScannerStatus status;
  final CameraController? cameraController;
  final MealImage? selectedImage;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final previewHeight = (MediaQuery.sizeOf(context).height * 0.48)
        .clamp(300.0, 560.0)
        .toDouble();
    final camera = cameraController;
    final hasCameraPreview =
        camera != null &&
        camera.value.isInitialized &&
        (status == ScannerStatus.ready || status == ScannerStatus.processing);
    final hasSelectedImage =
        selectedImage != null &&
        (status == ScannerStatus.imageReady ||
            status == ScannerStatus.processing);
    final showsStatePanel = !hasCameraPreview && !hasSelectedImage;
    final showProcessingOverlay =
        status == ScannerStatus.processing && !showsStatePanel;

    final semanticLabel = hasSelectedImage
        ? 'Selected meal photo'
        : hasCameraPreview
        ? 'Live camera preview with meal scanning frame'
        : 'Camera preview unavailable';

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        height: previewHeight,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusXxl),
          border: Border.all(
            color: hasSelectedImage
                ? AppColors.primary.withValues(alpha: 0.42)
                : AppColors.border.withValues(alpha: 0.8),
          ),
          boxShadow: AppTheme.softShadow,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (hasSelectedImage)
              _SelectedImagePreview(image: selectedImage!)
            else if (hasCameraPreview)
              _CameraPreviewSurface(controller: camera)
            else
              _StatePanel(status: status, message: message),
            if (hasCameraPreview)
              const Positioned.fill(child: ScannerFrameOverlay()),
            if (status == ScannerStatus.ready && hasCameraPreview)
              const Positioned(
                top: AppTheme.spaceMd,
                left: AppTheme.spaceMd,
                child: NutriPill(
                  label: 'Live camera',
                  icon: Icons.fiber_manual_record_rounded,
                  tone: NutriPillTone.lime,
                  dense: true,
                ),
              ),
            if (status == ScannerStatus.imageReady && hasSelectedImage)
              const Positioned(
                top: AppTheme.spaceMd,
                left: AppTheme.spaceMd,
                child: NutriPill(
                  label: 'Photo ready',
                  icon: Icons.check_rounded,
                  tone: NutriPillTone.success,
                  dense: true,
                ),
              ),
            if (hasCameraPreview && status == ScannerStatus.ready)
              Positioned(
                left: 0,
                right: 0,
                bottom: AppTheme.spaceLg,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceMd,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.imageScrim.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPill,
                        ),
                        border: Border.all(
                          color: AppColors.onPrimary.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Text(
                        'Center the full plate inside the frame',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.onPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (showProcessingOverlay)
              const Positioned.fill(child: _ProcessingOverlay()),
          ],
        ),
      ),
    );
  }
}

class _CameraPreviewSurface extends StatelessWidget {
  const _CameraPreviewSurface({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<CameraValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        if (!value.isInitialized) {
          return const ColoredBox(color: AppColors.imageScrim);
        }

        final isLandscape =
            value.deviceOrientation == DeviceOrientation.landscapeLeft ||
            value.deviceOrientation == DeviceOrientation.landscapeRight;
        final previewAspect = isLandscape
            ? value.aspectRatio
            : 1 / value.aspectRatio;

        return LayoutBuilder(
          builder: (context, constraints) {
            if (!constraints.hasBoundedHeight ||
                constraints.maxHeight <= 0 ||
                !previewAspect.isFinite ||
                previewAspect <= 0) {
              return CameraPreview(controller);
            }

            return ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: constraints.maxHeight * previewAspect,
                  height: constraints.maxHeight,
                  child: CameraPreview(controller),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _SelectedImagePreview extends StatelessWidget {
  const _SelectedImagePreview({required this.image});

  final MealImage image;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Image.file(
          File(image.path),
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          cacheWidth: 1440,
          errorBuilder: (context, error, stackTrace) {
            return const ScannerStatePanel(
              icon: Icons.broken_image_outlined,
              title: 'Photo unavailable',
              message:
                  'The selected image could not be displayed. Try another '
                  'photo or retake it with the camera.',
              iconColor: AppColors.warning,
            );
          },
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                AppColors.transparent,
                AppColors.transparent,
                AppColors.imageScrim.withValues(alpha: 0.5),
              ],
              stops: const <double>[0, 0.68, 1],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatePanel extends StatelessWidget {
  const _StatePanel({required this.status, required this.message});

  final ScannerStatus status;
  final String? message;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case ScannerStatus.initializing:
        return const ScannerStatePanel.loading(
          title: 'Starting camera',
          message: 'Getting the camera ready...',
        );
      case ScannerStatus.processing:
        return const ScannerStatePanel.loading(
          title: 'Preparing photo',
          message: 'Hang tight while we prepare your image.',
        );
      case ScannerStatus.permissionDenied:
        return ScannerStatePanel(
          icon: Icons.lock_outline_rounded,
          title: 'Camera access needed',
          message:
              message ??
              'Allow camera access in your device settings, or choose a meal '
                  'photo from your gallery.',
          iconColor: AppColors.warning,
        );
      case ScannerStatus.cameraUnavailable:
        return ScannerStatePanel(
          icon: Icons.no_photography_outlined,
          title: 'Camera unavailable',
          message:
              message ??
              'No camera is available on this device. Choose a meal photo '
                  'from your gallery instead.',
          iconColor: AppColors.textSecondary,
        );
      case ScannerStatus.error:
        return ScannerStatePanel(
          icon: Icons.error_outline_rounded,
          title: 'Something went wrong',
          message:
              message ??
              'Please try again, or choose a meal photo from your gallery.',
          iconColor: AppColors.error,
        );
      case ScannerStatus.ready:
      case ScannerStatus.imageReady:
        return const SizedBox.shrink();
    }
  }
}

class _ProcessingOverlay extends StatelessWidget {
  const _ProcessingOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.imageScrim.withValues(alpha: 0.78),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.9),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.24),
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            Text(
              'Preparing your photo...',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.onPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppTheme.spaceXs),
            Text(
              'This can take a moment on some devices.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.onPrimary.withValues(alpha: 0.74),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
