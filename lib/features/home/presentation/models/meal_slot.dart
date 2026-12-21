import 'package:flutter/material.dart';

import '../../../meal_history/domain/entities/meal.dart';

/// The four meal periods displayed in the Home dashboard.
enum MealSlot {
  breakfast(
    label: 'Breakfast',
    emptyLabel: 'No breakfast logged yet',
    icon: Icons.free_breakfast_rounded,
    period: MealPeriod.breakfast,
  ),
  lunch(
    label: 'Lunch',
    emptyLabel: 'No lunch logged yet',
    icon: Icons.lunch_dining_rounded,
    period: MealPeriod.lunch,
  ),
  dinner(
    label: 'Dinner',
    emptyLabel: 'No dinner logged yet',
    icon: Icons.dinner_dining_rounded,
    period: MealPeriod.dinner,
  ),
  snacks(
    label: 'Snacks',
    emptyLabel: 'No snacks logged yet',
    icon: Icons.icecream_rounded,
    period: MealPeriod.snacks,
  );

  const MealSlot({
    required this.label,
    required this.emptyLabel,
    required this.icon,
    required this.period,
  });

  final String label;
  final String emptyLabel;
  final IconData icon;
  final MealPeriod period;
}
