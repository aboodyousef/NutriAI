import 'package:get/get.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';

/// Registers the app-wide Firebase infrastructure exactly once.
///
/// The application bootstrap calls this before the first route. Feature
/// bindings that depend on Firebase also call it so isolated route tests and
/// previews do not need to duplicate the setup. Construction stays lazy with
/// respect to Firebase itself, so these singleton services can be registered
/// before `Firebase.initializeApp` has completed.
abstract final class FirebaseBindings {
  static void register() {
    if (!Get.isRegistered<FirebaseAuthService>()) {
      Get.put<FirebaseAuthService>(FirebaseAuthService(), permanent: true);
    }

    if (!Get.isRegistered<FirestoreService>()) {
      Get.put<FirestoreService>(FirestoreService(), permanent: true);
    }
  }
}
