import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_text_styles.dart';
import '../../shared/theme/app_theme.dart';

/// Editorial section heading shared by the redesigned screens.
class NutriSectionHeader extends StatelessWidget {
  const NutriSectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final supportingText = subtitle;
    final trailingWidget = trailing;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (eyebrow != null) ...<Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 18,
                      height: 2,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceSm),
                    Flexible(
                      child: Text(
                        eyebrow!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.eyebrow,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spaceSm),
              ],
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.titleLarge.copyWith(
                    fontSize: 21,
                    height: 1.2,
                    letterSpacing: -0.35,
                  ),
                ),
              ),
              if (supportingText != null) ...<Widget>[
                const SizedBox(height: AppTheme.spaceXs),
                Text(
                  supportingText,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailingWidget != null) ...<Widget>[
          const SizedBox(width: AppTheme.spaceMd),
          trailingWidget,
        ],
      ],
    );
  }
}
