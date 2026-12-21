import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';

/// Search for a USDA food to use as the reference for an item.
Future<UsdaFoodSummary?> showFoodMatchDialog(
  BuildContext context, {
  required String initialQuery,
  required Future<List<UsdaFoodSummary>> Function(String query) search,
}) {
  return showDialog<UsdaFoodSummary>(
    context: context,
    builder: (context) =>
        _FoodMatchDialog(initialQuery: initialQuery, search: search),
  );
}

class _FoodMatchDialog extends StatefulWidget {
  const _FoodMatchDialog({required this.initialQuery, required this.search});

  final String initialQuery;
  final Future<List<UsdaFoodSummary>> Function(String query) search;

  @override
  State<_FoodMatchDialog> createState() => _FoodMatchDialogState();
}

class _FoodMatchDialogState extends State<_FoodMatchDialog> {
  late final TextEditingController _queryController;
  Future<List<UsdaFoodSummary>>? _results;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(text: widget.initialQuery);
    _runSearch();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _runSearch() {
    final query = _queryController.text.trim();
    setState(() {
      _results = query.isEmpty
          ? Future<List<UsdaFoodSummary>>.value(const <UsdaFoodSummary>[])
          : widget.search(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Choose a USDA food'),
      content: SizedBox(
        width: double.maxFinite,
        height: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _queryController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _runSearch(),
              decoration: InputDecoration(
                labelText: 'Search foods',
                hintText: 'Chicken breast',
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: _runSearch,
                  icon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spaceMd),
            Expanded(
              child: FutureBuilder<List<UsdaFoodSummary>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final foods = snapshot.data ?? const <UsdaFoodSummary>[];
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Food search could not be completed. Close this dialog '
                        'and try again.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  if (foods.isEmpty) {
                    return const Center(
                      child: Text(
                        'No USDA matches returned. Try a shorter search term.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: foods.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      color: AppColors.border.withValues(alpha: 0.6),
                    ),
                    itemBuilder: (context, index) {
                      final food = foods[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          food.description,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 12.5,
                            height: 1.3,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: <Widget>[
                              if (food.dataType != null)
                                NutriPill(label: food.dataType!, dense: true),
                              if (food.brandOwner != null) ...<Widget>[
                                const SizedBox(width: AppTheme.spaceXs),
                                Expanded(
                                  child: Text(
                                    food.brandOwner!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        onTap: () => Navigator.of(context).pop(food),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
