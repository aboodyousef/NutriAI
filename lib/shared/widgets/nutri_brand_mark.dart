import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';

/// The NutriAI "living signal" mark: two leaves rising from a plate-shaped
/// baseline, with a small spark for useful, human-centered intelligence.
///
/// It is painted in Flutter for crisp sizing and mirrored by the SVG and
/// Android vector assets under `assets/branding` and `android/app/src/main`.
class NutriBrandMark extends StatelessWidget {
  const NutriBrandMark({super.key, this.size = 48, this.showContainer = true});

  final double size;
  final bool showContainer;

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(inverse: showContainer),
        isComplex: false,
        willChange: false,
      ),
    );

    if (!showContainer) {
      return Semantics(
        image: true,
        label: 'NutriAI mark',
        child: ExcludeSemantics(child: RepaintBoundary(child: mark)),
      );
    }

    return Semantics(
      image: true,
      label: 'NutriAI mark',
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.14),
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.circular(size * 0.29),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.forest.withValues(alpha: 0.14),
                  blurRadius: size * 0.36,
                  offset: Offset(0, size * 0.1),
                ),
              ],
            ),
            child: mark,
          ),
        ),
      ),
    );
  }
}

/// A compact typographic lockup used wherever the brand appears without a
/// large hero treatment.
class NutriWordmark extends StatelessWidget {
  const NutriWordmark({
    super.key,
    this.fontSize = 19,
    this.color = AppColors.textPrimary,
    this.textAlign = TextAlign.start,
  });

  final double fontSize;
  final Color color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'NutriAI',
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            children: <InlineSpan>[
              TextSpan(
                text: 'Nutri',
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: 'AI',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          textAlign: textAlign,
          style: TextStyle(
            fontSize: fontSize,
            height: 1,
            letterSpacing: -fontSize * 0.055,
          ),
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.inverse});

  final bool inverse;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final width = size.width;
    final height = size.height;
    final leafColor = inverse ? AppColors.accent : AppColors.primary;
    final secondLeafColor = inverse ? AppColors.mint : AppColors.success;
    final detailColor = inverse ? AppColors.forest : AppColors.surface;
    final platePaint = Paint()
      ..color = leafColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.052
      ..strokeCap = StrokeCap.round;

    final leftLeaf = Path()
      ..moveTo(width * 0.49, height * 0.62)
      ..cubicTo(
        width * 0.30,
        height * 0.62,
        width * 0.18,
        height * 0.49,
        width * 0.19,
        height * 0.29,
      )
      ..cubicTo(
        width * 0.37,
        height * 0.30,
        width * 0.49,
        height * 0.40,
        width * 0.53,
        height * 0.57,
      )
      ..close();
    final rightLeaf = Path()
      ..moveTo(width * 0.49, height * 0.62)
      ..cubicTo(
        width * 0.49,
        height * 0.42,
        width * 0.62,
        height * 0.29,
        width * 0.81,
        height * 0.25,
      )
      ..cubicTo(
        width * 0.82,
        height * 0.45,
        width * 0.70,
        height * 0.60,
        width * 0.49,
        height * 0.62,
      )
      ..close();
    canvas.drawPath(leftLeaf, Paint()..color = leafColor);
    canvas.drawPath(rightLeaf, Paint()..color = secondLeafColor);

    final veins = Paint()
      ..color = detailColor.withValues(alpha: inverse ? 0.64 : 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.026
      ..strokeCap = StrokeCap.round;
    final veinPath = Path()
      ..moveTo(width * 0.50, height * 0.59)
      ..cubicTo(
        width * 0.42,
        height * 0.48,
        width * 0.34,
        height * 0.39,
        width * 0.25,
        height * 0.34,
      )
      ..moveTo(width * 0.51, height * 0.58)
      ..cubicTo(
        width * 0.59,
        height * 0.46,
        width * 0.68,
        height * 0.36,
        width * 0.76,
        height * 0.31,
      )
      ..moveTo(width * 0.50, height * 0.54)
      ..lineTo(width * 0.50, height * 0.76);
    canvas.drawPath(veinPath, veins);

    final plate = Path()
      ..moveTo(width * 0.25, height * 0.68)
      ..cubicTo(
        width * 0.30,
        height * 0.78,
        width * 0.39,
        height * 0.83,
        width * 0.50,
        height * 0.83,
      )
      ..cubicTo(
        width * 0.61,
        height * 0.83,
        width * 0.70,
        height * 0.78,
        width * 0.75,
        height * 0.68,
      );
    canvas.drawPath(plate, platePaint);

    final sparkCenter = Offset(width * 0.80, height * 0.17);
    final sparkPaint = Paint()
      ..color = inverse ? AppColors.onPrimary : AppColors.accent
      ..strokeWidth = width * 0.035
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(sparkCenter.dx, sparkCenter.dy - height * 0.065),
      Offset(sparkCenter.dx, sparkCenter.dy + height * 0.065),
      sparkPaint,
    );
    canvas.drawLine(
      Offset(sparkCenter.dx - width * 0.065, sparkCenter.dy),
      Offset(sparkCenter.dx + width * 0.065, sparkCenter.dy),
      sparkPaint,
    );
    canvas.drawCircle(sparkCenter, width * 0.025, sparkPaint);
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) =>
      oldDelegate.inverse != inverse;
}
