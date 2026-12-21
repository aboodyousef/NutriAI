import 'package:get/get.dart';
import 'package:nutriai/features/ai_assistant/presentation/bindings/ai_assistant_binding.dart';
import 'package:nutriai/features/ai_assistant/presentation/views/ai_assistant_view.dart';
import 'package:nutriai/features/auth/presentation/bindings/auth_binding.dart';
import 'package:nutriai/features/auth/presentation/views/auth_view.dart';
import 'package:nutriai/features/home/presentation/bindings/home_binding.dart';
import 'package:nutriai/features/home/presentation/views/home_view.dart';
import 'package:nutriai/features/meal_analysis/presentation/bindings/meal_analysis_binding.dart';
import 'package:nutriai/features/meal_analysis/presentation/views/meal_analysis_view.dart';
import 'package:nutriai/features/meal_history/presentation/bindings/meal_history_binding.dart';
import 'package:nutriai/features/meal_history/presentation/views/meal_history_view.dart';
import 'package:nutriai/features/onboarding/presentation/bindings/onboarding_binding.dart';
import 'package:nutriai/features/onboarding/presentation/views/onboarding_view.dart';
import 'package:nutriai/features/profile/presentation/bindings/profile_binding.dart';
import 'package:nutriai/features/profile/presentation/views/profile_view.dart';
import 'package:nutriai/features/scanner/presentation/bindings/scanner_binding.dart';
import 'package:nutriai/features/scanner/presentation/views/scanner_view.dart';
import 'package:nutriai/features/splash/presentation/bindings/splash_binding.dart';
import 'package:nutriai/features/splash/presentation/views/splash_view.dart';

import 'package:nutriai/shared/routing/app_routes.dart';

/// Central route table for NutriAI.
///
/// Route entries are added here using the names defined in `app_routes.dart`
/// as each screen and its binding are implemented.
abstract final class AppPages {
  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage<dynamic>(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.auth,
      page: () => const AuthView(),
      binding: AuthBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.mealHistory,
      page: () => const MealHistoryView(),
      binding: MealHistoryBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.scanner,
      page: () => const ScannerView(),
      binding: ScannerBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.mealAnalysis,
      page: () => const MealAnalysisView(),
      binding: MealAnalysisBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.aiAssistant,
      page: () => const AiAssistantView(),
      binding: AiAssistantBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
      binding: ProfileBinding(),
    ),
  ];
}
