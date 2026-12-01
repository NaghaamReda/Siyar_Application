/// Contract for tracking and persisting the first-launch onboarding state.
abstract class OnboardingRepository {
  /// Whether the user has previously completed or skipped onboarding.
  bool get hasCompletedOnboarding;

  /// Initializes the local state from persistent storage and applies upgrade migrations.
  Future<void> init();

  /// Marks onboarding as permanently completed and persists the state.
  Future<void> completeOnboarding();

  /// Resets the onboarding state (primarily for testing and QA resetting).
  Future<void> resetOnboarding();
}
