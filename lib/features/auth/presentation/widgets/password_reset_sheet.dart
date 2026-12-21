import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/auth/presentation/validators/auth_validators.dart';
import 'package:nutriai/features/auth/presentation/widgets/auth_message_banner.dart';

/// Bottom sheet used to request a password reset email.
class PasswordResetSheet extends StatefulWidget {
  const PasswordResetSheet({
    super.key,
    required this.controller,
    this.initialEmail,
  });

  final AuthController controller;
  final String? initialEmail;

  @override
  State<PasswordResetSheet> createState() => _PasswordResetSheetState();
}

class _PasswordResetSheetState extends State<PasswordResetSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.controller.isSendingReset.value) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final sent = await widget.controller.sendPasswordResetEmail(
      email: _emailController.text.trim(),
    );

    if (!mounted) {
      return;
    }

    if (sent) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spaceXl,
          AppTheme.spaceMd,
          AppTheme.spaceXl,
          AppTheme.spaceXl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spaceXl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const NutriIconTile(
                  icon: Icons.lock_reset_rounded,
                  size: 42,
                  iconSize: 19,
                ),
                const SizedBox(width: AppTheme.spaceMd),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          'Reset your password',
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enter the email address used for your NutriAI account.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceXl),
            Obx(() {
              final isSending = widget.controller.isSendingReset.value;

              return Form(
                key: _formKey,
                child: TextFormField(
                  controller: _emailController,
                  enabled: !isSending,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.email],
                  autocorrect: false,
                  validator: AuthValidators.email,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Account email',
                    hintText: 'you@example.com',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                ),
              );
            }),
            Obx(() {
              final error = widget.controller.formError.value;

              if (error == null || error.trim().isEmpty) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: const EdgeInsets.only(top: AppTheme.spaceMd),
                child: AuthMessageBanner(
                  message: error,
                  tone: AuthMessageTone.error,
                ),
              );
            }),
            const SizedBox(height: AppTheme.spaceXl),
            Obx(() {
              final isSending = widget.controller.isSendingReset.value;

              return SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: isSending ? null : _submit,
                  child: isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : const Text('Send reset link'),
                ),
              );
            }),
            const SizedBox(height: AppTheme.spaceSm),
            Obx(() {
              final isSending = widget.controller.isSendingReset.value;

              return TextButton(
                onPressed: isSending ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: const Text('Cancel'),
              );
            }),
          ],
        ),
      ),
    );
  }
}
