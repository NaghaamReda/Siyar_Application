import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../home/presentation/home_providers.dart';
import '../../learning/presentation/learning_providers.dart';
import '../domain/achievement.dart';
import '../domain/achievement_evaluator.dart';
import '../domain/system_achievements.dart';
import '../domain/user_achievement.dart';

/// Presentation UI model representing an achievement with its current user status.
@immutable
class AchievementItemUiModel {
  final Achievement achievement;
  final UserAchievement userAchievement;

  const AchievementItemUiModel({
    required this.achievement,
    required this.userAchievement,
  });

  bool get isUnlocked => userAchievement.isUnlocked;
  DateTime? get unlockedAt => userAchievement.unlockedAt;
  int get progressValue => userAchievement.progressValue;
  int get targetValue => achievement.targetValue;

  double get progressFraction =>
      targetValue > 0 ? (progressValue / targetValue).clamp(0.0, 1.0) : 0.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AchievementItemUiModel &&
          achievement == other.achievement &&
          userAchievement == other.userAchievement;

  @override
  int get hashCode => Object.hash(achievement, userAchievement);
}

/// Reactive stream of achievement definitions from repository (Firestore + Isar + canonical baseline).
final achievementsStreamProvider = StreamProvider<List<Achievement>>((ref) {
  final repo = ref.watch(achievementRepositoryProvider);
  return repo.watchAchievements();
});

/// Provides the achievement definitions catalog (canonical system achievements + custom from Firestore).
/// Gracefully falls back to [SystemAchievements.all] before remote/local load completes.
final achievementsCatalogProvider = Provider<List<Achievement>>((ref) {
  final asyncAchievements = ref.watch(achievementsStreamProvider);
  final repoAchievements = asyncAchievements.asData?.value;
  if (repoAchievements == null || repoAchievements.isEmpty) {
    return SystemAchievements.all;
  }
  final map = <String, Achievement>{
    for (final a in SystemAchievements.all) a.id: a,
  };
  for (final a in repoAchievements) {
    map[a.id] = a;
  }
  return map.values.toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
});

/// Reactive stream of user achievements for active user.
final userAchievementsStreamProvider = StreamProvider<List<UserAchievement>>((
  ref,
) {
  final authState = ref.watch(authStateChangesProvider);
  final user = authState.asData?.value;
  if (user == null) {
    return Stream.value(const []);
  }

  final repo = ref.watch(achievementRepositoryProvider);
  return repo.watchUserAchievements(user.uid);
});

/// Fast lookup mapping canonical storyId to categoryIds.
final storyCategoryMappingProvider = Provider<Map<String, List<String>>>((ref) {
  final storiesAsync = ref.watch(watchPublishedStoriesProvider);
  final stories = storiesAsync.asData?.value ?? const [];
  return {for (final s in stories) s.id: s.categoryIds};
});

/// Combines catalog definitions with active user achievements and live progress into UI models.
final achievementsOverviewProvider =
    Provider<AsyncValue<List<AchievementItemUiModel>>>((ref) {
      final catalog = ref.watch(achievementsCatalogProvider);
      final userAchievementsAsync = ref.watch(userAchievementsStreamProvider);
      final progressAsync = ref.watch(userProgressStreamProvider);
      final learningProgressAsync = ref.watch(allUserLearningProgressProvider);
      final bookmarksAsync = ref.watch(userBookmarksMapProvider);
      final storyCategories = ref.watch(storyCategoryMappingProvider);

      if (userAchievementsAsync.isLoading && !userAchievementsAsync.hasValue) {
        return const AsyncValue.loading();
      }

      final existingUserAchievements =
          userAchievementsAsync.asData?.value ?? const [];
      final progressList = progressAsync.asData?.value ?? const [];
      final learningProgressList =
          learningProgressAsync.asData?.value ?? const [];
      final bookmarks = bookmarksAsync.asData?.value ?? const <String>{};

      // Pure, deterministic real-time evaluation
      final evaluationResult = AchievementEvaluator.evaluate(
        userProgressList: progressList,
        userLearningProgressList: learningProgressList,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: bookmarks,
        existingUserAchievements: existingUserAchievements,
        catalog: catalog,
      );

      final evaluatedMap = {
        for (final ua in evaluationResult.allAchievements) ua.achievementId: ua,
      };

      // Display active achievements, plus inactive ones if already unlocked by user
      final visibleDefinitions = catalog.where((def) {
        final ua = evaluatedMap[def.id];
        return def.isActive || (ua?.isUnlocked ?? false);
      }).toList();

      final uiModels = visibleDefinitions.map((def) {
        final ua =
            evaluatedMap[def.id] ??
            UserAchievement(
              achievementId: def.id,
              isUnlocked: false,
              progressValue: 0,
              targetValue: def.targetValue,
            );
        return AchievementItemUiModel(achievement: def, userAchievement: ua);
      }).toList();

      return AsyncValue.data(uiModels);
    });

/// Reactive count of unlocked achievements for current user.
final unlockedAchievementsCountProvider = Provider<int>((ref) {
  final overviewAsync = ref.watch(achievementsOverviewProvider);
  return overviewAsync.asData?.value.where((item) => item.isUnlocked).length ??
      0;
});

/// Grouped learning achievements overview provider.
final learningAchievementsOverviewProvider =
    Provider<AsyncValue<List<AchievementItemUiModel>>>((ref) {
      final overviewAsync = ref.watch(achievementsOverviewProvider);
      return overviewAsync.whenData(
        (items) => items
            .where((i) => i.achievement.group == Achievement.groupLearning)
            .toList(),
      );
    });

/// Grouped general stories achievements overview provider.
final generalAchievementsOverviewProvider =
    Provider<AsyncValue<List<AchievementItemUiModel>>>((ref) {
      final overviewAsync = ref.watch(achievementsOverviewProvider);
      return overviewAsync.whenData(
        (items) => items
            .where((i) => i.achievement.group == Achievement.groupGeneral)
            .toList(),
      );
    });

/// Global broadcast stream controller for lightweight achievement celebration events.
final _celebrationController = StreamController<Achievement>.broadcast();

/// Stream provider for listening to newly earned achievements across the app.
final achievementCelebrationStreamProvider = StreamProvider<Achievement>((ref) {
  return _celebrationController.stream;
});

/// Service managing achievement evaluation and persistence.
class AchievementsEvaluationService {
  final Ref ref;

  AchievementsEvaluationService(this.ref);

  /// Evaluates current authoritative progress, bookmarks, and categories.
  /// Persists newly unlocked achievements and updated progress counters.
  Future<List<UserAchievement>> evaluateAndPersist() async {
    final authState = ref.read(authStateChangesProvider);
    final user = authState.asData?.value;
    if (user == null) return const [];

    try {
      final progressRepo = ref.read(progressRepositoryProvider);
      final allProgress = await progressRepo.getAllProgress(user.uid);

      final learningProgressRepo = ref.read(learningProgressRepositoryProvider);
      final allLearningProgress = await learningProgressRepo.getAllProgress(
        user.uid,
      );

      final storyCategories = ref.read(storyCategoryMappingProvider);
      final bookmarks =
          ref.read(userBookmarksMapProvider).asData?.value ?? const {};

      final achievementRepo = ref.read(achievementRepositoryProvider);
      final existingUserAchievements = await achievementRepo
          .getUserAchievements(user.uid);

      final catalog = ref.read(achievementsCatalogProvider);
      final result = AchievementEvaluator.evaluate(
        userProgressList: allProgress,
        userLearningProgressList: allLearningProgress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: bookmarks,
        existingUserAchievements: existingUserAchievements,
        catalog: catalog,
      );

      // Loop & Idempotency Protection:
      // Persist newly unlocked achievements and trigger celebratory feedback
      if (result.newlyUnlockedAchievements.isNotEmpty) {
        final catalogMap = {for (final a in catalog) a.id: a};
        for (final newAch in result.newlyUnlockedAchievements) {
          await achievementRepo.saveUserAchievement(user.uid, newAch);
          final def = catalogMap[newAch.achievementId] ??
              SystemAchievements.byId[newAch.achievementId];
          if (def != null && !_celebrationController.isClosed) {
            _celebrationController.add(def);
          }
        }
      }

      return result.newlyUnlockedAchievements;
    } catch (_) {
      return const [];
    }
  }
}

/// Central provider for [AchievementsEvaluationService].
final achievementsEvaluationServiceProvider =
    Provider<AchievementsEvaluationService>((ref) {
      return AchievementsEvaluationService(ref);
    });
