import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';

/// Reusable icon container used across feature cards and empty states.
class NutriIconTile extends StatelessWidget {
  const NutriIconTile({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize,
    this.color = AppColors.primary,
    this.filled = false,
  });

  final IconData icon;
  final double size;
  final double? iconSize;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(
          color: filled
              ? color.withValues(alpha: 0.9)
              : color.withValues(alpha: 0.22),
        ),
      ),
      child: Icon(
        icon,
        color: filled ? AppColors.onPrimary : color,
        size: iconSize ?? size * 0.46,
      ),
    );
  }
}
