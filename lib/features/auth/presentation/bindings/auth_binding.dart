import 'package:get/get.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firebase_bindings.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:nutriai/features/auth/domain/repositories/auth_repository.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';

/// Dependency registration for the Authentication feature.
///
/// The repository and session controller are app-wide because the Profile
/// section exposes account state and sign-out. The registration method is
/// idempotent so both the application bootstrap and the auth route can call it
/// without creating duplicate instances.
class AuthBinding extends Bindings {
  @override
  void dependencies() {
    registerAuthDependencies();
  }

  /// Registers auth dependencies without contacting Firebase.
  static void registerAuthDependencies() {
    FirebaseBindings.register();

    if (!Get.isRegistered<AuthRepository>()) {
      Get.lazyPut<AuthRepository>(
        () => AuthRepositoryImpl(
          authService: Get.find<FirebaseAuthService>(),
          firestoreService: Get.find<FirestoreService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<AuthController>()) {
      Get.lazyPut<AuthController>(() {
        return AuthController(repository: Get.find<AuthRepository>());
      }, fenix: true);
    }
  }
}
