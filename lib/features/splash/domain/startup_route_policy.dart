import 'package:nutriai/shared/routing/app_routes.dart';

/// The first destination selected after the splash gate resolves.
enum StartupDestination { onboarding, auth, home }

/// Pure startup routing policy.
///
/// Keeping this decision out of the controllers makes it unit-testable without
/// Firebase, GetX, or a widget tree.
abstract final class StartupRoutePolicy {
  static StartupDestination resolve({
    required bool onboardingCompleted,
    required bool isAuthenticated,
  }) {
    if (!onboardingCompleted) {
      return StartupDestination.onboarding;
    }

    return isAuthenticated ? StartupDestination.home : StartupDestination.auth;
  }

  static String routeFor(StartupDestination destination) {
    switch (destination) {
      case StartupDestination.onboarding:
        return AppRoutes.onboarding;
      case StartupDestination.auth:
        return AppRoutes.auth;
      case StartupDestination.home:
        return AppRoutes.home;
    }
  }
}
