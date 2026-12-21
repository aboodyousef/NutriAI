import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'profile_section_card.dart';

/// Optional daily nutrition targets.
///
/// Targets are displayed and edited only when the user configures them. Nothing
/// is calculated from age, weight, or activity level.
class DailyTargetsSection extends StatelessWidget {
  const DailyTargetsSection({
    super.key,
    required this.targets,
    required this.onSaveTargets,
    required this.onClearTargets,
  });

  final DailyNutritionTargets targets;
  final ValueChanged<DailyNutritionTargets> onSaveTargets;
  final VoidCallback onClearTargets;

  @override
  Widget build(BuildContext context) {
    final hasTargets = targets.hasAnyTarget;

    return ProfileSectionCard(
      icon: Icons.flag_outlined,
      title: 'Daily nutrition targets',
      subtitle: 'Optional goals you choose for yourself.',
      trailing: NutriPill(
        label: hasTargets ? 'Configured' : 'Not set',
        tone: hasTargets ? NutriPillTone.lime : NutriPillTone.neutral,
        dense: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!hasTargets)
            Text(
              'No daily targets are configured. Add a target only if it is '
              'useful to you; NutriAI does not calculate one automatically.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
                fontSize: 11,
              ),
            )
          else
            Wrap(
              spacing: AppTheme.spaceSm,
              runSpacing: AppTheme.spaceSm,
              children: <Widget>[
                if (targets.calories != null)
                  _TargetPill(
                    icon: Icons.local_fire_department_rounded,
                    label: '${targets.calories} kcal',
                    color: AppColors.warning,
                  ),
                if (targets.proteinGrams != null)
                  _TargetPill(
                    icon: Icons.fitness_center_rounded,
                    label: '${_formatGrams(targets.proteinGrams!)} g protein',
                    color: AppColors.primary,
                  ),
                if (targets.carbohydrateGrams != null)
                  _TargetPill(
                    icon: Icons.grain_rounded,
                    label:
                        '${_formatGrams(targets.carbohydrateGrams!)} g carbs',
                    color: AppColors.success,
                  ),
                if (targets.fatGrams != null)
                  _TargetPill(
                    icon: Icons.water_drop_outlined,
                    label: '${_formatGrams(targets.fatGrams!)} g fat',
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          const SizedBox(height: AppTheme.spaceMd),
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(hasTargets ? 'Edit targets' : 'Set targets'),
              ),
              if (hasTargets)
                TextButton.icon(
                  onPressed: onClearTargets,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: AppColors.textSecondary.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Targets are shown for reference only. They are not medical '
                  'advice and do not change how meals are analyzed.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openEditor(BuildContext context) async {
    final result = await showDialog<DailyNutritionTargets>(
      context: context,
      builder: (context) => _TargetsDialog(initialTargets: targets),
    );

    if (result == null) {
      return;
    }

    if (!result.hasAnyTarget) {
      onClearTargets();
      return;
    }

    onSaveTargets(result);
  }

  static String _formatGrams(double value) {
    final rounded = value.roundToDouble();
    return rounded == value
        ? rounded.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}

class _TargetPill extends StatelessWidget {
  const _TargetPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetsDialog extends StatefulWidget {
  const _TargetsDialog({required this.initialTargets});

  final DailyNutritionTargets initialTargets;

  @override
  State<_TargetsDialog> createState() => _TargetsDialogState();
}

class _TargetsDialogState extends State<_TargetsDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbohydratesController;
  late final TextEditingController _fatController;

  @override
  void initState() {
    super.initState();
    _caloriesController = TextEditingController(
      text: _initialText(widget.initialTargets.calories),
    );
    _proteinController = TextEditingController(
      text: _initialText(widget.initialTargets.proteinGrams),
    );
    _carbohydratesController = TextEditingController(
      text: _initialText(widget.initialTargets.carbohydrateGrams),
    );
    _fatController = TextEditingController(
      text: _initialText(widget.initialTargets.fatGrams),
    );
  }

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbohydratesController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.transparent,
      title: const Text('Daily nutrition targets'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Leave a field empty when you do not want a target for it.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                  fontSize: 10.5,
                ),
              ),
              const SizedBox(height: AppTheme.spaceLg),
              _TargetField(
                controller: _caloriesController,
                label: 'Calories',
                suffix: 'kcal',
                integerOnly: true,
              ),
              const SizedBox(height: AppTheme.spaceMd),
              _TargetField(
                controller: _proteinController,
                label: 'Protein',
                suffix: 'g',
              ),
              const SizedBox(height: AppTheme.spaceMd),
              _TargetField(
                controller: _carbohydratesController,
                label: 'Carbohydrates',
                suffix: 'g',
              ),
              const SizedBox(height: AppTheme.spaceMd),
              _TargetField(
                controller: _fatController,
                label: 'Fat',
                suffix: 'g',
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Save targets')),
      ],
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    Navigator.of(context).pop(
      DailyNutritionTargets(
        calories: _parseInt(_caloriesController.text),
        proteinGrams: _parseDouble(_proteinController.text),
        carbohydrateGrams: _parseDouble(_carbohydratesController.text),
        fatGrams: _parseDouble(_fatController.text),
      ),
    );
  }

  static String _initialText(Object? value) {
    if (value == null) {
      return '';
    }

    if (value is int) {
      return '$value';
    }

    final number = value as num;
    final rounded = number.roundToDouble();
    return rounded == number
        ? rounded.toStringAsFixed(0)
        : number.toStringAsFixed(1);
  }

  static int? _parseInt(String value) {
    final parsed = int.tryParse(value.trim());
    return parsed != null && parsed > 0 ? parsed : null;
  }

  static double? _parseDouble(String value) {
    final parsed = double.tryParse(value.trim());
    return parsed != null && parsed > 0 ? parsed : null;
  }
}

class _TargetField extends StatelessWidget {
  const _TargetField({
    required this.controller,
    required this.label,
    required this.suffix,
    this.integerOnly = false,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final bool integerOnly;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: !integerOnly),
      style: AppTextStyles.bodyLarge.copyWith(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        filled: true,
        fillColor: AppColors.background.withValues(alpha: 0.34),
      ),
      validator: (value) {
        final trimmed = value?.trim() ?? '';
        if (trimmed.isEmpty) {
          return null;
        }

        final parsed = integerOnly
            ? int.tryParse(trimmed)
            : double.tryParse(trimmed);
        if (parsed == null || parsed <= 0) {
          return 'Enter a number greater than zero.';
        }

        return null;
      },
    );
  }
}
