import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/auth/presentation/validators/auth_validators.dart';
import 'package:nutriai/features/auth/presentation/widgets/password_reset_sheet.dart';

/// Authentication form card used for both sign-in and registration.
class AuthFormCard extends StatefulWidget {
  const AuthFormCard({
    super.key,
    required this.controller,
    required this.isSignUp,
    required this.isSubmitting,
  });

  final AuthController controller;
  final bool isSignUp;
  final bool isSubmitting;

  @override
  State<AuthFormCard> createState() => _AuthFormCardState();
}

class _AuthFormCardState extends State<AuthFormCard> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void didUpdateWidget(covariant AuthFormCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isSignUp && !widget.isSignUp) {
      _confirmPasswordController.clear();
      _obscureConfirmPassword = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isSubmitting) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (widget.isSignUp) {
      unawaited(
        widget.controller.signUp(
          email: email,
          password: password,
          displayName: _nameController.text.trim(),
        ),
      );
      return;
    }

    unawaited(widget.controller.signIn(email: email, password: password));
  }

  void _openPasswordReset() {
    if (widget.isSubmitting) {
      return;
    }

    widget.controller.clearFormMessages();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => PasswordResetSheet(
        controller: widget.controller,
        initialEmail: _emailController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSignUp = widget.isSignUp;
    final isSubmitting = widget.isSubmitting;

    return NutriSurface(
      tone: NutriSurfaceTone.accent,
      padding: const EdgeInsets.all(AppTheme.spaceXl),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                isSignUp ? 'Account details' : 'Account access',
                style: AppTextStyles.titleSmall.copyWith(fontSize: 14),
              ),
              const SizedBox(height: AppTheme.spaceXs),
              Text(
                isSignUp
                    ? 'Create your sign-in details. You can personalize your '
                          'profile afterwards.'
                    : 'Enter the email and password linked to your account.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppTheme.spaceXl),
              if (isSignUp) ...<Widget>[
                TextFormField(
                  controller: _nameController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.name],
                  validator: AuthValidators.displayName,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    hintText: 'How should we address you?',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: AppTheme.spaceMd),
              ],
              TextFormField(
                controller: _emailController,
                enabled: !isSubmitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                autocorrect: false,
                validator: AuthValidators.email,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              TextFormField(
                key: ValueKey<String>('password-$isSignUp'),
                controller: _passwordController,
                enabled: !isSubmitting,
                obscureText: _obscurePassword,
                textInputAction: isSignUp
                    ? TextInputAction.next
                    : TextInputAction.done,
                autofillHints: <String>[
                  isSignUp ? AutofillHints.newPassword : AutofillHints.password,
                ],
                autocorrect: false,
                enableSuggestions: false,
                validator: isSignUp
                    ? AuthValidators.signUpPassword
                    : AuthValidators.signInPassword,
                onFieldSubmitted: (_) {
                  if (!isSignUp) {
                    _submit();
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: isSignUp
                      ? 'At least 6 characters'
                      : 'Your password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                    ),
                  ),
                ),
              ),
              if (isSignUp) ...<Widget>[
                const SizedBox(height: AppTheme.spaceMd),
                TextFormField(
                  controller: _confirmPasswordController,
                  enabled: !isSubmitting,
                  obscureText: _obscureConfirmPassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  autocorrect: false,
                  enableSuggestions: false,
                  validator: (value) => AuthValidators.confirmPassword(
                    value,
                    _passwordController.text,
                  ),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Confirm password',
                    hintText: 'Repeat your password',
                    prefixIcon: const Icon(Icons.verified_user_outlined),
                    suffixIcon: IconButton(
                      onPressed: isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _obscureConfirmPassword =
                                    !_obscureConfirmPassword;
                              });
                            },
                      tooltip: _obscureConfirmPassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                      ),
                    ),
                  ),
                ),
              ] else ...<Widget>[
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isSubmitting ? null : _openPasswordReset,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceSm,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Forgot password?'),
                  ),
                ),
              ],
              const SizedBox(height: AppTheme.spaceLg),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _submit,
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : Text(isSignUp ? 'Create account' : 'Sign in'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
