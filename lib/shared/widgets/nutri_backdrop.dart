import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';

/// Mineral canvas with a low-contrast botanical glow and a quiet lime signal.
class NutriBackdrop extends StatelessWidget {
  const NutriBackdrop({
    super.key,
    required this.child,
    this.showTexture = true,
  });

  final Widget child;
  final bool showTexture;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.background),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (showTexture)
            const IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _PaperWashPainter()),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _PaperWashPainter extends CustomPainter {
  const _PaperWashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final rect = Offset.zero & size;
    final wash = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.95, -0.9),
        radius: 1.12,
        colors: <Color>[Color(0xFFDDEBE1), Color(0x00DDEBE1)],
      ).createShader(rect);
    canvas.drawRect(rect, wash);

    final signal = Paint()
      ..shader = RadialGradient(
        center: Alignment(-0.95, 0.9),
        radius: 0.78,
        colors: <Color>[
          AppColors.accent.withValues(alpha: 0.095),
          AppColors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, signal);
  }

  @override
  bool shouldRepaint(covariant _PaperWashPainter oldDelegate) => false;
}
