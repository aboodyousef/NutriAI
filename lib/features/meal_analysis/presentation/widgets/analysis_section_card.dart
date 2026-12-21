import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_icon_tile.dart';
import '../../../../shared/widgets/nutri_surface.dart';

/// Shared surface and header treatment for analysis result sections.
class AnalysisSectionCard extends StatelessWidget {
  const AnalysisSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final supportingText = subtitle;
    final trailingWidget = trailing;

    return NutriSurface(
      padding: const EdgeInsets.all(AppTheme.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              NutriIconTile(icon: icon, size: 38, iconSize: 17),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontSize: 15,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (supportingText != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        supportingText,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.4,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailingWidget != null) ...<Widget>[
                const SizedBox(width: AppTheme.spaceSm),
                trailingWidget,
              ],
            ],
          ),
          const SizedBox(height: AppTheme.spaceLg),
          child,
        ],
      ),
    );
  }
}
