import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_icon_tile.dart';
import 'onboarding_hero_image.dart';

/// Page three of onboarding: a calmer, editorial introduction to the personal
/// wellness companion.
class OnboardingCompanionPage extends StatelessWidget {
  const OnboardingCompanionPage({super.key});

  static const String _wellnessImagePath = 'assets/images/welcome_oatmeal.png';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 340;

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.only(
            top: compact ? AppTheme.spaceSm : AppTheme.spaceMd,
            bottom: AppTheme.spaceLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _SectionLabel(text: 'Wellness, personalized'),
              const SizedBox(height: 10),
              Semantics(
                header: true,
                child: Text(
                  'Your Wellness Companion',
                  style: AppTextStyles.displaySmall.copyWith(
                    fontSize: compact ? 30 : 35,
                    height: 1.04,
                    letterSpacing: -0.9,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                'Build balanced habits with a personal assistant designed to '
                'support your everyday wellness.',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                  fontSize: 15,
                ),
              ),
              SizedBox(height: compact ? AppTheme.spaceLg : AppTheme.spaceXl),
              SizedBox(
                height: compact ? 120 : 168,
                child: const OnboardingHeroImage(
                  image: OnboardingAssetImage(_wellnessImagePath),
                  semanticLabel:
                      'A colorful bowl of oatmeal with fruit and berries',
                ),
              ),
              SizedBox(height: compact ? AppTheme.spaceMd : AppTheme.spaceLg),
              const _BenefitRow(
                icon: Icons.tune_rounded,
                title: 'Built around your context',
                description:
                    'Preferences shape the guidance you see, without '
                    'inventing personal data.',
              ),
              const SizedBox(height: AppTheme.spaceMd),
              const _BenefitRow(
                icon: Icons.shield_outlined,
                title: 'Private by design',
                description:
                    'Your preferences stay with your account. AI sharing is '
                    'not enabled in this build.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        NutriIconTile(icon: icon, size: 38, iconSize: 17),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: AppTextStyles.titleSmall.copyWith(
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 24,
          height: 2,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            text.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.eyebrow.copyWith(
              fontSize: 9.5,
              letterSpacing: 1.7,
            ),
          ),
        ),
      ],
    );
  }
}
