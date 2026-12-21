import 'package:flutter_test/flutter_test.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'package:nutriai/features/profile/presentation/controllers/profile_controller.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_profile_repository.dart';

void main() {
  group('ProfileController preferences and session lifecycle', () {
    late FakeAuthRepository authRepository;
    late FakeProfileRepository profileRepository;
    late AuthController authController;
    late ProfileController profileController;

    setUp(() async {
      authRepository = FakeAuthRepository(
        nextProfile: const AccountProfile(
          uid: 'user-1',
          email: 'ada@example.com',
          displayName: 'Ada',
        ),
      );
      profileRepository = FakeProfileRepository();
      authController = createAuthController(authRepository);
      authController.onInit();

      await authRepository.emitAuthState(
        const AuthUser(
          uid: 'user-1',
          email: 'ada@example.com',
          displayName: 'Auth Ada',
        ),
      );
      await authController.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );

      profileController = ProfileController(
        repository: profileRepository,
        authController: authController,
      );
      profileController.onInit();
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      profileController.onClose();
      authController.onClose();
      await authRepository.dispose();
    });

    test('loads saved preferences for the authenticated session', () async {
      profileRepository.seed(
        'user-1',
        const UserProfile(
          dietaryPattern: DietaryPattern.vegan,
          nutritionFocus: NutritionFocus.proteinAware,
          allergens: <String>['Peanuts'],
          activityLevel: ActivityLevel.veryActive,
          dailyTargets: DailyNutritionTargets(
            calories: 2200,
            proteinGrams: 140,
          ),
          languageCode: 'ar',
          notificationsEnabled: true,
        ),
      );

      await profileController.loadPreferences();

      expect(profileController.displayName, 'Ada');
      expect(profileController.email, 'ada@example.com');
      expect(profileController.avatarInitial, 'A');
      expect(
        profileController.currentProfile.dietaryPattern,
        DietaryPattern.vegan,
      );
      expect(
        profileController.currentProfile.nutritionFocus,
        NutritionFocus.proteinAware,
      );
      expect(profileController.currentProfile.allergens, <String>['Peanuts']);
      expect(
        profileController.currentProfile.activityLevel,
        ActivityLevel.veryActive,
      );
      expect(profileController.currentProfile.dailyTargets.calories, 2200);
      expect(profileController.currentProfile.dailyTargets.proteinGrams, 140);
      expect(profileController.language.value, 'ar');
      expect(profileController.notificationsEnabled.value, isTrue);
      expect(profileController.hasLoadedPreferences, isTrue);
    });

    test('persists preference changes for the signed-in user', () async {
      profileController.selectDietaryPattern(DietaryPattern.vegetarian);
      profileController.selectNutritionFocus(NutritionFocus.balanced);
      profileController.selectActivityLevel(ActivityLevel.moderatelyActive);
      profileController.setDailyNutritionTargets(
        const DailyNutritionTargets(calories: 2100, proteinGrams: 120),
      );
      profileController.toggleAllergen('Dairy');
      profileController.selectLanguage('ar');
      profileController.setNotificationsEnabled(true);

      await profileController.savePreferences();

      final saved = profileRepository.profileFor('user-1');
      expect(saved.dietaryPattern, DietaryPattern.vegetarian);
      expect(saved.nutritionFocus, NutritionFocus.balanced);
      expect(saved.activityLevel, ActivityLevel.moderatelyActive);
      expect(saved.dailyTargets.calories, 2100);
      expect(saved.dailyTargets.proteinGrams, 120);
      expect(saved.allergens, <String>['Dairy']);
      expect(saved.languageCode, 'ar');
      expect(saved.notificationsEnabled, isTrue);
    });

    test('clears preferences and loads the next account', () async {
      profileRepository.seed(
        'user-2',
        const UserProfile(dietaryPattern: DietaryPattern.omnivore),
      );
      profileController.selectDietaryPattern(DietaryPattern.vegan);
      await profileController.savePreferences();

      authRepository.nextProfile = const AccountProfile(
        uid: 'user-2',
        email: 'bea@example.com',
        displayName: 'Bea',
      );
      await authRepository.emitAuthState(
        const AuthUser(uid: 'user-2', email: 'bea@example.com'),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        profileController.currentProfile.dietaryPattern,
        DietaryPattern.omnivore,
      );
      expect(profileController.displayName, 'Bea');
      expect(profileController.email, 'bea@example.com');
    });

    test('clears preferences when the account signs out', () async {
      profileController.selectDietaryPattern(DietaryPattern.vegan);
      profileController.selectNutritionFocus(NutritionFocus.proteinAware);
      profileController.setNotificationsEnabled(true);
      profileController.selectLanguage('ar');
      await profileController.savePreferences();

      await authController.signOut();
      await Future<void>.delayed(Duration.zero);

      expect(
        profileController.currentProfile.dietaryPattern,
        DietaryPattern.notSpecified,
      );
      expect(
        profileController.currentProfile.nutritionFocus,
        NutritionFocus.notSpecified,
      );
      expect(profileController.currentProfile.allergens, isEmpty);
      expect(profileController.notificationsEnabled.value, isFalse);
      expect(profileController.language.value, 'en');
      expect(profileController.displayName, 'Guest');
      expect(profileController.email, isNull);
      expect(profileController.isSignedIn, isFalse);
    });

    test('exposes a save error and retries the current snapshot', () async {
      profileRepository.failSaves = true;
      profileController.selectDietaryPattern(DietaryPattern.pescatarian);
      await profileController.savePreferences();

      expect(profileController.errorMessage.value, isNotNull);

      profileRepository.failSaves = false;
      await profileController.retryPreferences();

      expect(profileController.errorMessage.value, isNull);
      expect(
        profileRepository.profileFor('user-1').dietaryPattern,
        DietaryPattern.pescatarian,
      );
    });

    test('does not overwrite saved preferences after a failed load', () async {
      profileController.onClose();
      profileRepository = FakeProfileRepository(failLoads: true);
      profileRepository.seed(
        'user-1',
        const UserProfile(
          dietaryPattern: DietaryPattern.vegan,
          nutritionFocus: NutritionFocus.proteinAware,
          dailyTargets: DailyNutritionTargets(calories: 2300),
        ),
      );

      profileController = ProfileController(
        repository: profileRepository,
        authController: authController,
      );
      profileController.onInit();
      await profileController.loadPreferences();

      expect(profileController.canEditPreferences, isFalse);

      profileController.selectDietaryPattern(DietaryPattern.omnivore);
      profileController.setDailyNutritionTargets(
        const DailyNutritionTargets(calories: 1200),
      );
      await profileController.savePreferences();

      expect(profileRepository.saveCount, 0);
      expect(
        profileRepository.profileFor('user-1').dietaryPattern,
        DietaryPattern.vegan,
      );
      expect(
        profileRepository.profileFor('user-1').dailyTargets.calories,
        2300,
      );
    });
  });
}
