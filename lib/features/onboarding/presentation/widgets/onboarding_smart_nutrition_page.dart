import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import 'onboarding_hero_image.dart';

/// Page one of onboarding: an immersive food-led introduction to NutriAI.
class OnboardingSmartNutritionPage extends StatelessWidget {
  const OnboardingSmartNutritionPage({super.key});

  /// Local hero photograph used by the first onboarding screen.
  static const String heroAssetPath = 'assets/images/welcome_food_bowl.png';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 340;
        final heroHeight = constraints.maxHeight.clamp(230.0, 540.0).toDouble();

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: SizedBox(
            height: heroHeight,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                const OnboardingHeroImage(
                  image: OnboardingAssetImage(heroAssetPath),
                  semanticLabel:
                      'Fresh salad with avocado, pomegranate, spinach, and '
                      'sesame seeds',
                  showScanOverlay: true,
                ),
                Positioned(
                  top: AppTheme.spaceMd,
                  left: AppTheme.spaceMd,
                  child: const NutriPill(
                    label: 'AI vision',
                    icon: Icons.center_focus_strong_rounded,
                    tone: NutriPillTone.lime,
                    dense: true,
                  ),
                ),
                Positioned(
                  left: AppTheme.spaceXl,
                  right: AppTheme.spaceXl,
                  bottom: compact ? AppTheme.spaceLg : AppTheme.spaceXl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'SMART NUTRITION',
                        style: AppTextStyles.eyebrow.copyWith(
                          color: AppColors.primary,
                          fontSize: 9.5,
                          letterSpacing: 1.8,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceSm),
                      Text(
                        'Eat Smarter',
                        style: AppTextStyles.displaySmall.copyWith(
                          fontSize: compact ? 30 : 38,
                          height: 1.02,
                          letterSpacing: -1.1,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceSm),
                      Text(
                        'A simple way to notice what is on your plate and build a more '
                        'thoughtful food journal.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.92),
                          height: 1.5,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
