import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';

/// Low-cost animated placeholder for data that is genuinely still loading.
class NutriSkeleton extends StatefulWidget {
  const NutriSkeleton({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<NutriSkeleton> createState() => _NutriSkeletonState();
}

class _NutriSkeletonState extends State<NutriSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
    upperBound: 0.9,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.surfaceTertiary,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}
