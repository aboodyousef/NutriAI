import 'package:get/get.dart';

import 'package:nutriai/features/ai_assistant/data/repositories/ai_assistant_repository_impl.dart';
import 'package:nutriai/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:nutriai/features/ai_assistant/presentation/controllers/ai_assistant_controller.dart';

/// Dependency registration for the AI Nutrition Assistant feature.
class AiAssistantBinding extends Bindings {
  @override
  void dependencies() {
    const AiAssistantRepository repository = AiAssistantRepositoryImpl();

    Get.lazyPut<AiAssistantController>(
      () => AiAssistantController(repository: repository),
    );
  }
}
