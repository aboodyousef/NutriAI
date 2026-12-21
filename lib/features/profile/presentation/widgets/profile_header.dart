import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_brand_mark.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';

/// Header card with avatar, display name, email and inline edit action for the
/// Profile screen.
///
/// The editor starts from the current display name and saves through the
/// controller. Email is only rendered when real user data provides one.
class ProfileHeader extends StatefulWidget {
  const ProfileHeader({
    super.key,
    required this.name,
    required this.email,
    required this.avatarInitial,
    required this.onSaveName,
    this.canEditName = true,
    this.onBack,
  });

  final String name;
  final String? email;
  final String avatarInitial;
  final ValueChanged<String> onSaveName;
  final bool canEditName;
  final VoidCallback? onBack;

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  final TextEditingController _nameController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.name;
  }

  @override
  void didUpdateWidget(covariant ProfileHeader oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!widget.canEditName && _isEditing) {
      _isEditing = false;
      _nameController.text = widget.name;
      return;
    }

    if (!_isEditing && widget.name != oldWidget.name) {
      _nameController.text = widget.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _startEditing() {
    _nameController.text = widget.name;
    setState(() {
      _isEditing = true;
    });
  }

  void _save() {
    FocusScope.of(context).unfocus();
    widget.onSaveName(_nameController.text);
    setState(() {
      _isEditing = false;
    });
  }

  void _cancel() {
    FocusScope.of(context).unfocus();
    _nameController.text = widget.name;
    setState(() {
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final onBack = widget.onBack;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (onBack != null) ...<Widget>[
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  onPressed: onBack,
                  tooltip: 'Back to Home',
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.8),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                ),
              ),
              const SizedBox(width: AppTheme.spaceMd),
            ],
            const NutriBrandMark(size: 34),
            const SizedBox(width: AppTheme.spaceSm),
            Expanded(
              child: Text(
                'PROFILE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.eyebrow.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 1.7,
                ),
              ),
            ),
            const NutriPill(
              label: 'Account profile',
              icon: Icons.verified_user_outlined,
              dense: true,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceLg),
        NutriSurface(
          tone: NutriSurfaceTone.accent,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppColors.forest, AppColors.primary],
          ),
          borderColor: AppColors.primary.withValues(alpha: 0.24),
          padding: const EdgeInsets.all(AppTheme.spaceLg),
          child: _isEditing ? _buildEditor() : _buildDisplay(),
        ),
      ],
    );
  }

  Widget _buildDisplay() {
    final email = widget.email;
    final initial = widget.avatarInitial.isEmpty ? '?' : widget.avatarInitial;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _ProfileAvatar(initial: initial, size: 68),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'YOUR SPACE',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.accent,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                child: Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: AppColors.onPrimary,
                    fontSize: 24,
                    height: 1.1,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (email != null && email.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppTheme.spaceXs),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.onPrimary.withValues(alpha: 0.78),
                    height: 1.4,
                    fontSize: 10.5,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'Your preferences, in one place.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.onPrimary.withValues(alpha: 0.72),
                  height: 1.4,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
        if (widget.canEditName) ...<Widget>[
          const SizedBox(width: AppTheme.spaceSm),
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              onPressed: _startEditing,
              tooltip: 'Edit profile',
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.onPrimary.withValues(alpha: 0.1),
                foregroundColor: AppColors.onPrimary,
                side: BorderSide(
                  color: AppColors.onPrimary.withValues(alpha: 0.2),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
              icon: const Icon(Icons.edit_rounded, size: 18),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditor() {
    final initial = widget.avatarInitial.isEmpty ? '?' : widget.avatarInitial;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            _ProfileAvatar(initial: initial, size: 52),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: Text(
                'Edit your name',
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.onPrimary,
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceMd),
        TextField(
          controller: _nameController,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          onTapOutside: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textPrimary,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: 'Your name',
            filled: true,
            fillColor: AppColors.onPrimary.withValues(alpha: 0.94),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceMd,
              vertical: AppTheme.spaceMd,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            TextButton(onPressed: _cancel, child: const Text('Cancel')),
            const SizedBox(width: AppTheme.spaceSm),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceLg,
                ),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.initial, required this.size});

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Profile avatar',
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.accent, AppColors.mint],
            ),
            border: Border.all(
              color: AppColors.onPrimary.withValues(alpha: 0.22),
              width: 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.forest.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Text(
            initial.toUpperCase(),
            style: AppTextStyles.titleLarge.copyWith(
              color: AppColors.onAccent,
              fontSize: size * 0.38,
              height: 1,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ),
    );
  }
}
