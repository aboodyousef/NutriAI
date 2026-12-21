import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';

import '../models/meal_analysis_item.dart';

/// Values returned by the food review editor.
class MealItemEditorResult {
  const MealItemEditorResult({
    required this.name,
    this.quantity,
    this.unit,
    this.grams,
  });

  final String name;
  final double? quantity;
  final String? unit;
  final double? grams;
}

/// Opens the editor used to correct a food name or serving.
Future<MealItemEditorResult?> showMealItemEditorDialog(
  BuildContext context, {
  required MealAnalysisItem item,
  bool isNew = false,
}) {
  return showDialog<MealItemEditorResult>(
    context: context,
    builder: (context) => _MealItemEditorDialog(item: item, isNew: isNew),
  );
}

class _MealItemEditorDialog extends StatefulWidget {
  const _MealItemEditorDialog({required this.item, required this.isNew});

  final MealAnalysisItem item;
  final bool isNew;

  @override
  State<_MealItemEditorDialog> createState() => _MealItemEditorDialogState();
}

class _MealItemEditorDialogState extends State<_MealItemEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _gramsController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.isNew ? '' : widget.item.name,
    );
    _quantityController = TextEditingController(
      text: _formatNumber(widget.item.quantity),
    );
    _unitController = TextEditingController(text: widget.item.unit ?? '');
    _gramsController = TextEditingController(
      text: _formatNumber(widget.item.gramsOverride),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _gramsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.isNew ? 'Add food' : 'Review food'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Food name',
                  hintText: 'Grilled chicken breast',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a food name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        hintText: '1',
                      ),
                      validator: _positiveNumberValidator,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceSm),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: const InputDecoration(
                        labelText: 'Unit',
                        hintText: 'piece, cup, g',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceMd),
              TextFormField(
                controller: _gramsController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Gram weight (optional)',
                  hintText: 'Use when the unit is not convertible',
                ),
                validator: _positiveNumberValidator,
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'Nutrition is calculated only after a USDA reference record '
                'is selected. The gram weight is optional unless the serving '
                'unit cannot be converted automatically.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 10.5,
                  height: 1.4,
                ),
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
        ElevatedButton(onPressed: _submit, child: const Text('Apply')),
      ],
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final quantityText = _quantityController.text.trim();
    final gramsText = _gramsController.text.trim();
    final unit = _unitController.text.trim();

    Navigator.of(context).pop(
      MealItemEditorResult(
        name: _nameController.text.trim(),
        quantity: quantityText.isEmpty ? null : double.parse(quantityText),
        unit: unit.isEmpty ? null : unit,
        grams: gramsText.isEmpty ? null : double.parse(gramsText),
      ),
    );
  }

  String? _positiveNumberValidator(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }

    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return 'Enter a positive number.';
    }

    return null;
  }

  static String _formatNumber(double? value) {
    if (value == null) {
      return '';
    }
    final rounded = value.roundToDouble();
    return rounded == value
        ? rounded.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}
