import 'package:get/get.dart';

import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/profile/presentation/controllers/profile_controller.dart';

import '../controllers/home_controller.dart';

/// Dependency registration for the Home feature.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    final authController = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;

    Get.lazyPut<HomeController>(() {
      final repository = Get.find<MealRepository>();

      return HomeController(
        authController: authController,
        mealRepository: repository,
        profileController: Get.isRegistered<ProfileController>()
            ? Get.find<ProfileController>()
            : null,
      );
    });
  }
}
