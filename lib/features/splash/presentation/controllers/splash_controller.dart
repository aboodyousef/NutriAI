import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:get/get.dart';

import 'package:nutriai/features/splash/domain/startup_route_policy.dart';
import '../../../auth/domain/entities/auth_session_state.dart';
import '../../../onboarding/domain/repositories/onboarding_repository.dart';

/// Coordinates the splash entrance animation and the initial app navigation.
class SplashController extends GetxController
    with GetSingleTickerProviderStateMixin {
  SplashController({
    required OnboardingRepository repository,
    AuthSessionState? sessionState,
  }) : _repository = repository,
       _sessionState = sessionState;

  /// Duration of the logo and wordmark entrance animation.
  static const Duration entranceDuration = Duration(milliseconds: 900);

  /// Minimum time the splash remains visible before the first destination.
  ///
  /// Startup checks run during this window. If they need longer, the splash
  /// stays visible instead of flashing through an intermediate screen.
  static const Duration navigationDelay = Duration(milliseconds: 1250);

  static const Duration _sessionTimeout = Duration(seconds: 6);

  final OnboardingRepository _repository;
  final AuthSessionState? _sessionState;

  late final AnimationController _animationController;

  late final Animation<double> logoOpacity;
  late final Animation<double> logoScale;
  late final Animation<double> wordmarkOpacity;

  bool _hasNavigated = false;
  bool _isClosed = false;

  @override
  void onInit() {
    super.onInit();

    _animationController = AnimationController(
      vsync: this,
      duration: entranceDuration,
    );

    logoOpacity = _animationController.drive(
      CurveTween(curve: const Interval(0, 0.6, curve: Curves.easeOut)),
    );
    logoScale = Tween<double>(begin: 0.94, end: 1).animate(
      _animationController.drive(
        CurveTween(curve: const Interval(0, 0.85, curve: Curves.easeOutCubic)),
      ),
    );
    wordmarkOpacity = _animationController.drive(
      CurveTween(curve: const Interval(0.3, 1, curve: Curves.easeOutCubic)),
    );

    _animationController.forward();
    unawaited(_resolveStartupDestination());
  }

  Future<void> _resolveStartupDestination() async {
    // Start both the minimum splash window and the startup checks together so
    // the checks can use the animation time instead of adding to it.
    final minimumDisplay = Future<void>.delayed(navigationDelay);
    final onboardingFuture = _readOnboardingCompleted();
    var isAuthenticated = false;

    final sessionState = _sessionState;
    if (sessionState != null) {
      try {
        await sessionState.waitForInitialSession(timeout: _sessionTimeout);
      } catch (_) {
        // A startup check failure must not strand the user on splash. Use the
        // last known session state and let the destination surface retry paths.
      }
      isAuthenticated = sessionState.isAuthenticated;
    }

    final onboardingCompleted = await onboardingFuture;
    await minimumDisplay;

    if (_hasNavigated || _isClosed) {
      return;
    }

    _hasNavigated = true;
    final destination = StartupRoutePolicy.resolve(
      onboardingCompleted: onboardingCompleted,
      isAuthenticated: isAuthenticated,
    );

    Get.offNamed<void>(
      StartupRoutePolicy.routeFor(destination),
      preventDuplicates: true,
    );
  }

  Future<bool> _readOnboardingCompleted() async {
    try {
      return await _repository.isCompleted();
    } catch (_) {
      return false;
    }
  }

  @override
  void onClose() {
    _isClosed = true;
    _animationController.dispose();
    super.onClose();
  }
}
