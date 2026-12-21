import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../shared/routing/app_routes.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_text_styles.dart';
import '../../shared/theme/app_theme.dart';

/// Floating five-action navigation with a highly visible scan action.
///
/// Destination indices are stable across screens: Home 0, History 1, Scan 2,
/// Assistant 3, Profile 4.
class NutriBottomNavigation extends StatelessWidget {
  const NutriBottomNavigation({
    super.key,
    required this.selectedIndex,
    this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int>? onDestinationSelected;

  static const List<_Destination> _destinations = <_Destination>[
    _Destination('Home', Icons.home_outlined, Icons.home_rounded),
    _Destination(
      'History',
      Icons.calendar_month_outlined,
      Icons.calendar_month_rounded,
    ),
    _Destination(
      'Assistant',
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
    ),
    _Destination('Profile', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  void _select(int index) {
    if (index == selectedIndex) {
      return;
    }

    unawaited(HapticFeedback.selectionClick());
    final callback = onDestinationSelected;
    if (callback != null) {
      callback(index);
      return;
    }

    if (index == 2) {
      Get.toNamed<void>(AppRoutes.scanner);
      return;
    }

    final route = switch (index) {
      0 => AppRoutes.home,
      1 => AppRoutes.mealHistory,
      3 => AppRoutes.aiAssistant,
      4 => AppRoutes.profile,
      _ => null,
    };
    if (route != null) {
      Get.offNamed<void>(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 360;
    final horizontalPadding = compact ? 10.0 : AppTheme.spaceLg;
    final scanWidth = compact ? 56.0 : 62.0;

    return Material(
      color: AppColors.transparent,
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.fromLTRB(
          horizontalPadding,
          0,
          horizontalPadding,
          AppTheme.spaceSm,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.97),
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                border: Border.all(color: AppColors.border),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.forest.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _NavItem(
                      destination: _destinations[0],
                      isSelected: selectedIndex == 0,
                      onTap: () => _select(0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      destination: _destinations[1],
                      isSelected: selectedIndex == 1,
                      onTap: () => _select(1),
                    ),
                  ),
                  SizedBox(
                    width: scanWidth,
                    child: _ScanItem(
                      isSelected: selectedIndex == 2,
                      onTap: () => _select(2),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      destination: _destinations[2],
                      isSelected: selectedIndex == 3,
                      onTap: () => _select(3),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      destination: _destinations[3],
                      isSelected: selectedIndex == 4,
                      onTap: () => _select(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanItem extends StatelessWidget {
  const _ScanItem({required this.isSelected, required this.onTap});

  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Scan a meal',
      onTap: onTap,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 31,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: AppColors.forest,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.forest.withValues(alpha: 0.16),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.center_focus_strong_rounded,
                color: AppColors.accent,
                size: 21,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Scan',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primary,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  final _Destination destination;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${destination.label} tab',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: double.infinity,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.surfaceSecondary
                : AppColors.transparent,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                isSelected ? destination.selectedIcon : destination.icon,
                color: color,
                size: 20,
              ),
              const SizedBox(height: 3),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall.copyWith(
                  color: color,
                  fontSize: 8.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  height: 1,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
