import 'package:get/get.dart';

import 'package:nutriai/core/network/json_http_client.dart';
import 'package:nutriai/core/network/network_bindings.dart';
import 'package:nutriai/core/security/api_key_store.dart';
import 'package:nutriai/core/security/security_bindings.dart';
import 'package:nutriai/features/auth/presentation/bindings/auth_binding.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/meal_analysis/data/services/food_reference_cache.dart';
import 'package:nutriai/features/meal_analysis/data/services/gemini_food_recognition_provider.dart';
import 'package:nutriai/features/meal_analysis/data/services/meal_image_validator.dart';
import 'package:nutriai/features/meal_analysis/data/services/usda_food_data_central_repository.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_recognition_provider.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_reference_repository.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_storage.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_validator.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';

import '../controllers/meal_analysis_controller.dart';

/// Dependency registration for the Meal Analysis feature.
class MealAnalysisBinding extends Bindings {
  @override
  void dependencies() {
    CoreNetworkBindings.register();
    CoreSecurityBindings.register();
    AuthBinding.registerAuthDependencies();

    final httpClient = Get.find<JsonHttpClient>();
    final apiKeyStore = Get.find<ApiKeyStore>();

    if (!Get.isRegistered<FoodReferenceCache>()) {
      Get.put<FoodReferenceCache>(HiveFoodReferenceCache(), permanent: true);
    }

    if (!Get.isRegistered<FoodRecognitionProvider>()) {
      Get.put<FoodRecognitionProvider>(
        GeminiFoodRecognitionProvider(
          apiKeyStore: apiKeyStore,
          httpClient: httpClient,
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<FoodReferenceRepository>()) {
      Get.put<FoodReferenceRepository>(
        UsdaFoodDataCentralRepository(
          apiKeyStore: apiKeyStore,
          httpClient: httpClient,
          cache: Get.find<FoodReferenceCache>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<MealImageValidator>()) {
      Get.put<MealImageValidator>(
        const LocalMealImageValidator(),
        permanent: true,
      );
    }

    Get.lazyPut<MealAnalysisController>(() {
      return MealAnalysisController(
        recognitionProvider: Get.find<FoodRecognitionProvider>(),
        foodReferenceRepository: Get.find<FoodReferenceRepository>(),
        imageStorage: Get.find<MealImageStorage>(),
        imageValidator: Get.find<MealImageValidator>(),
        mealRepository: Get.find<MealRepository>(),
        authController: Get.isRegistered<AuthController>()
            ? Get.find<AuthController>()
            : null,
      );
    });
  }
}
