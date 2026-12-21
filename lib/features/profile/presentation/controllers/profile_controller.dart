import 'dart:async';

import 'package:get/get.dart';

import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'package:nutriai/features/profile/domain/repositories/profile_repository.dart';

/// Presentation state for the Profile & Personalization screen.
///
/// Account identity comes from the app-wide auth session. Preferences are
/// loaded from and saved to the authenticated user's Firestore profile document
/// and are cleared whenever the account changes or signs out.
class ProfileController extends GetxController {
  ProfileController({
    required ProfileRepository repository,
    AuthController? authController,
  }) : _repository = repository,
       _authController = authController,
       _sessionUid = authController?.currentUser.value?.uid;

  final ProfileRepository _repository;
  final AuthController? _authController;

  final Rx<UserProfile> profile = const UserProfile().obs;
  final RxBool notificationsEnabled = false.obs;
  final RxString language = 'en'.obs;
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final Rxn<String> errorMessage = Rxn<String>();

  static const String englishLanguageCode = 'en';
  static const String arabicLanguageCode = 'ar';

  Worker? _sessionWorker;
  String? _sessionUid;
  bool _isClosed = false;
  bool _hasLoaded = false;
  int _loadOperation = 0;
  int _pendingSaves = 0;
  Future<void> _saveChain = Future<void>.value();
  _ProfileOperation? _lastFailedOperation;

  UserProfile get currentProfile => profile.value;

  /// Whether a real account is available for preference persistence.
  bool get isSignedIn => _authController?.isAuthenticated ?? false;

  /// Whether the current session's preferences have been loaded once.
  bool get hasLoadedPreferences => _hasLoaded;

  /// Whether preference controls may change the persisted snapshot.
  ///
  /// Edits are blocked until the signed-in account's saved preferences have
  /// been read. Without this guard, a failed load followed by an edit would
  /// overwrite every remote preference with the local safe defaults.
  bool get canEditPreferences =>
      !isLoading.value && (!isSignedIn || _hasLoaded);

  /// Account display name with a neutral fallback for guests and nameless
  /// authenticated accounts.
  String get displayName {
    final name = _authController?.displayName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }

    return isSignedIn ? 'NutriAI member' : 'Guest';
  }

  /// Account email, or `null` when no real address is available.
  String? get email => _authController?.email;

  String get avatarInitial {
    final name = displayName.trim();
    return name.isEmpty ? 'N' : name.substring(0, 1).toUpperCase();
  }

  @override
  void onInit() {
    super.onInit();

    final authController = _authController;
    if (authController == null) {
      return;
    }

    _sessionUid = authController.currentUser.value?.uid;
    _sessionWorker = ever(authController.currentUser, (user) {
      final nextUid = user?.uid;

      if (nextUid == _sessionUid) {
        return;
      }

      _sessionUid = nextUid;
      _handleSessionChange();
    });

    if (_sessionUid != null) {
      unawaited(loadPreferences());
    }
  }

  @override
  void onClose() {
    _isClosed = true;
    _sessionWorker?.dispose();
    _sessionWorker = null;
    _loadOperation += 1;
    super.onClose();
  }

  /// Loads the current session's saved preferences.
  Future<void> loadPreferences() async {
    final uid = _sessionUid;

    if (_isClosed || uid == null) {
      return;
    }

    final operation = ++_loadOperation;
    isLoading.value = true;
    errorMessage.value = null;
    _lastFailedOperation = null;

    try {
      final loaded = await _repository.loadPreferences(uid);

      if (!_isCurrent(uid, operation)) {
        return;
      }

      _applyPreferences(loaded);
      _hasLoaded = true;
    } catch (error) {
      if (!_isCurrent(uid, operation)) {
        return;
      }

      errorMessage.value = _messageFor(
        error,
        fallback: 'Could not load your saved preferences.',
      );
      _lastFailedOperation = _ProfileOperation.load;
    } finally {
      if (_isCurrent(uid, operation)) {
        isLoading.value = false;
      }
    }
  }

  /// Persists the current preference snapshot for the active account.
  Future<void> savePreferences() {
    final uid = _sessionUid;

    if (_isClosed || uid == null || !canEditPreferences) {
      return Future<void>.value();
    }

    final snapshot = currentProfile;
    final completer = Completer<void>();
    final previous = _saveChain;
    _saveChain = completer.future;
    _pendingSaves += 1;
    isSaving.value = true;

    () async {
      try {
        // Preserve write order while allowing rapid chip selections.
        try {
          await previous;
        } catch (_) {
          // A previous failure was already surfaced; the newest snapshot should
          // still be attempted.
        }

        if (_isClosed || uid != _sessionUid) {
          return;
        }

        try {
          await _repository.savePreferences(uid, snapshot);

          if (uid == _sessionUid && !_isClosed) {
            errorMessage.value = null;
            _lastFailedOperation = null;
          }
        } catch (error) {
          if (uid == _sessionUid && !_isClosed) {
            errorMessage.value = _messageFor(
              error,
              fallback: 'Could not save your preferences.',
            );
            _lastFailedOperation = _ProfileOperation.save;
          }
        }
      } finally {
        _pendingSaves -= 1;

        if (_pendingSaves <= 0) {
          _pendingSaves = 0;
          isSaving.value = false;
        }

        completer.complete();
      }
    }();

    return completer.future;
  }

  /// Retries whichever preference operation failed most recently.
  Future<void> retryPreferences() {
    if (_lastFailedOperation == _ProfileOperation.save) {
      return savePreferences();
    }

    return loadPreferences();
  }

  /// Sends a profile name edit to the app-wide account session.
  void updateDisplayName(String name) {
    final authController = _authController;
    if (authController == null || !isSignedIn) {
      return;
    }

    unawaited(authController.updateProfileDisplayName(name));
  }

  /// Updates the personally supplied age, when the user provides one.
  void updateAge(int? age) {
    if (!canEditPreferences) {
      return;
    }

    profile.value = currentProfile.copyWith(age: age);
    unawaited(_persistIfSignedIn());
  }

  /// Stores a personally chosen dietary pattern.
  void selectDietaryPattern(DietaryPattern pattern) {
    if (!canEditPreferences) {
      return;
    }

    profile.value = currentProfile.copyWith(dietaryPattern: pattern);
    unawaited(_persistIfSignedIn());
  }

  /// Stores a personally chosen nutrition focus / dietary goal.
  void selectNutritionFocus(NutritionFocus nutritionFocus) {
    if (!canEditPreferences) {
      return;
    }

    profile.value = currentProfile.copyWith(nutritionFocus: nutritionFocus);
    unawaited(_persistIfSignedIn());
  }

  /// Stores a personally chosen activity level.
  void selectActivityLevel(ActivityLevel activityLevel) {
    if (!canEditPreferences) {
      return;
    }

    profile.value = currentProfile.copyWith(activityLevel: activityLevel);
    unawaited(_persistIfSignedIn());
  }

  /// Stores optional daily nutrition targets.
  void setDailyNutritionTargets(DailyNutritionTargets targets) {
    if (!canEditPreferences) {
      return;
    }

    profile.value = currentProfile.copyWith(dailyTargets: targets);
    unawaited(_persistIfSignedIn());
  }

  /// Removes every configured daily nutrition target.
  void clearDailyNutritionTargets() {
    if (!canEditPreferences) {
      return;
    }

    profile.value = currentProfile.copyWith(
      dailyTargets: const DailyNutritionTargets(),
    );
    unawaited(_persistIfSignedIn());
  }

  /// Clears self-reported allergies, meaning no known allergies.
  void setNoKnownAllergies() {
    if (!canEditPreferences) {
      return;
    }

    profile.value = currentProfile.copyWith(allergens: const <String>[]);
    unawaited(_persistIfSignedIn());
  }

  /// Adds or removes a self-reported allergen.
  void toggleAllergen(String allergen) {
    if (!canEditPreferences) {
      return;
    }

    final currentAllergens = List<String>.of(currentProfile.allergens);
    final nextAllergens = currentAllergens.contains(allergen)
        ? currentAllergens.where((name) => name != allergen).toList()
        : <String>[...currentAllergens, allergen];

    profile.value = currentProfile.copyWith(allergens: nextAllergens);
    unawaited(_persistIfSignedIn());
  }

  /// Updates the display language preference.
  void selectLanguage(String languageCode) {
    if (!canEditPreferences) {
      return;
    }

    language.value = languageCode;
    profile.value = currentProfile.copyWith(languageCode: languageCode);
    unawaited(_persistIfSignedIn());
  }

  /// Updates the notification preference.
  void setNotificationsEnabled(bool enabled) {
    if (!canEditPreferences) {
      return;
    }

    notificationsEnabled.value = enabled;
    profile.value = currentProfile.copyWith(notificationsEnabled: enabled);
    unawaited(_persistIfSignedIn());
  }

  bool _isCurrent(String uid, int operation) {
    return !_isClosed && uid == _sessionUid && operation == _loadOperation;
  }

  void _handleSessionChange() {
    _resetSessionPreferences();

    if (_sessionUid != null) {
      unawaited(loadPreferences());
    }
  }

  void _resetSessionPreferences() {
    _loadOperation += 1;
    _hasLoaded = false;
    isLoading.value = false;
    isSaving.value = false;
    errorMessage.value = null;
    _lastFailedOperation = null;
    profile.value = const UserProfile();
    notificationsEnabled.value = false;
    language.value = englishLanguageCode;
  }

  void _applyPreferences(UserProfile loaded) {
    profile.value = loaded;
    notificationsEnabled.value = loaded.notificationsEnabled;
    language.value = loaded.languageCode;
  }

  Future<void> _persistIfSignedIn() {
    if (_sessionUid == null) {
      return Future<void>.value();
    }

    return savePreferences();
  }

  String _messageFor(Object error, {required String fallback}) {
    if (error is FirestoreException && error.message.trim().isNotEmpty) {
      return error.message;
    }

    return fallback;
  }
}

enum _ProfileOperation { load, save }
