import 'package:get/get.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../onboarding/domain/repositories/onboarding_repository.dart';
import '../../../onboarding/presentation/bindings/onboarding_binding.dart';
import '../controllers/splash_controller.dart';

/// Dependency registration for the splash feature.
class SplashBinding extends Bindings {
  @override
  void dependencies() {
    OnboardingBinding.registerOnboardingDependencies();

    final onboardingRepository = Get.find<OnboardingRepository>();
    final sessionState = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;

    Get.lazyPut<SplashController>(
      () => SplashController(
        repository: onboardingRepository,
        sessionState: sessionState,
      ),
    );
  }
}
