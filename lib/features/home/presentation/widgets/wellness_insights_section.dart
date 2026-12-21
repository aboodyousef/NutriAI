import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_icon_tile.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import '../../../../shared/widgets/nutri_section_header.dart';
import '../../../../shared/widgets/nutri_surface.dart';

/// Static wellness guidance shown while personalized insights are unavailable.
class WellnessInsightsSection extends StatelessWidget {
  const WellnessInsightsSection({super.key});

  static const List<_InsightData> _insights = <_InsightData>[
    _InsightData(
      icon: Icons.restaurant_menu_rounded,
      title: 'Build a balanced plate',
      description:
          'Aim for colorful vegetables, a source of protein, and a whole '
          'grain at most meals.',
    ),
    _InsightData(
      icon: Icons.water_drop_rounded,
      title: 'Hydrate between meals',
      description:
          'Keep water nearby and sip regularly between tasks to stay '
          'refreshed.',
    ),
    _InsightData(
      icon: Icons.self_improvement_rounded,
      title: 'Slow down at mealtimes',
      description:
          'Pause before eating and notice hunger and fullness cues as you go.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const NutriSectionHeader(
          eyebrow: 'Guidance',
          title: 'Wellness insights',
          subtitle: 'General ideas to support your routine.',
          trailing: NutriPill(label: 'General', dense: true),
        ),
        const SizedBox(height: AppTheme.spaceMd),
        for (var index = 0; index < _insights.length; index++) ...<Widget>[
          _InsightRow(index: index, data: _insights[index]),
          if (index < _insights.length - 1)
            Divider(
              height: AppTheme.spaceXl,
              color: AppColors.border.withValues(alpha: 0.5),
            ),
        ],
        const SizedBox(height: AppTheme.spaceMd),
        const NutriSurface(
          tone: NutriSurfaceTone.muted,
          padding: EdgeInsets.all(AppTheme.spaceMd),
          radius: AppTheme.radiusLg,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.auto_awesome_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              SizedBox(width: AppTheme.spaceSm),
              Expanded(
                child: Text(
                  'General guidance. Personalized insights will appear after '
                  'AI meal analysis is connected.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.index, required this.data});

  final int index;
  final _InsightData data;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 34,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '0${index + 1}',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primary.withValues(alpha: 0.65),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
        NutriIconTile(icon: data.icon, size: 38, iconSize: 17),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                data.title,
                style: AppTextStyles.titleSmall.copyWith(
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                data.description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightData {
  const _InsightData({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}
