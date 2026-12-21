/// Date and time formatting shared by Meal History surfaces.
abstract final class MealDateFormat {
  static const List<String> _shortMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Example: `Nov 9, 2026 · 8:30 AM`.
  static String mealDateTime(DateTime value) {
    return '${_shortMonths[value.month - 1]} ${value.day}, ${value.year} '
        '· ${mealTime(value)}';
  }

  /// Example: `8:30 AM`.
  static String mealTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour < 12 ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }
}
