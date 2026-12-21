import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_empty_state.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import '../controllers/meal_analysis_controller.dart';
import '../models/meal_analysis_item.dart';
import '../widgets/analysis_status_panel.dart';
import '../widgets/detected_foods_section.dart';
import '../widgets/food_match_dialog.dart';
import '../widgets/ingredients_section.dart';
import '../widgets/macronutrient_breakdown_section.dart';
import '../widgets/meal_item_editor_dialog.dart';
import '../widgets/meal_photo_card.dart';
import '../widgets/meal_review_section.dart';
import '../widgets/nutrition_overview_section.dart';
import '../widgets/save_meal_action_bar.dart';

/// Meal Analysis Results screen.
///
/// Shows the photo acquired by the Scanner, the AI recognition result, the
/// reference match, and calculated nutrition. Saving is available only after
/// the user reviews and confirms analyzed items, or without nutrition when the
/// analysis pipeline is unavailable.
class MealAnalysisView extends GetView<MealAnalysisController> {
  const MealAnalysisView({super.key});

  static const SystemUiOverlayStyle _overlayStyle = SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.surface,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: AppColors.transparent,
  );

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = MediaQuery.sizeOf(context).width >= 600
        ? AppTheme.spaceXxl
        : AppTheme.spaceXl;

    return Obx(() {
      return PopScope<void>(
        canPop: controller.canLeave,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            controller.blockNavigationWhileSaving();
          }
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: _overlayStyle,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: Obx(() {
              final image = controller.mealImage.value;
              final analysis = controller.analysis.value;
              final matchNotice = controller.matchNotice.value;

              if (image == null) {
                return _MissingMealPhoto(onBack: controller.backToScanner);
              }

              return CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: <Widget>[
                  SliverAppBar(
                    expandedHeight: (MediaQuery.sizeOf(context).height * 0.42)
                        .clamp(280.0, 430.0)
                        .toDouble(),
                    pinned: true,
                    stretch: true,
                    backgroundColor: AppColors.background,
                    surfaceTintColor: AppColors.transparent,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    title: const Text('Meal Analysis'),
                    leading: Padding(
                      padding: const EdgeInsets.only(left: AppTheme.spaceSm),
                      child: _OverlayIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back to Scanner',
                        onPressed: controller.backToScanner,
                      ),
                    ),
                    actions: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(right: AppTheme.spaceSm),
                        child: _OverlayIconButton(
                          icon: Icons.home_outlined,
                          tooltip: 'Home',
                          onPressed: controller.cancelAnalysis,
                        ),
                      ),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      collapseMode: CollapseMode.parallax,
                      stretchModes: const <StretchMode>[
                        StretchMode.zoomBackground,
                        StretchMode.fadeTitle,
                      ],
                      background: MealPhotoCard(image: image),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppTheme.spaceLg,
                      horizontalPadding,
                      AppTheme.spaceXxl,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              AnalysisStatusPanel(
                                hasPhoto: true,
                                hasAnalysis: analysis != null,
                                isProcessing: controller.isProcessing,
                                isConfirmed: controller.hasConfirmed.value,
                                errorMessage: controller.analysisError.value,
                              ),
                              if (matchNotice != null) ...<Widget>[
                                const SizedBox(height: AppTheme.spaceMd),
                                _PipelineNotice(message: matchNotice),
                              ],
                              const SizedBox(height: AppTheme.spaceLg),
                              NutritionOverviewSection(
                                nutrition: analysis?.nutrition,
                              ),
                              const SizedBox(height: AppTheme.spaceLg),
                              MacronutrientBreakdownSection(
                                nutrition: analysis?.nutrition,
                              ),
                              const SizedBox(height: AppTheme.spaceLg),
                              DetectedFoodsSection(
                                foods:
                                    analysis?.detectedFoods ?? const <String>[],
                              ),
                              const SizedBox(height: AppTheme.spaceLg),
                              IngredientsSection(
                                ingredients:
                                    analysis?.ingredients ??
                                    controller.ingredients.toList(
                                      growable: false,
                                    ),
                              ),
                              const SizedBox(height: AppTheme.spaceLg),
                              MealReviewSection(
                                items: controller.items.toList(growable: false),
                                isConfirmed: controller.hasConfirmed.value,
                                isMatching: controller.isMatching.value,
                                onEdit: (index) =>
                                    unawaited(_editItem(context, index)),
                                onFindMatch: (index) =>
                                    unawaited(_findMatch(context, index)),
                                onClearMatch: controller.clearFoodMatch,
                                onRemove: controller.removeItem,
                                onAddItem: () => unawaited(_addItem(context)),
                                onToggleConfirmed: controller.setConfirmed,
                              ),
                              const SizedBox(height: AppTheme.spaceLg),
                              const _AnalysisDisclaimer(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
            bottomNavigationBar: Obx(() {
              if (controller.mealImage.value == null) {
                return const SizedBox.shrink();
              }

              final saved = controller.savedMeal.value != null;
              final confirmed = controller.hasConfirmed.value;
              final hasItems = controller.items.isNotEmpty;
              final error = controller.saveError.value;
              final notice = controller.matchNotice.value;
              final analyzing = controller.isProcessing;

              final actionLabel = hasItems
                  ? confirmed
                        ? 'Save Confirmed Meal'
                        : 'Confirm details to save'
                  : 'Save Without Nutrition';
              final note = saved
                  ? confirmed
                        ? 'Saved with nutrition estimated from USDA reference data.'
                        : 'Saved as a pending record without nutrition values.'
                  : analyzing
                  ? 'Validating, uploading, identifying foods, and matching USDA records...'
                  : error ??
                        notice ??
                        (hasItems
                            ? confirmed
                                  ? 'Nutrition is an estimate from USDA reference data, not a laboratory measurement.'
                                  : 'Review and confirm the identified foods and portions before saving.'
                            : controller.isAnalysisUnavailable
                            ? 'No nutrition analysis is available. You can still save the photo without nutrition.'
                            : null);

              return SaveMealActionBar(
                onSave: controller.saveMeal,
                isSaving: controller.isSaving.value,
                isSaved: saved,
                canSave: controller.canSave,
                actionLabel: actionLabel,
                note: note,
              );
            }),
          ),
        ),
      );
    });
  }

  Future<void> _editItem(BuildContext context, int index) async {
    final items = controller.items;
    if (index < 0 || index >= items.length) {
      return;
    }

    final result = await showMealItemEditorDialog(context, item: items[index]);
    if (result == null) {
      return;
    }

    controller.updateItemDetails(
      index,
      name: result.name,
      quantity: result.quantity,
      unit: result.unit,
      gramsOverride: result.grams,
      clearGramsOverride: result.grams == null,
    );
  }

  Future<void> _addItem(BuildContext context) async {
    final result = await showMealItemEditorDialog(
      context,
      item: const MealAnalysisItem(id: -1, name: ''),
      isNew: true,
    );
    if (result == null) {
      return;
    }

    controller.addManualItem(
      name: result.name,
      quantity: result.quantity,
      unit: result.unit,
      gramsOverride: result.grams,
    );
  }

  Future<void> _findMatch(BuildContext context, int index) async {
    final items = controller.items;
    if (index < 0 || index >= items.length) {
      return;
    }

    final item = items[index];
    final selected = await showFoodMatchDialog(
      context,
      initialQuery: item.displayName,
      search: controller.searchFoodMatches,
    );
    if (selected == null) {
      return;
    }

    await controller.selectFoodMatch(index, selected);
  }
}

class _PipelineNotice extends StatelessWidget {
  const _PipelineNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
                fontSize: 10.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.background.withValues(alpha: 0.62),
          foregroundColor: AppColors.textPrimary,
          side: BorderSide(
            color: AppColors.textPrimary.withValues(alpha: 0.14),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
        ),
        icon: Icon(icon, size: 20),
      ),
    );
  }
}

class _AnalysisDisclaimer extends StatelessWidget {
  const _AnalysisDisclaimer();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const NutriPill(label: 'Estimated', dense: true),
        const SizedBox(width: AppTheme.spaceSm),
        Expanded(
          child: Text(
            'Nutrition is calculated from USDA FoodData Central reference '
            'records and the portions you confirm. It is an estimate, not a '
            'laboratory measurement, and missing reference values stay '
            'unavailable.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary.withValues(alpha: 0.82),
              height: 1.45,
              fontSize: 10.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _MissingMealPhoto extends StatelessWidget {
  const _MissingMealPhoto({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spaceXl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton(
                        onPressed: onBack,
                        tooltip: 'Back to Scanner',
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.textPrimary,
                          side: BorderSide(
                            color: AppColors.border.withValues(alpha: 0.8),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMd,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded, size: 20),
                      ),
                    ),
                    const Spacer(),
                    const NutriPill(label: 'No photo', dense: true),
                  ],
                ),
                const SizedBox(height: AppTheme.spaceXl),
                NutriEmptyState(
                  icon: Icons.image_not_supported_outlined,
                  title: 'Meal photo unavailable',
                  message:
                      'Return to the scanner to capture or choose a meal '
                      'photo.',
                  badge: 'Analysis paused',
                  action: OutlinedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to Scanner'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
