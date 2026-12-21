/// Contract for locally persisted onboarding state.
abstract interface class OnboardingRepository {
  /// Whether the user has completed the onboarding flow.
  Future<bool> isCompleted();

  /// Marks onboarding as complete for future cold starts.
  Future<void> markCompleted();
}
