import 'package:flutter/material.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/features/auth/presentation/models/auth_form_mode.dart';

/// Two-state selector shown above the authentication form.
class AuthModeSwitch extends StatelessWidget {
  const AuthModeSwitch({
    super.key,
    required this.mode,
    required this.enabled,
    required this.onChanged,
  });

  final AuthFormMode mode;
  final bool enabled;
  final ValueChanged<AuthFormMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.72)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _AuthModeButton(
              icon: Icons.login_rounded,
              label: 'Sign in',
              mode: AuthFormMode.signIn,
              isSelected: mode == AuthFormMode.signIn,
              enabled: enabled,
              onChanged: onChanged,
            ),
          ),
          const SizedBox(width: AppTheme.spaceXs),
          Expanded(
            child: _AuthModeButton(
              icon: Icons.person_add_alt_1_rounded,
              label: 'Sign up',
              mode: AuthFormMode.signUp,
              isSelected: mode == AuthFormMode.signUp,
              enabled: enabled,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthModeButton extends StatelessWidget {
  const _AuthModeButton({
    required this.icon,
    required this.label,
    required this.mode,
    required this.isSelected,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final AuthFormMode mode;
  final bool isSelected;
  final bool enabled;
  final ValueChanged<AuthFormMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final canSelect = enabled && !isSelected;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.7)
                : AppColors.transparent,
          ),
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canSelect ? () => onChanged(mode) : null,
            splashColor: AppColors.primary.withValues(alpha: 0.07),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceSm,
                vertical: 11,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    icon,
                    size: 14,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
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
