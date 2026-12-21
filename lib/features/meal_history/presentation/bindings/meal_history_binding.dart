import 'package:get/get.dart';

import 'package:nutriai/features/auth/presentation/bindings/auth_binding.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/usecases/delete_meal_usecase.dart';
import 'package:nutriai/features/meal_history/presentation/controllers/meal_history_controller.dart';

/// Dependency registration for the Meal History feature.
class MealHistoryBinding extends Bindings {
  @override
  void dependencies() {
    AuthBinding.registerAuthDependencies();

    Get.lazyPut<MealHistoryController>(() {
      final repository = Get.find<MealRepository>();

      return MealHistoryController(
        repository: repository,
        deleteMealUseCase: Get.find<DeleteMealUseCase>(),
        authController: Get.isRegistered<AuthController>()
            ? Get.find<AuthController>()
            : null,
      );
    });
  }
}
