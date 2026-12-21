import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';

/// Card wrapper for the Profile & Personalization sections.
class ProfileSectionCard extends StatelessWidget {
  const ProfileSectionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.icon = Icons.tune_rounded,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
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
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                        fontSize: 10.5,
                      ),
                    ),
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
