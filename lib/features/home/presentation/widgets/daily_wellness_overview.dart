import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';
import 'package:nutriai/shared/widgets/nutri_skeleton.dart';
import 'package:nutriai/features/home/domain/entities/daily_nutrition_remaining.dart';
import 'package:nutriai/features/meal_history/domain/entities/daily_nutrition_summary.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';

import 'package:nutriai/shared/widgets/nutri_section_header.dart';

/// Daily summary card for the Home dashboard.
///
/// The card shows real meal counts and, when complete nutrition data exists,
/// real nutrition totals. It never fabricates values for pending or empty days.
class DailyWellnessOverview extends StatelessWidget {
  const DailyWellnessOverview({
    super.key,
    required this.summary,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    this.targets = const DailyNutritionTargets(),
    this.remaining = const DailyNutritionRemaining(),
  });

  final DailyNutritionSummary summary;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final DailyNutritionTargets targets;
  final DailyNutritionRemaining remaining;

  @override
  Widget build(BuildContext context) {
    final error = errorMessage;
    final hasData = summary.mealCount > 0;
    final complete = summary.hasCompleteNutrition;

    final trailing = error != null
        ? const NutriPill(
            label: 'Unavailable',
            icon: Icons.cloud_off_rounded,
            dense: true,
          )
        : isLoading
        ? const NutriPill(label: 'Loading', dense: true)
        : NutriPill(
            label: hasData ? '${summary.mealCount} meals' : 'No data',
            tone: hasData ? NutriPillTone.lime : NutriPillTone.neutral,
            dense: true,
          );

    final title = error != null
        ? 'Today\'s meals are unavailable'
        : isLoading
        ? 'Loading today\'s meals'
        : !hasData
        ? 'Start with one meal'
        : complete
        ? 'Today\'s nutrition'
        : 'Meals logged, analysis pending';

    final subtitle =
        error ??
        (isLoading
            ? 'Fetching your saved meals for today.'
            : !hasData
            ? 'Scan a meal to begin building today\'s record.'
            : complete
            ? 'Calories and macros are based on meals with complete nutrition data.'
            : 'Nutrition totals will appear when every logged meal has complete values.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NutriSectionHeader(
          eyebrow: 'Today',
          title: 'Your daily rhythm',
          subtitle: 'A clear view of what you have logged.',
          trailing: trailing,
        ),
        const SizedBox(height: AppTheme.spaceMd),
        NutriSurface(
          tone: NutriSurfaceTone.accent,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppColors.forest, AppColors.primary],
          ),
          borderColor: AppColors.primary.withValues(alpha: 0.22),
          padding: const EdgeInsets.all(AppTheme.spaceXl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: AppTextStyles.titleLarge.copyWith(
                            color: AppColors.onPrimary,
                            fontSize: 22,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spaceSm),
                        Text(
                          subtitle,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.onPrimary.withValues(alpha: 0.76),
                            height: 1.5,
                            fontSize: 12,
                          ),
                        ),
                        if (error != null) ...<Widget>[
                          const SizedBox(height: AppTheme.spaceMd),
                          TextButton.icon(
                            onPressed: onRetry,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Try again'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.accent,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceMd),
                  _DayDial(
                    label: isLoading
                        ? '—'
                        : summary.totalCalories == null
                        ? '${summary.mealCount}'
                        : '${summary.totalCalories}',
                    caption: summary.totalCalories == null ? 'meals' : 'kcal',
                    progress: _targetProgress(
                      summary.totalCalories?.toDouble(),
                      targets.calories?.toDouble(),
                    ),
                    isDark: true,
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceXl),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        _SummaryMetric(
                          label: 'Energy',
                          value: summary.totalCalories == null
                              ? '—'
                              : '${summary.totalCalories}',
                          note: summary.totalCalories == null
                              ? 'Pending'
                              : 'kcal total',
                          accent: AppColors.warning,
                          icon: Icons.local_fire_department_rounded,
                          isLoading: isLoading,
                          isDark: true,
                          progress: _targetProgress(
                            summary.totalCalories?.toDouble(),
                            targets.calories?.toDouble(),
                          ),
                        ),
                        const SizedBox(height: AppTheme.spaceSm),
                        _SummaryMetric(
                          label: 'Carbohydrates',
                          value: summary.totalCarbohydrateGrams == null
                              ? '—'
                              : '${_formatGrams(summary.totalCarbohydrateGrams!)} g',
                          note: summary.totalCarbohydrateGrams == null
                              ? 'Pending'
                              : 'Total',
                          accent: AppColors.carbohydrate,
                          icon: Icons.grain_rounded,
                          isLoading: isLoading,
                          isDark: true,
                          progress: _targetProgress(
                            summary.totalCarbohydrateGrams,
                            targets.carbohydrateGrams,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceSm),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        _SummaryMetric(
                          label: 'Protein',
                          value: summary.totalProteinGrams == null
                              ? '—'
                              : '${_formatGrams(summary.totalProteinGrams!)} g',
                          note: summary.totalProteinGrams == null
                              ? 'Pending'
                              : 'Total',
                          accent: AppColors.protein,
                          icon: Icons.fitness_center_rounded,
                          isLoading: isLoading,
                          isDark: true,
                          progress: _targetProgress(
                            summary.totalProteinGrams,
                            targets.proteinGrams,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spaceSm),
                        _SummaryMetric(
                          label: 'Fat',
                          value: summary.totalFatGrams == null
                              ? '—'
                              : '${_formatGrams(summary.totalFatGrams!)} g',
                          note: summary.totalFatGrams == null
                              ? 'Pending'
                              : 'Total',
                          accent: AppColors.fat,
                          icon: Icons.opacity_rounded,
                          isLoading: isLoading,
                          isDark: true,
                          progress: _targetProgress(
                            summary.totalFatGrams,
                            targets.fatGrams,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceLg),
              _RemainingTargets(
                targets: targets,
                remaining: remaining,
                isLoading: isLoading,
                isUnavailable: error != null,
                isDark: true,
              ),
              const SizedBox(height: AppTheme.spaceLg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: Color(0xBFFFFEFC),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Meal history and totals are based on meals saved to your account. Nutrition values appear only when analysis is complete.',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 10.5,
                        height: 1.45,
                        color: AppColors.onPrimary.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _formatGrams(double value) {
    final rounded = value.roundToDouble();
    return rounded == value
        ? rounded.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  static double? _targetProgress(double? value, double? target) {
    if (value == null || target == null || target <= 0) {
      return null;
    }
    return (value / target).clamp(0.0, 1.0).toDouble();
  }
}

class _RemainingTargets extends StatelessWidget {
  const _RemainingTargets({
    required this.targets,
    required this.remaining,
    required this.isLoading,
    required this.isUnavailable,
    this.isDark = false,
  });

  final DailyNutritionTargets targets;
  final DailyNutritionRemaining remaining;
  final bool isLoading;
  final bool isUnavailable;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final String? message;
    if (isUnavailable) {
      message = 'Remaining values are unavailable with today\'s meal data.';
    } else if (isLoading) {
      message = 'Calculating remaining values...';
    } else if (!targets.hasAnyTarget) {
      message = 'No daily targets configured yet.';
    } else if (!remaining.hasAnyValue) {
      message =
          'Remaining values appear when every logged meal has complete nutrition.';
    } else {
      message = null;
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.onPrimary.withValues(alpha: 0.08)
            : AppColors.background.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: isDark
              ? AppColors.onPrimary.withValues(alpha: 0.14)
              : AppColors.border.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.flag_outlined,
                size: 14,
                color: isDark ? AppColors.accent : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Remaining today',
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark
                      ? AppColors.onPrimary.withValues(alpha: 0.82)
                      : AppColors.textSecondary,
                  fontSize: 10.5,
                  height: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceSm),
          if (message != null)
            Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.onPrimary.withValues(alpha: 0.72)
                    : AppColors.textSecondary,
                fontSize: 10.5,
                height: 1.45,
              ),
            )
          else
            Wrap(
              spacing: AppTheme.spaceSm,
              runSpacing: AppTheme.spaceSm,
              children: <Widget>[
                if (targets.calories != null)
                  _RemainingValue(
                    label: 'Energy',
                    value: remaining.calories == null
                        ? '—'
                        : '${remaining.calories} kcal',
                    target: 'of ${targets.calories} kcal',
                    isDark: isDark,
                  ),
                if (targets.proteinGrams != null)
                  _RemainingValue(
                    label: 'Protein',
                    value: remaining.proteinGrams == null
                        ? '—'
                        : '${DailyWellnessOverview._formatGrams(remaining.proteinGrams!)} g',
                    target:
                        'of ${DailyWellnessOverview._formatGrams(targets.proteinGrams!)} g',
                    isDark: isDark,
                  ),
                if (targets.carbohydrateGrams != null)
                  _RemainingValue(
                    label: 'Carbs',
                    value: remaining.carbohydrateGrams == null
                        ? '—'
                        : '${DailyWellnessOverview._formatGrams(remaining.carbohydrateGrams!)} g',
                    target:
                        'of ${DailyWellnessOverview._formatGrams(targets.carbohydrateGrams!)} g',
                    isDark: isDark,
                  ),
                if (targets.fatGrams != null)
                  _RemainingValue(
                    label: 'Fat',
                    value: remaining.fatGrams == null
                        ? '—'
                        : '${DailyWellnessOverview._formatGrams(remaining.fatGrams!)} g',
                    target:
                        'of ${DailyWellnessOverview._formatGrams(targets.fatGrams!)} g',
                    isDark: isDark,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RemainingValue extends StatelessWidget {
  const _RemainingValue({
    required this.label,
    required this.value,
    required this.target,
    required this.isDark,
  });

  final String label;
  final String value;
  final String target;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceSm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.onPrimary.withValues(alpha: 0.09)
            : AppColors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: isDark
              ? AppColors.onPrimary.withValues(alpha: 0.12)
              : AppColors.border.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark
                  ? AppColors.onPrimary.withValues(alpha: 0.7)
                  : AppColors.textSecondary,
              fontSize: 9,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTextStyles.labelLarge.copyWith(
              color: isDark ? AppColors.onPrimary : AppColors.textPrimary,
              fontSize: 12,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            target,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.onPrimary.withValues(alpha: 0.64)
                  : AppColors.textSecondary,
              fontSize: 9,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayDial extends StatelessWidget {
  const _DayDial({
    required this.label,
    required this.caption,
    required this.progress,
    this.isDark = false,
  });

  final String label;
  final String caption;
  final double? progress;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 94,
      height: 94,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: progress ?? 0),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CustomPaint(
                painter: _DayDialPainter(progress: value, isDark: isDark),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: AppTextStyles.numericMedium.copyWith(
                  fontSize: label.length > 4 ? 19 : 24,
                  height: 1,
                  color: isDark ? AppColors.onPrimary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark
                      ? AppColors.onPrimary.withValues(alpha: 0.7)
                      : AppColors.textSecondary,
                  fontSize: 8,
                  height: 1.2,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayDialPainter extends CustomPainter {
  const _DayDialPainter({required this.progress, required this.isDark});

  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 7;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = -math.pi / 2;
    const sweep = math.pi * 2;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = isDark
          ? AppColors.onPrimary.withValues(alpha: 0.2)
          : AppColors.surfaceTertiary;

    canvas.drawArc(rect, start, sweep, false, track);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        start,
        sweep * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = isDark ? AppColors.accent : AppColors.primary,
      );
    }

    for (var i = 0; i < 12; i++) {
      final angle = start + (sweep / 12) * i;
      final outer = Offset(
        center.dx + math.cos(angle) * (radius + 3.5),
        center.dy + math.sin(angle) * (radius + 3.5),
      );
      final inner = Offset(
        center.dx + math.cos(angle) * (radius + 1),
        center.dy + math.sin(angle) * (radius + 1),
      );

      final marker = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i % 3 == 0 ? 1.8 : 1
        ..strokeCap = StrokeCap.round
        ..color = (isDark ? AppColors.onPrimary : AppColors.textSecondary)
            .withValues(
              alpha: isDark
                  ? (i % 3 == 0 ? 0.62 : 0.32)
                  : (i % 3 == 0 ? 0.42 : 0.2),
            );

      canvas.drawLine(inner, outer, marker);
    }
  }

  @override
  bool shouldRepaint(covariant _DayDialPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.note,
    required this.accent,
    required this.icon,
    this.isLoading = false,
    this.progress,
    this.isDark = false,
  });

  final String label;
  final String value;
  final String note;
  final Color accent;
  final IconData icon;
  final bool isLoading;
  final double? progress;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceSm),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.onPrimary.withValues(alpha: 0.08)
            : AppColors.background,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 13, color: accent),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isDark
                        ? AppColors.onPrimary.withValues(alpha: 0.72)
                        : AppColors.textSecondary,
                    fontSize: 9.5,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: isLoading
                ? const NutriSkeleton(
                    key: ValueKey<String>('summary-skeleton'),
                    width: 72,
                    height: 17,
                    radius: 5,
                  )
                : Text(
                    value,
                    key: ValueKey<String>('summary-$value'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: isDark
                          ? AppColors.onPrimary
                          : AppColors.textPrimary,
                      fontSize: 17,
                      height: 1.1,
                    ),
                  ),
          ),
          if (progress != null) ...<Widget>[
            const SizedBox(height: AppTheme.spaceSm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress!),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 3,
                  color: accent,
                  backgroundColor: isDark
                      ? AppColors.onPrimary.withValues(alpha: 0.17)
                      : AppColors.surfaceTertiary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 1),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.onPrimary.withValues(alpha: 0.7)
                  : AppColors.textSecondary,
              fontSize: 9.5,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
