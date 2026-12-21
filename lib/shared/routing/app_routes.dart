/// Centralized route names for NutriAI.
///
/// Navigation calls and route definitions should reference these constants
/// instead of string literals.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String home = '/home';
  static const String mealHistory = '/meal-history';
  static const String scanner = '/scanner';
  static const String mealAnalysis = '/meal-analysis';
  static const String aiAssistant = '/ai-assistant';
  static const String profile = '/profile';

  /// Cold-start route. The splash screen replaces itself with onboarding.
  static const String initial = splash;
}
