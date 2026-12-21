import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/widgets/nutri_backdrop.dart';
import 'package:nutriai/shared/widgets/nutri_bottom_navigation.dart';
import 'package:nutriai/shared/widgets/nutri_reveal.dart';

import '../controllers/meal_history_controller.dart';
import '../widgets/daily_summary_card.dart';
import '../widgets/meal_history_date_selector.dart';
import '../widgets/meal_history_header.dart';
import '../widgets/meal_timeline_section.dart';

/// Meal History screen for NutriAI.
///
/// The screen presents the selected day honestly: real meals are grouped by
/// breakfast, lunch, dinner, and snacks, while an empty day produces a clear
/// empty state with a path into the Scanner.
class MealHistoryView extends GetView<MealHistoryController> {
  const MealHistoryView({super.key});

  static const SystemUiOverlayStyle _overlayStyle = SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.background,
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
                            AppTheme.spaceXxl,
                          ),
                          child: Obx(() {
                            final meals = controller.meals.toList();
                            final isLoading = controller.isLoading.value;
                            final errorMessage = controller.errorMessage.value;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                NutriReveal(
                                  child: MealHistoryHeader(
                                    onBack: () =>
                                        Get.offNamed<void>(AppRoutes.home),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                NutriReveal(
                                  delay: const Duration(milliseconds: 45),
                                  child: MealHistoryDateSelector(
                                    title: controller.selectedDateLabel,
                                    subtitle: controller.selectedDateSubLabel,
                                    isToday: controller.isToday,
                                    onPreviousDay: () =>
                                        controller.shiftDay(-1),
                                    onNextDay: controller.canGoForward
                                        ? () => controller.shiftDay(1)
                                        : null,
                                    onPickDate: controller.pickDate,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                NutriReveal(
                                  delay: const Duration(milliseconds: 90),
                                  child: DailySummaryCard(
                                    isLoading: isLoading,
                                    summary: controller.dailySummary,
                                    note: controller.summaryNote,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceXl),
                                NutriReveal(
                                  delay: const Duration(milliseconds: 135),
                                  child: MealTimelineSection(
                                    isLoading: isLoading,
                                    errorMessage: errorMessage,
                                    meals: meals,
                                    onScanMeal: controller.openScanner,
                                    onMealTap: controller.openMealDetails,
                                    onRetry: controller.refresh,
                                    isLoadingMore:
                                        controller.isLoadingMore.value,
                                    hasMoreMeals: controller.hasMoreMeals.value,
                                    onLoadMore: controller.loadMoreMeals,
                                  ),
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
        bottomNavigationBar: const NutriBottomNavigation(selectedIndex: 1),
      ),
    );
  }
}
