import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nutriai/features/auth/domain/entities/auth_session_state.dart';
import 'package:nutriai/features/onboarding/domain/repositories/onboarding_repository.dart';

import '../../../../shared/routing/app_routes.dart';

/// Presentation state for the three-step onboarding flow.
class OnboardingController extends GetxController {
  OnboardingController({
    required OnboardingRepository repository,
    AuthSessionState? sessionState,
  }) : _repository = repository,
       _sessionState = sessionState;

  static const int pageCount = 3;
  static const int lastPageIndex = pageCount - 1;

  final OnboardingRepository _repository;
  final AuthSessionState? _sessionState;

  late final PageController pageController;
  final RxInt currentPage = 0.obs;
  final RxBool isCompleting = false.obs;

  bool _isClosed = false;

  bool get isLastPage => currentPage.value == lastPageIndex;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController();
  }

  void onPageChanged(int index) {
    if (index < 0 || index >= pageCount) {
      return;
    }
    currentPage.value = index;
  }

  static const Duration _pageTransitionDuration = Duration(milliseconds: 420);
  static const Curve _pageTransitionCurve = Curves.easeOutCubic;

  void nextPage() {
    if (!pageController.hasClients || isLastPage) {
      return;
    }

    _animateToPage(currentPage.value + 1);
  }

  /// Skip moves directly to the final page without completing onboarding.
  void skip() {
    if (!pageController.hasClients || isLastPage) {
      return;
    }

    _animateToPage(lastPageIndex);
  }

  void _animateToPage(int index) {
    pageController.animateToPage(
      index,
      duration: _pageTransitionDuration,
      curve: _pageTransitionCurve,
    );
  }

  /// Persists completion, then opens the correct destination.
  ///
  /// An authenticated user continues to Home. An unauthenticated user is sent
  /// to Auth. When no session dependency is installed (isolated widget tests),
  /// the previous direct Home behavior is preserved.
  Future<void> completeOnboarding() async {
    if (isCompleting.value) {
      return;
    }

    isCompleting.value = true;

    try {
      await _repository.markCompleted();
    } catch (_) {
      // A local write failure must not trap the user in onboarding. The flow
      // still completes for this session; a later launch may ask again if the
      // flag could not be persisted.
    }

    if (_isClosed) {
      return;
    }

    final sessionState = _sessionState;
    final route = sessionState == null
        ? AppRoutes.home
        : sessionState.isAuthenticated
        ? AppRoutes.home
        : AppRoutes.auth;

    Get.offAllNamed<void>(route);
  }

  @override
  void onClose() {
    _isClosed = true;
    pageController.dispose();
    super.onClose();
  }
}
