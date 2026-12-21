import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/storage/app_settings_store.dart';
import 'package:nutriai/features/onboarding/data/repositories/onboarding_repository_impl.dart';

void main() {
  group('OnboardingRepositoryImpl', () {
    test('defaults to incomplete for a new install', () async {
      final repository = OnboardingRepositoryImpl(InMemoryAppSettingsStore());

      expect(await repository.isCompleted(), isFalse);
    });

    test('persists completion for future repository instances', () async {
      final store = InMemoryAppSettingsStore();
      final firstRepository = OnboardingRepositoryImpl(store);

      await firstRepository.markCompleted();

      final nextLaunchRepository = OnboardingRepositoryImpl(store);
      expect(await nextLaunchRepository.isCompleted(), isTrue);
    });

    test('non-boolean stored values are treated as incomplete', () async {
      final store = InMemoryAppSettingsStore(<String, Object?>{
        OnboardingRepositoryImpl.onboardingCompletedKey: 'yes',
      });
      final repository = OnboardingRepositoryImpl(store);

      expect(await repository.isCompleted(), isFalse);
    });
  });
}
