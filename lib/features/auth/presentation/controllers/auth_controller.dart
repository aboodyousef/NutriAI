import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/core/firebase/exceptions/auth_exception.dart';
import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/domain/entities/auth_session.dart';
import 'package:nutriai/features/auth/domain/entities/auth_session_state.dart';
import 'package:nutriai/features/auth/domain/repositories/auth_repository.dart';
import 'package:nutriai/features/auth/presentation/models/auth_form_mode.dart';

/// Presentation state for authentication and the app-wide account session.
///
/// This controller is registered once by the application bootstrap because the
/// authentication screen, Profile account section, Home greeting, startup
/// policy, and profile header all consume the same session. It never talks to
/// Firebase directly.
class AuthController extends GetxController implements AuthSessionState {
  AuthController({required AuthRepository repository})
    : _repository = repository;

  static const String _genericErrorMessage =
      'Something went wrong. Please try again.';
  static const String _profileSyncErrorMessage =
      'Could not sync your profile. Check your connection and try again.';
  static const String _profileUpdateErrorMessage =
      'Could not update your profile. Check your connection and try again.';
  static const String _sessionRefreshErrorMessage =
      'Could not refresh your account session. Check your connection.';
  static const Duration _initialSessionTimeout = Duration(seconds: 6);

  final AuthRepository _repository;

  final Rx<AuthFormMode> formMode = AuthFormMode.signIn.obs;
  final Rxn<AuthUser> currentUser = Rxn<AuthUser>();
  final Rxn<AccountProfile> currentProfile = Rxn<AccountProfile>();
  final RxBool isSubmitting = false.obs;
  final RxBool isSigningOut = false.obs;
  final RxBool isSendingReset = false.obs;
  final RxBool isSyncingProfile = false.obs;
  final RxBool isProfileLoading = false.obs;
  final RxBool isUpdatingProfile = false.obs;
  final RxnString formError = RxnString();
  final RxnString formInfo = RxnString();
  final RxnString sessionError = RxnString();
  final RxnString profileError = RxnString();
  final RxBool profileSyncPending = false.obs;

  final Completer<void> _initialSessionCompleter = Completer<void>();

  StreamSubscription<AuthUser?>? _authSubscription;
  String? _profileAttemptUid;
  int _profileOperation = 0;
  bool _isClosed = false;

  bool get isSignUp => formMode.value == AuthFormMode.signUp;

  @override
  bool get isAuthenticated => currentUser.value != null;

  /// Profile-first display name with the authenticated account as fallback.
  String? get displayName {
    final profileName = currentProfile.value?.displayName.trim();
    if (profileName != null && profileName.isNotEmpty) {
      return profileName;
    }

    final authName = currentUser.value?.displayName?.trim();
    if (authName != null && authName.isNotEmpty) {
      return authName;
    }

    return null;
  }

  /// Profile-first email with the authenticated account as fallback.
  String? get email {
    final profileEmail = currentProfile.value?.email.trim();
    if (profileEmail != null && profileEmail.isNotEmpty) {
      return profileEmail;
    }

    final authEmail = currentUser.value?.email?.trim();
    if (authEmail != null && authEmail.isNotEmpty) {
      return authEmail;
    }

    return null;
  }

  String get avatarInitial {
    final name = displayName;
    return name == null || name.isEmpty
        ? 'N'
        : name.substring(0, 1).toUpperCase();
  }

  @override
  void onInit() {
    super.onInit();

    currentUser.value = _readCurrentUser();

    _authSubscription = _repository.authStateChanges.listen(
      (user) {
        unawaited(_handleAuthStateChange(user));
      },
      onError: (Object _) {
        _handleAuthStateError();
      },
    );
  }

  /// Waits for the first auth-state event and the initial profile attempt.
  ///
  /// The future completes even when profile loading fails, so Splash can route
  /// to Home with the authenticated account fallback and surface a retry state
  /// in Profile instead of hanging indefinitely.
  @override
  Future<void> waitForInitialSession({
    Duration timeout = _initialSessionTimeout,
  }) {
    if (_initialSessionCompleter.isCompleted) {
      return Future<void>.value();
    }

    return _initialSessionCompleter.future.timeout(timeout, onTimeout: () {});
  }

  /// Switches between sign-in and registration.
  void setFormMode(AuthFormMode mode) {
    if (isSubmitting.value || formMode.value == mode) {
      return;
    }

    formMode.value = mode;
    clearFormMessages();
  }

  /// Clears inline form and reset messages.
  void clearFormMessages() {
    formError.value = null;
    formInfo.value = null;
  }

  /// Clears the account-level error shown by the Profile section.
  void clearSessionError() {
    sessionError.value = null;
  }

  /// Signs in with [email] and [password].
  Future<bool> signIn({required String email, required String password}) {
    return _authenticate(
      () => _repository.signIn(email: email.trim(), password: password),
    );
  }

  /// Creates an account and prepares its profile document.
  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) {
    return _authenticate(
      () => _repository.signUp(
        email: email.trim(),
        password: password,
        displayName: displayName.trim(),
      ),
    );
  }

  /// Requests a password reset email.
  Future<bool> sendPasswordResetEmail({required String email}) async {
    if (isSendingReset.value) {
      return false;
    }

    isSendingReset.value = true;
    clearFormMessages();

    try {
      await _repository.sendPasswordResetEmail(email: email.trim());

      if (!_isClosed) {
        formInfo.value =
            'Password reset email sent. Check your inbox, including spam.';
      }

      return true;
    } on AuthException catch (error) {
      if (!_isClosed) {
        formError.value = error.message;
      }
      return false;
    } catch (_) {
      if (!_isClosed) {
        formError.value = _genericErrorMessage;
      }
      return false;
    } finally {
      if (!_isClosed) {
        isSendingReset.value = false;
      }
    }
  }

  /// Signs the current user out and clears all user-specific session state.
  Future<bool> signOut() async {
    if (isSigningOut.value) {
      return false;
    }

    isSigningOut.value = true;
    sessionError.value = null;

    try {
      await _repository.signOut();

      if (!_isClosed) {
        _clearSessionState();
      }

      return true;
    } on AuthException catch (error) {
      if (!_isClosed) {
        sessionError.value = error.message;
      }
      return false;
    } catch (_) {
      if (!_isClosed) {
        sessionError.value = _genericErrorMessage;
      }
      return false;
    } finally {
      if (!_isClosed) {
        isSigningOut.value = false;
      }
    }
  }

  /// Retries the secondary Firestore profile reconciliation step.
  ///
  /// Sign-up keeps the authenticated session when Firestore is unavailable, so
  /// the user can recover without signing out and in again. This is also used
  /// after a cold-start profile load failure.
  Future<bool> retryProfileSync() async {
    final user = currentUser.value;

    if (_isClosed ||
        user == null ||
        isSyncingProfile.value ||
        isSigningOut.value ||
        isProfileLoading.value) {
      return false;
    }

    isSyncingProfile.value = true;
    sessionError.value = null;
    profileError.value = null;

    try {
      final profile = await _repository.ensureUserProfile();

      if (!_isClosed && currentUser.value?.uid == user.uid) {
        _profileAttemptUid = user.uid;
        currentProfile.value = profile;
        profileSyncPending.value = profile == null;
        profileError.value = profile == null ? _profileSyncErrorMessage : null;
      }

      return profile != null;
    } on AuthException catch (error) {
      if (!_isClosed && currentUser.value?.uid == user.uid) {
        profileError.value = error.message;
      }
      return false;
    } catch (_) {
      if (!_isClosed && currentUser.value?.uid == user.uid) {
        profileError.value = _profileSyncErrorMessage;
      }
      return false;
    } finally {
      if (!_isClosed) {
        isSyncingProfile.value = false;
      }
    }
  }

  /// Updates the persisted profile display name.
  ///
  /// Firestore is the profile source of truth. The repository updates the
  /// Firebase Auth display name best-effort after the Firestore write succeeds.
  Future<bool> updateProfileDisplayName(String displayName) async {
    final user = currentUser.value;

    if (_isClosed || user == null || isUpdatingProfile.value) {
      return false;
    }

    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      _showProfileUpdateFailure('Enter a name before saving.');
      return false;
    }

    if (currentProfile.value?.displayName == trimmedName) {
      return true;
    }

    isUpdatingProfile.value = true;
    sessionError.value = null;

    try {
      final profile = await _repository.updateProfileDisplayName(trimmedName);

      if (profile == null) {
        throw const AuthException(
          type: AuthFailureType.unknown,
          message: _profileUpdateErrorMessage,
        );
      }

      if (!_isClosed && currentUser.value?.uid == user.uid) {
        currentProfile.value = profile;
        profileSyncPending.value = false;
        profileError.value = null;
      }

      return true;
    } on AuthException catch (error) {
      if (!_isClosed && currentUser.value?.uid == user.uid) {
        sessionError.value = error.message;
        _showProfileUpdateFailure(error.message);
      }
      return false;
    } catch (_) {
      if (!_isClosed && currentUser.value?.uid == user.uid) {
        sessionError.value = _profileUpdateErrorMessage;
        _showProfileUpdateFailure(_profileUpdateErrorMessage);
      }
      return false;
    } finally {
      if (!_isClosed) {
        isUpdatingProfile.value = false;
      }
    }
  }

  Future<bool> _authenticate(Future<AuthSession> Function() request) async {
    if (isSubmitting.value) {
      return false;
    }

    isSubmitting.value = true;
    clearFormMessages();

    late final AuthSession session;

    try {
      session = await request();
    } on AuthException catch (error) {
      if (!_isClosed) {
        formError.value = error.message;
      }
      return false;
    } catch (_) {
      if (!_isClosed) {
        formError.value = _genericErrorMessage;
      }
      return false;
    } finally {
      if (!_isClosed) {
        isSubmitting.value = false;
      }
    }

    if (_isClosed) {
      return false;
    }

    _profileOperation++;
    currentUser.value = session.user;
    _profileAttemptUid = session.user.uid;
    currentProfile.value = session.profile;
    isProfileLoading.value = false;
    profileSyncPending.value = !session.profileSynced;
    profileError.value = session.profileSynced
        ? null
        : _profileSyncErrorMessage;
    sessionError.value = null;
    formMode.value = AuthFormMode.signIn;
    _completeInitialSession();

    Get.offAllNamed<void>(AppRoutes.home);

    if (!session.profileSynced) {
      _showProfileSyncPendingNotice();
    }

    return true;
  }

  Future<void> _handleAuthStateChange(AuthUser? user) async {
    if (_isClosed) {
      return;
    }

    final previousUid = currentUser.value?.uid;
    currentUser.value = user;

    if (user == null) {
      _clearProfileState();
      sessionError.value = null;
      _completeInitialSession();
      return;
    }

    sessionError.value = null;

    if (previousUid != user.uid) {
      _clearProfileState();
    }

    // Sign-in/sign-up owns its profile reconciliation result. Ignoring the
    // auth-stream event while that request is in flight avoids a duplicate
    // Firestore read/create pass and the race between two profile results.
    if (isSubmitting.value) {
      return;
    }

    if (_profileAttemptUid == user.uid) {
      _completeInitialSession();
      return;
    }

    await _loadProfile(user);
  }

  Future<void> _loadProfile(AuthUser user) async {
    final operation = ++_profileOperation;
    isProfileLoading.value = true;
    profileError.value = null;

    AccountProfile? profile;
    String? error;

    try {
      profile = await _repository.ensureUserProfile();
    } on AuthException catch (failure) {
      error = failure.message;
    } catch (_) {
      error = _profileSyncErrorMessage;
    }

    if (_isClosed ||
        operation != _profileOperation ||
        currentUser.value?.uid != user.uid) {
      return;
    }

    _profileAttemptUid = user.uid;
    currentProfile.value = profile;
    profileSyncPending.value = profile == null;
    profileError.value = profile == null
        ? (error ?? _profileSyncErrorMessage)
        : null;
    isProfileLoading.value = false;

    _completeInitialSession();
  }

  void _handleAuthStateError() {
    if (_isClosed) {
      return;
    }

    final fallbackUser = currentUser.value ?? _readCurrentUser();
    if (fallbackUser != null) {
      if (currentUser.value == null) {
        currentUser.value = fallbackUser;
      }

      if (_profileAttemptUid != fallbackUser.uid && !isProfileLoading.value) {
        if (currentProfile.value == null) {
          profileSyncPending.value = true;
          profileError.value = _sessionRefreshErrorMessage;
        }
        unawaited(_loadProfile(fallbackUser));
      }
    }

    sessionError.value = _sessionRefreshErrorMessage;
    _completeInitialSession();
  }

  void _clearSessionState() {
    currentUser.value = null;
    _clearProfileState();
    formMode.value = AuthFormMode.signIn;
    sessionError.value = null;
    clearFormMessages();
    _completeInitialSession();
  }

  void _clearProfileState() {
    _profileOperation++;
    _profileAttemptUid = null;
    currentProfile.value = null;
    profileSyncPending.value = false;
    profileError.value = null;
    isProfileLoading.value = false;
    isUpdatingProfile.value = false;
  }

  void _completeInitialSession() {
    if (!_initialSessionCompleter.isCompleted) {
      _initialSessionCompleter.complete();
    }
  }

  AuthUser? _readCurrentUser() {
    try {
      return _repository.currentUser;
    } catch (_) {
      return null;
    }
  }

  void _showProfileSyncPendingNotice() {
    Get.snackbar(
      'Profile sync pending',
      'Your account is ready. We could not prepare your profile yet. '
          'Open Account in Profile to retry, or it will retry the next time '
          'you sign in.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.surfaceSecondary,
      colorText: AppColors.textPrimary,
      icon: const Icon(Icons.cloud_off_rounded, color: AppColors.warning),
      margin: const EdgeInsets.all(AppTheme.spaceLg),
      borderRadius: AppTheme.radiusMd,
      duration: const Duration(seconds: 4),
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutCubic,
      reverseAnimationCurve: Curves.easeInCubic,
    );
  }

  void _showProfileUpdateFailure(String message) {
    Get.snackbar(
      'Profile not updated',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.surfaceSecondary,
      colorText: AppColors.textPrimary,
      icon: const Icon(Icons.error_outline_rounded, color: AppColors.error),
      margin: const EdgeInsets.all(AppTheme.spaceLg),
      borderRadius: AppTheme.radiusMd,
      duration: const Duration(seconds: 3),
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutCubic,
      reverseAnimationCurve: Curves.easeInCubic,
    );
  }

  @override
  void onClose() {
    _isClosed = true;
    _profileOperation++;
    _completeInitialSession();
    unawaited(_authSubscription?.cancel());
    super.onClose();
  }
}
