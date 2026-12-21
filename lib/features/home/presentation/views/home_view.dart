import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_backdrop.dart';
import 'package:nutriai/shared/widgets/nutri_bottom_navigation.dart';
import 'package:nutriai/shared/widgets/nutri_reveal.dart';

import '../controllers/home_controller.dart';
import '../widgets/ai_scanner_card.dart';
import '../widgets/daily_wellness_overview.dart';
import '../widgets/home_header.dart';
import '../widgets/today_meals_section.dart';
import '../widgets/wellness_insights_section.dart';

/// Premium Home dashboard for NutriAI.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  static const SystemUiOverlayStyle _overlayStyle = SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: NutriBackdrop(
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 360;
                final horizontal = compact
                    ? AppTheme.spaceLg
                    : AppTheme.spaceXl;

                return RefreshIndicator(
                  onRefresh: controller.refresh,
                  color: AppColors.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppTheme.maxContentWidth,
                        ),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            AppTheme.spaceXl,
                            horizontal,
                            124,
                          ),
                          child: Obx(() {
                            final summary = controller.dailySummary;
                            final meals = controller.todayMeals.toList();

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                NutriReveal(
                                  child: HomeHeader(
                                    greeting: controller.greeting,
                                    name: controller.displayName,
                                    avatarInitial: controller.avatarInitial,
                                    email: controller.email,
                                    onProfileTap: () =>
                                        controller.selectDestination(4),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                NutriReveal(
                                  delay: const Duration(milliseconds: 40),
                                  child: AiScannerCard(
                                    onScan: controller.scanMeal,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                NutriReveal(
                                  delay: const Duration(milliseconds: 80),
                                  child: DailyWellnessOverview(
                                    summary: summary,
                                    isLoading: controller.isLoadingMeals.value,
                                    errorMessage: controller.mealError.value,
                                    onRetry: controller.refresh,
                                    targets: controller.dailyTargets,
                                    remaining: controller.dailyRemaining,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                NutriReveal(
                                  delay: const Duration(milliseconds: 120),
                                  child: TodayMealsSection(
                                    slots: HomeController.mealSlots,
                                    meals: meals,
                                    isLoading: controller.isLoadingMeals.value,
                                    onAddMeal: controller.addMeal,
                                    onViewMealHistory: () =>
                                        controller.selectDestination(1),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                const NutriReveal(
                                  delay: Duration(milliseconds: 160),
                                  child: WellnessInsightsSection(),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        bottomNavigationBar: Obx(() {
          return NutriBottomNavigation(
            selectedIndex: controller.selectedDestination.value,
            onDestinationSelected: controller.selectDestination,
          );
        }),
      ),
    );
  }
}
