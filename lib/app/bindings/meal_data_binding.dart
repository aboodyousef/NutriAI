import 'package:get/get.dart';
import 'package:nutriai/core/firebase/firebase_auth_service.dart';
import 'package:nutriai/core/firebase/firebase_bindings.dart';
import 'package:nutriai/core/firebase/firestore_service.dart';
import 'package:nutriai/features/meal_analysis/data/repositories/firebase_meal_image_storage.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_storage.dart';
import 'package:nutriai/features/meal_history/data/repositories/meal_repository_impl.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_image_cleaner.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/usecases/delete_meal_usecase.dart';

/// App-level composition for meal persistence shared by Home, History and
/// Analysis. Feature route bindings only resolve these dependencies.
abstract final class MealDataBinding {
  static void register() {
    FirebaseBindings.register();

    if (!Get.isRegistered<MealRepository>()) {
      Get.put<MealRepository>(
        MealRepositoryImpl(
          authService: Get.find<FirebaseAuthService>(),
          firestoreService: Get.find<FirestoreService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<MealImageStorage>()) {
      final storage = FirebaseMealImageStorage();
      Get.put<MealImageStorage>(storage, permanent: true);
      Get.put<MealImageCleaner>(storage, permanent: true);
    } else if (!Get.isRegistered<MealImageCleaner>()) {
      final storage = Get.find<MealImageStorage>();
      if (storage is MealImageCleaner) {
        Get.put<MealImageCleaner>(storage as MealImageCleaner, permanent: true);
      }
    }

    if (!Get.isRegistered<DeleteMealUseCase>()) {
      Get.lazyPut<DeleteMealUseCase>(
        () => DeleteMealUseCase(
          Get.find<MealRepository>(),
          imageCleaner: Get.isRegistered<MealImageCleaner>()
              ? Get.find<MealImageCleaner>()
              : null,
        ),
        fenix: true,
      );
    }
  }
}
