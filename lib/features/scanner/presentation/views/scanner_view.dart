import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_brand_mark.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import '../controllers/scanner_controller.dart';
import '../models/scanner_status.dart';
import '../widgets/scanner_action_buttons.dart';
import '../widgets/scanner_preview_panel.dart';

/// AI Food Scanner capture screen.
class ScannerView extends GetView<ScannerController> {
  const ScannerView({super.key});

  static const SystemUiOverlayStyle _overlayStyle = SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: AppColors.transparent,
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Obx(() {
                final status = controller.status.value;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _ScannerTopBar(status: status),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final horizontalPadding = constraints.maxWidth < 380
                              ? AppTheme.spaceLg
                              : AppTheme.spaceXl;

                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              AppTheme.spaceSm,
                              horizontalPadding,
                              AppTheme.spaceXl,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                ScannerPreviewPanel(
                                  status: status,
                                  cameraController: controller.cameraController,
                                  selectedImage: controller.selectedImage.value,
                                  message: controller.message.value,
                                ),
                                const SizedBox(height: AppTheme.spaceLg),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                        opacity: animation,
                                        child: SizeTransition(
                                          sizeFactor: animation,
                                          axisAlignment: -1,
                                          child: child,
                                        ),
                                      ),
                                  child: _StatusGuidance(
                                    key: ValueKey<ScannerStatus>(status),
                                    status: status,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                ScannerActionButtons(
                                  status: status,
                                  canCapture: controller.canCapture,
                                  onCapture: () =>
                                      unawaited(controller.capturePhoto()),
                                  onPickGallery: () =>
                                      unawaited(controller.pickFromGallery()),
                                  onRetry: controller.retryCamera,
                                  onScanAnother: controller.scanAnotherMeal,
                                ),
                                const SizedBox(height: AppTheme.spaceLg),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppTheme.spaceMd,
                                    vertical: AppTheme.spaceMd,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface.withValues(
                                      alpha: 0.74,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusLg,
                                    ),
                                    border: Border.all(
                                      color: AppColors.border.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: AppTheme.spaceSm),
                                      Expanded(
                                        child: Text(
                                          'Photo capture is ready. AI nutrition '
                                          'analysis is not connected in this '
                                          'build, so no results will be '
                                          'generated.',
                                          style: AppTextStyles.bodySmall
                                              .copyWith(
                                                color: AppColors.textSecondary,
                                                height: 1.45,
                                                fontSize: 10.5,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerTopBar extends StatelessWidget {
  const _ScannerTopBar({required this.status});

  final ScannerStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      ScannerStatus.initializing => ('Starting', NutriPillTone.neutral),
      ScannerStatus.ready => ('Live', NutriPillTone.lime),
      ScannerStatus.processing => ('Working', NutriPillTone.warning),
      ScannerStatus.imageReady => ('Photo ready', NutriPillTone.success),
      ScannerStatus.permissionDenied => ('Locked', NutriPillTone.warning),
      ScannerStatus.cameraUnavailable => ('No camera', NutriPillTone.neutral),
      ScannerStatus.error => ('Retry', NutriPillTone.error),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceLg,
        AppTheme.spaceSm,
        AppTheme.spaceLg,
        AppTheme.spaceMd,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              onPressed: () => Get.back<void>(),
              tooltip: 'Back',
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
                side: BorderSide(
                  color: AppColors.border.withValues(alpha: 0.8),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ),
          const SizedBox(width: AppTheme.spaceMd),
          const NutriBrandMark(size: 36),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Food scanner',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontSize: 17,
                    height: 1.2,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'CAMERA · GALLERY · REVIEW',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.spaceSm),
          NutriPill(label: label, tone: tone, dense: true),
        ],
      ),
    );
  }
}

class _StatusGuidance extends StatelessWidget {
  const _StatusGuidance({super.key, required this.status});

  final ScannerStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == ScannerStatus.imageReady) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(
              Icons.check_circle_outline_rounded,
              color: AppColors.success,
              size: 18,
            ),
            const SizedBox(width: AppTheme.spaceSm),
            Expanded(
              child: Text(
                'Photo ready. AI nutrition analysis is not connected in this '
                'build yet.',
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

    if (status != ScannerStatus.ready) {
      return const SizedBox.shrink();
    }

    return const Row(
      children: <Widget>[
        Expanded(
          child: _GuidanceChip(
            icon: Icons.center_focus_strong_rounded,
            label: 'Center plate',
          ),
        ),
        SizedBox(width: AppTheme.spaceSm),
        Expanded(
          child: _GuidanceChip(
            icon: Icons.light_mode_outlined,
            label: 'Good light',
          ),
        ),
        SizedBox(width: AppTheme.spaceSm),
        Expanded(
          child: _GuidanceChip(
            icon: Icons.pan_tool_alt_outlined,
            label: 'Hold steady',
          ),
        ),
      ],
    );
  }
}

class _GuidanceChip extends StatelessWidget {
  const _GuidanceChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceSm,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 5),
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
