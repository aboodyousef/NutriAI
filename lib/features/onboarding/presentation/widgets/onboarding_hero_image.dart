import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';

/// One image source for an onboarding hero.
///
/// Keeping local and remote images behind this small abstraction makes it a
/// one-line change to replace the temporary network photos with registered
/// project assets later.
sealed class OnboardingImageSource {
  const OnboardingImageSource();
}

class OnboardingAssetImage extends OnboardingImageSource {
  const OnboardingAssetImage(this.path);

  final String path;
}

/// Copy for the optional floating nutrition badge on a hero image.
class OnboardingBadgeData {
  const OnboardingBadgeData({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;
}

/// Rounded onboarding photograph with a readability scrim, an optional meal
/// badge and an optional AI scan overlay.
class OnboardingHeroImage extends StatelessWidget {
  const OnboardingHeroImage({
    super.key,
    required this.image,
    required this.semanticLabel,
    this.badge,
    this.showScanOverlay = false,
  });

  final OnboardingImageSource image;
  final String semanticLabel;
  final OnboardingBadgeData? badge;
  final bool showScanOverlay;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildImage(),
            ColoredBox(color: AppColors.imageScrim.withValues(alpha: 0.06)),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.transparent,
                    AppColors.transparent,
                    AppColors.imageScrim.withValues(alpha: 0.12),
                    AppColors.imageScrim.withValues(alpha: 0.76),
                  ],
                  stops: const [0, 0.52, 0.72, 1],
                ),
              ),
            ),
            if (showScanOverlay)
              const IgnorePointer(
                child: CustomPaint(painter: _ScanFramePainter()),
              ),
            if (badge != null)
              Positioned(
                left: AppTheme.spaceLg,
                bottom: AppTheme.spaceLg,
                child: _NutritionBadge(data: badge!),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (image is OnboardingAssetImage) {
      return Image.asset(
        (image as OnboardingAssetImage).path,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => const _ImageErrorState(),
      );
    }

    return const _ImageErrorState();
  }
}

class _ImageErrorState extends StatelessWidget {
  const _ImageErrorState();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              size: 30,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              'Visual unavailable',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionBadge extends StatelessWidget {
  const _NutritionBadge({required this.data});

  final OnboardingBadgeData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.imageScrim.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.onPrimary.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.22),
              ),
            ),
            child: Icon(data.icon, color: AppColors.accent, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.value,
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.onPrimary,
                  fontSize: 15,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                data.label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.onPrimary.withValues(alpha: 0.72),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Minimal viewfinder accents that suggest AI food scanning without adding
/// another card or button to the page.
class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 22.0;
    const cornerLength = 22.0;

    final frame = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );

    final shadowPaint = Paint()
      ..color = AppColors.imageScrim.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final accentPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final corners = Path()
      ..moveTo(frame.left, frame.top + cornerLength)
      ..lineTo(frame.left, frame.top)
      ..lineTo(frame.left + cornerLength, frame.top)
      ..moveTo(frame.right - cornerLength, frame.top)
      ..lineTo(frame.right, frame.top)
      ..lineTo(frame.right, frame.top + cornerLength)
      ..moveTo(frame.right, frame.bottom - cornerLength)
      ..lineTo(frame.right, frame.bottom)
      ..lineTo(frame.right - cornerLength, frame.bottom)
      ..moveTo(frame.left + cornerLength, frame.bottom)
      ..lineTo(frame.left, frame.bottom)
      ..lineTo(frame.left, frame.bottom - cornerLength);

    canvas.drawPath(corners, shadowPaint);
    canvas.drawPath(corners, accentPaint);

    final scanLineY = frame.center.dy;
    final scanStart = Offset(frame.left + 10, scanLineY);
    final scanEnd = Offset(frame.right - 10, scanLineY);

    canvas.drawLine(scanStart, scanEnd, shadowPaint..strokeWidth = 4);
    canvas.drawLine(
      scanStart,
      scanEnd,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.55)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) => false;
}
