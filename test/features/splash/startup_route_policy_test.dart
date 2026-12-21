import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/features/splash/domain/startup_route_policy.dart';

void main() {
  group('StartupRoutePolicy', () {
    test('shows onboarding when it has not been completed', () {
      expect(
        StartupRoutePolicy.resolve(
          onboardingCompleted: false,
          isAuthenticated: false,
        ),
        StartupDestination.onboarding,
      );
      expect(
        StartupRoutePolicy.resolve(
          onboardingCompleted: false,
          isAuthenticated: true,
        ),
        StartupDestination.onboarding,
      );
    });

    test('authenticated returning users go to Home', () {
      expect(
        StartupRoutePolicy.resolve(
          onboardingCompleted: true,
          isAuthenticated: true,
        ),
        StartupDestination.home,
      );
    });

    test('unauthenticated returning users go to Auth', () {
      expect(
        StartupRoutePolicy.resolve(
          onboardingCompleted: true,
          isAuthenticated: false,
        ),
        StartupDestination.auth,
      );
    });

    test('destination names come from AppRoutes', () {
      expect(
        StartupRoutePolicy.routeFor(StartupDestination.onboarding),
        AppRoutes.onboarding,
      );
      expect(
        StartupRoutePolicy.routeFor(StartupDestination.auth),
        AppRoutes.auth,
      );
      expect(
        StartupRoutePolicy.routeFor(StartupDestination.home),
        AppRoutes.home,
      );
    });
  });
}
