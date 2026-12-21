import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:nutriai/app/app.dart';
import 'package:nutriai/app/bindings/initial_binding.dart';
import 'package:nutriai/app/routes/app_pages.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/features/auth/presentation/views/auth_view.dart';
import 'package:nutriai/features/onboarding/presentation/views/onboarding_view.dart';
import 'package:nutriai/features/splash/presentation/views/splash_view.dart';

Widget _buildOnboardingApp() {
  return GetMaterialApp(
    theme: AppTheme.darkTheme,
    initialRoute: AppRoutes.onboarding,
    initialBinding: InitialBinding(),
    getPages: AppPages.pages,
  );
}

void main() {
  tearDown(Get.reset);

  testWidgets('app starts on splash and then opens onboarding', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pump();

    expect(find.byType(SplashView), findsOneWidget);
    expect(find.text('NutriAI'), findsOneWidget);
    expect(find.byType(OnboardingView), findsNothing);

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();

    expect(find.byType(SplashView), findsNothing);
    expect(find.byType(OnboardingView), findsOneWidget);
    expect(find.text('Eat Smarter'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('supports swiping, next, and the final call to action', (
    tester,
  ) async {
    await tester.pumpWidget(_buildOnboardingApp());

    expect(find.text('Eat Smarter'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Make meals clearer'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Your Wellness Companion'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('Get Started opens Auth and clears onboarding', (tester) async {
    await tester.pumpWidget(_buildOnboardingApp());

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthView), findsOneWidget);
    expect(find.byType(OnboardingView), findsNothing);
    expect(find.text('Onboarding complete'), findsNothing);
  });

  testWidgets('Skip moves to the final page before onboarding completes', (
    tester,
  ) async {
    await tester.pumpWidget(_buildOnboardingApp());

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Your Wellness Companion'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(find.byType(AuthView), findsNothing);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthView), findsOneWidget);
    expect(find.byType(OnboardingView), findsNothing);
  });

  testWidgets('renders without overflow on a compact screen', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildOnboardingApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Eat Smarter'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });
}
