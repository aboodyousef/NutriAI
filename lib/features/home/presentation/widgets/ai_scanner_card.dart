import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';

/// Featured entry point for the AI Food Scanner.
class AiScannerCard extends StatelessWidget {
  const AiScannerCard({super.key, required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceXl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.forest, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -43,
            top: -44,
            bottom: -44,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.2,
                child: SizedBox(
                  width: 174,
                  child: CustomPaint(painter: const _ScannerMotifPainter()),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.onPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.center_focus_strong_rounded,
                          color: AppColors.accent,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'A CLEARER LOOK',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.accent,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.north_east_rounded,
                    color: AppColors.accent,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceLg),
              Text(
                'Know what’s\\non your plate.',
                style: AppTextStyles.displaySmall.copyWith(
                  color: AppColors.onPrimary,
                  fontSize: 29,
                  height: 1.04,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'Take a photo to start a meal record.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.onPrimary.withValues(alpha: 0.76),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppTheme.spaceLg),
              ElevatedButton.icon(
                onPressed: onScan,
                icon: const Icon(Icons.photo_camera_rounded, size: 18),
                label: const Text('Scan a meal'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScannerMotifPainter extends CustomPainter {
  const _ScannerMotifPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final paint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final frame = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
    const corner = 28.0;

    final path = Path()
      ..moveTo(frame.left, frame.top + corner)
      ..lineTo(frame.left, frame.top)
      ..lineTo(frame.left + corner, frame.top)
      ..moveTo(frame.right - corner, frame.top)
      ..lineTo(frame.right, frame.top)
      ..lineTo(frame.right, frame.top + corner)
      ..moveTo(frame.right, frame.bottom - corner)
      ..lineTo(frame.right, frame.bottom)
      ..lineTo(frame.right - corner, frame.bottom)
      ..moveTo(frame.left + corner, frame.bottom)
      ..lineTo(frame.left, frame.bottom)
      ..lineTo(frame.left, frame.bottom - corner);

    canvas.drawPath(path, paint);

    final scanPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.5)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(frame.left + 12, frame.center.dy),
      Offset(frame.right - 12, frame.center.dy),
      scanPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerMotifPainter oldDelegate) => false;
}
