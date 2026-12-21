import 'package:get/get.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firebase_bindings.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/features/auth/presentation/bindings/auth_binding.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';

import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/repositories/profile_repository.dart';
import '../controllers/profile_controller.dart';

/// Dependency registration for the Profile & Personalization feature.
///
/// The preference repository and controller are app-wide so saved preferences
/// are loaded as soon as a cold-start session is restored, not only when the
/// Profile screen is first opened.
class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
  }

  /// Registers profile dependencies without contacting Firestore.
  ///
  /// When [eager] is true the controller is created immediately so it can start
  /// loading the restored session's preferences during application bootstrap.
  static void registerProfileDependencies({bool eager = false}) {
    FirebaseBindings.register();
    AuthBinding.registerAuthDependencies();

    if (!Get.isRegistered<ProfileRepository>()) {
      Get.lazyPut<ProfileRepository>(
        () => ProfileRepositoryImpl(
          authService: Get.find<FirebaseAuthService>(),
          firestoreService: Get.find<FirestoreService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ProfileController>()) {
      Get.lazyPut<ProfileController>(() {
        final repository = Get.find<ProfileRepository>();

        return ProfileController(
          repository: repository,
          authController: Get.find<AuthController>(),
        );
      }, fenix: true);
    }

    if (eager) {
      Get.find<ProfileController>();
    }
  }
}
