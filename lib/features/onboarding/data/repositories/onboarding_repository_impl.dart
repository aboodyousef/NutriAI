import 'package:nutriai/core/storage/app_settings_store.dart';
import 'package:nutriai/features/onboarding/domain/repositories/onboarding_repository.dart';

/// Local onboarding flag backed by the app settings store.
class OnboardingRepositoryImpl implements OnboardingRepository {
  const OnboardingRepositoryImpl(this._store);

  static const String onboardingCompletedKey = 'onboarding.completed';

  final AppSettingsStore _store;

  @override
  Future<bool> isCompleted() async {
    try {
      return await _store.getBool(onboardingCompletedKey) ?? false;
    } catch (_) {
      // A storage read failure must not block startup. Treating the flow as
      // incomplete is the safe fallback because onboarding is non-destructive.
      return false;
    }
  }

  @override
  Future<void> markCompleted() {
    return _store.setBool(onboardingCompletedKey, true);
  }
}
