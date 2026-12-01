import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_onboarding_repository.dart';
import '../domain/onboarding_repository.dart';

/// Provider exposing the active [OnboardingRepository].
///
/// Defaults to completed for existing test isolation; overridden in main.dart
/// with the initialized production repository.
final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  return LocalOnboardingRepository(defaultCompleted: true);
});

/// Reactive provider managing the onboarding completion state.
final hasCompletedOnboardingProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref.watch(onboardingRepositoryProvider).hasCompletedOnboarding;
  }

  /// Marks onboarding as permanently completed, persists to disk, and updates reactive state.
  Future<void> complete() async {
    await ref.read(onboardingRepositoryProvider).completeOnboarding();
    state = true;
  }

  /// Resets onboarding completion state (useful for QA / test reset).
  Future<void> reset() async {
    await ref.read(onboardingRepositoryProvider).resetOnboarding();
    state = false;
  }
}
