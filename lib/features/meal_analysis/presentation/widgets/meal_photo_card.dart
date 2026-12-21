import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_icon_tile.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import '../../../scanner/domain/entities/meal_image.dart';

/// Full-bleed hero for the exact meal photo acquired by the Scanner.
class MealPhotoCard extends StatelessWidget {
  const MealPhotoCard({
    super.key,
    required this.image,
    this.showOverlay = true,
  });

  final MealImage image;
  final bool showOverlay;

  @override
  Widget build(BuildContext context) {
    final isCamera = image.source == MealImageSource.camera;
    final sourceLabel = isCamera ? 'Camera photo' : 'Gallery photo';

    return Semantics(
      container: true,
      image: true,
      label: '$sourceLabel selected for meal analysis',
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.file(
            File(image.path),
            fit: BoxFit.cover,
            cacheWidth: 1600,
            errorBuilder: (context, error, stackTrace) {
              return const _PhotoUnavailable();
            },
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  AppColors.imageScrim.withValues(alpha: 0.25),
                  AppColors.transparent,
                  AppColors.imageScrim.withValues(alpha: 0.15),
                  AppColors.imageScrim.withValues(alpha: 0.9),
                ],
                stops: const <double>[0, 0.3, 0.62, 1],
              ),
            ),
          ),
          if (showOverlay)
            Positioned(
              left: AppTheme.spaceXl,
              right: AppTheme.spaceXl,
              bottom: AppTheme.spaceXl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  NutriPill(
                    label: sourceLabel,
                    icon: isCamera
                        ? Icons.photo_camera_outlined
                        : Icons.photo_library_outlined,
                    tone: NutriPillTone.lime,
                    dense: true,
                  ),
                  const SizedBox(height: AppTheme.spaceMd),
                  Text(
                    'Your meal, in focus',
                    style: AppTextStyles.displaySmall.copyWith(
                      color: AppColors.onPrimary,
                      fontSize: 28,
                      height: 1.04,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spaceXs),
                  Text(
                    'Review the photo before saving the meal.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.onPrimary.withValues(alpha: 0.8),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoUnavailable extends StatelessWidget {
  const _PhotoUnavailable();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const NutriIconTile(
              icon: Icons.broken_image_outlined,
              size: 56,
              color: AppColors.warning,
            ),
            const SizedBox(height: AppTheme.spaceLg),
            Text(
              'Photo unavailable',
              style: AppTextStyles.titleSmall.copyWith(fontSize: 15),
            ),
            const SizedBox(height: AppTheme.spaceXs),
            Text(
              'The selected image could not be displayed.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
