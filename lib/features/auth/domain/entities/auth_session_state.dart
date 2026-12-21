/// Read-only session information needed by startup and routing policy.
///
/// Keeping this small interface separate from the full `AuthController` lets
/// splash and onboarding depend on session state without knowing about form,
/// snackbar, or navigation concerns.
abstract interface class AuthSessionState {
  /// Whether Firebase Auth currently reports an authenticated user.
  bool get isAuthenticated;

  /// Waits for the first auth-state event and the initial profile attempt.
  ///
  /// The returned future completes even when the profile secondary sync fails.
  /// Implementations should apply [timeout] so startup cannot hang.
  Future<void> waitForInitialSession({
    Duration timeout = const Duration(seconds: 6),
  });
}
