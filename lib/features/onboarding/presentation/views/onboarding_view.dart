import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_backdrop.dart';
import '../../../../shared/widgets/nutri_brand_mark.dart';
import '../controllers/onboarding_controller.dart';
import '../widgets/onboarding_companion_page.dart';
import '../widgets/onboarding_hero_image.dart';
import '../widgets/onboarding_page_content.dart';
import '../widgets/onboarding_smart_nutrition_page.dart';

/// Premium three-page onboarding experience for NutriAI.
class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  static const List<Widget> _pages = <Widget>[
    OnboardingSmartNutritionPage(),
    OnboardingPageContent(
      eyebrow: 'FOOD, IN CONTEXT',
      title: 'Make meals clearer',
      description:
          'Capture a meal, review its details, and keep your food journal in '
          'one calm place.',
      image: OnboardingAssetImage('assets/images/welcome_chicken_bowl.png'),
      imageSemanticsLabel:
          'Colorful bowl of fresh vegetables, grains, and eggs',
      showScanOverlay: true,
    ),
    OnboardingCompanionPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: NutriBackdrop(
        showTexture: false,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth >= 600
                  ? AppTheme.spaceXxl
                  : AppTheme.spaceXl;

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Column(
                      children: <Widget>[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Obx(() {
                            final isLastPage = controller.isLastPage;

                            return _BrandHeader(
                              onSkip: isLastPage ? null : controller.skip,
                            );
                          }),
                        ),
                        Expanded(
                          child: PageView(
                            controller: controller.pageController,
                            onPageChanged: controller.onPageChanged,
                            children: _pages,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spaceLg),
                        _OnboardingControls(controller: controller),
                        const SizedBox(height: AppTheme.spaceLg),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({this.onSkip});

  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final skipAction = onSkip;

    return Padding(
      padding: const EdgeInsets.only(
        top: AppTheme.spaceSm,
        bottom: AppTheme.spaceMd,
      ),
      child: Row(
        children: <Widget>[
          const NutriBrandMark(size: 40),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const NutriWordmark(fontSize: 18),
                const SizedBox(height: 3),
                Text(
                  'PERSONAL NUTRITION INTELLIGENCE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.15,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.spaceSm),
          SizedBox(
            width: 48,
            height: 44,
            child: skipAction == null
                ? null
                : TextButton(
                    onPressed: skipAction,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      overlayColor: AppColors.primary.withValues(alpha: 0.06),
                      minimumSize: const Size(48, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceSm,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      textStyle: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: const Text('Skip'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingControls extends StatelessWidget {
  const _OnboardingControls({required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Obx(() {
          final isLastPage = controller.isLastPage;

          return Row(
            children: <Widget>[
              _PageIndicator(currentIndex: controller.currentPage.value),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: isLastPage
                    ? () {
                        controller.completeOnboarding();
                      }
                    : controller.nextPage,
                icon: Icon(
                  isLastPage
                      ? Icons.arrow_forward_rounded
                      : Icons.arrow_forward_rounded,
                  size: 18,
                ),
                label: Text(isLastPage ? 'Get Started' : 'Next'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceXl,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.currentIndex});

  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${currentIndex + 1} of ${OnboardingController.pageCount}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(OnboardingController.pageCount, (
          index,
        ) {
          final isActive = index == currentIndex;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: isActive ? 30 : 7,
            height: 6,
            margin: const EdgeInsets.only(right: AppTheme.spaceSm),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.primary
                  : AppColors.textSecondary.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            ),
          );
        }),
      ),
    );
  }
}
