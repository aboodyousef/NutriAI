import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import '../../../../shared/widgets/nutri_surface.dart';

/// Selected-day control for Meal History.
///
/// The center area opens a date picker, while the arrows move one day at a
/// time. Future days are disabled by the controller.
class MealHistoryDateSelector extends StatelessWidget {
  const MealHistoryDateSelector({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isToday,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onPickDate,
  });

  final String title;
  final String subtitle;
  final bool isToday;
  final VoidCallback? onPreviousDay;
  final VoidCallback? onNextDay;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return NutriSurface(
      tone: NutriSurfaceTone.raised,
      padding: const EdgeInsets.all(8),
      radius: AppTheme.radiusXl,
      child: Row(
        children: <Widget>[
          _DateArrow(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Previous day',
            onTap: onPreviousDay,
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Select date. $title, $subtitle',
              excludeSemantics: true,
              child: InkWell(
                onTap: onPickDate,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceSm,
                    vertical: AppTheme.spaceSm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.2),
                          ),
                        ),
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          color: AppColors.primary,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spaceMd),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Flexible(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontSize: 20,
                                      height: 1.1,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                                if (isToday) ...<Widget>[
                                  const SizedBox(width: 6),
                                  const NutriPill(
                                    label: 'Today',
                                    tone: NutriPillTone.lime,
                                    dense: true,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.3,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _DateArrow(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next day',
            onTap: onNextDay,
          ),
        ],
      ),
    );
  }
}

class _DateArrow extends StatelessWidget {
  const _DateArrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return SizedBox(
      width: 40,
      height: 48,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          foregroundColor: enabled
              ? AppColors.textPrimary
              : AppColors.textSecondary.withValues(alpha: 0.35),
          disabledForegroundColor: AppColors.textSecondary.withValues(
            alpha: 0.35,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
        ),
        icon: Icon(icon, size: 22),
      ),
    );
  }
}
