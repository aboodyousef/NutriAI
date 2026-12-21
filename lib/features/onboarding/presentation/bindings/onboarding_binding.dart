import 'package:get/get.dart';
import 'package:nutriai/core/storage/app_settings_store.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:nutriai/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:nutriai/features/onboarding/presentation/controllers/onboarding_controller.dart';

/// Dependency registration for the onboarding feature.
class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    registerOnboardingDependencies();

    final repository = Get.find<OnboardingRepository>();
    final sessionState = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;

    Get.lazyPut<OnboardingController>(
      () => OnboardingController(
        repository: repository,
        sessionState: sessionState,
      ),
    );
  }

  /// Registers the onboarding repository without requiring the onboarding route.
  ///
  /// Splash needs the completion flag before deciding where to send the user.
  /// A memory fallback keeps isolated widget tests and a storage-open failure
  /// from blocking startup.
  static void registerOnboardingDependencies() {
    if (!Get.isRegistered<AppSettingsStore>()) {
      Get.put<AppSettingsStore>(InMemoryAppSettingsStore(), permanent: true);
    }

    if (!Get.isRegistered<OnboardingRepository>()) {
      Get.lazyPut<OnboardingRepository>(
        () => OnboardingRepositoryImpl(Get.find<AppSettingsStore>()),
        fenix: true,
      );
    }
  }
}
