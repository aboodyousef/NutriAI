import 'package:get/get.dart';
import 'package:nutriai/app/bindings/meal_data_binding.dart';
import 'package:nutriai/core/firebase/firebase_bindings.dart';
import 'package:nutriai/core/network/network_bindings.dart';
import 'package:nutriai/core/security/security_bindings.dart';
import 'package:nutriai/core/storage/app_settings_store.dart';
import 'package:nutriai/features/auth/presentation/bindings/auth_binding.dart';
import 'package:nutriai/features/onboarding/presentation/bindings/onboarding_binding.dart';
import 'package:nutriai/features/profile/presentation/bindings/profile_binding.dart';

/// Registers dependencies that must exist before the first route is created.
///
/// Firebase services are app-wide infrastructure and are therefore registered
/// once here as permanent singletons. The authentication repository, session
/// controller, meal repository, and profile preference controller are also
/// app-wide because Splash, Home, Profile, and Meal Analysis consume the same
/// user-scoped data. Firebase itself is initialized by `main.dart` before this
/// binding runs. Feature-specific controllers still register in their feature
/// bindings.
class InitialBinding extends Bindings {
  InitialBinding({this.settingsStore});

  /// Production-provided local storage. When omitted, onboarding persistence
  /// falls back to an in-memory store for tests and storage failures.
  final AppSettingsStore? settingsStore;

  @override
  void dependencies() {
    final store = settingsStore;
    if (store != null) {
      Get.put<AppSettingsStore>(store, permanent: true);
    }

    OnboardingBinding.registerOnboardingDependencies();
    FirebaseBindings.register();
    CoreNetworkBindings.register();
    CoreSecurityBindings.register();
    AuthBinding.registerAuthDependencies();
    MealDataBinding.register();
    ProfileBinding.registerProfileDependencies(eager: true);
  }
}
