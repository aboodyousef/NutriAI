import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import 'onboarding_hero_image.dart';

/// Page two of onboarding: a scan-led story about understanding a meal.
class OnboardingPageContent extends StatelessWidget {
  const OnboardingPageContent({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.image,
    required this.imageSemanticsLabel,
    this.badge,
    this.showScanOverlay = false,
  });

  final String eyebrow;
  final String title;
  final String description;
  final OnboardingImageSource image;
  final String imageSemanticsLabel;
  final OnboardingBadgeData? badge;
  final bool showScanOverlay;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 340;
        final titleSize = compact ? 30.0 : 35.0;

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.only(
            top: compact ? AppTheme.spaceSm : AppTheme.spaceMd,
            bottom: AppTheme.spaceLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AspectRatio(
                aspectRatio: compact ? 1.55 : 1.3,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    OnboardingHeroImage(
                      image: image,
                      semanticLabel: imageSemanticsLabel,
                      showScanOverlay: showScanOverlay,
                    ),
                    Positioned(
                      left: AppTheme.spaceMd,
                      right: AppTheme.spaceMd,
                      bottom: AppTheme.spaceMd,
                      child: const _AnalysisPreviewStrip(),
                    ),
                  ],
                ),
              ),
              SizedBox(height: compact ? AppTheme.spaceLg : AppTheme.spaceXl),
              _SectionLabel(text: eyebrow),
              const SizedBox(height: 10),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.displaySmall.copyWith(
                    fontSize: titleSize,
                    height: 1.04,
                    letterSpacing: -0.9,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                description,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                  letterSpacing: 0.05,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnalysisPreviewStrip extends StatelessWidget {
  const _AnalysisPreviewStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceSm),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: AppColors.textPrimary.withValues(alpha: 0.12),
        ),
      ),
      child: const Row(
        children: <Widget>[
          Expanded(
            child: _PreviewSignal(
              icon: Icons.restaurant_menu_rounded,
              label: 'Food ID',
            ),
          ),
          _PreviewDivider(),
          Expanded(
            child: _PreviewSignal(
              icon: Icons.straighten_rounded,
              label: 'Portion',
            ),
          ),
          _PreviewDivider(),
          Expanded(
            child: _PreviewSignal(
              icon: Icons.insights_rounded,
              label: 'Insights',
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewSignal extends StatelessWidget {
  const _PreviewSignal({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textPrimary,
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

class _PreviewDivider extends StatelessWidget {
  const _PreviewDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      color: AppColors.border.withValues(alpha: 0.75),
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
