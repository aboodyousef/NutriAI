import 'package:flutter/material.dart';

import '../../domain/entities/meal.dart';

/// Presentation metadata for each timeline period.
extension MealPeriodDisplay on MealPeriod {
  IconData get icon => switch (this) {
    MealPeriod.breakfast => Icons.free_breakfast_rounded,
    MealPeriod.lunch => Icons.lunch_dining_rounded,
    MealPeriod.dinner => Icons.dinner_dining_rounded,
    MealPeriod.snacks => Icons.icecream_rounded,
  };

  String get emptyLabel => 'No ${label.toLowerCase()} logged';
}
