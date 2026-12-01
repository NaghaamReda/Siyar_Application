import 'dart:math';

import '../../learning/domain/user_learning_progress.dart';
import '../../progress/domain/user_progress.dart';
import 'achievement.dart';
import 'achievement_condition.dart';
import 'system_achievements.dart';
import 'user_achievement.dart';

/// Result emitted by [AchievementEvaluator].
class AchievementEvaluationResult {
  /// All user achievement records corresponding to the catalog.
  final List<UserAchievement> allAchievements;

  /// Subset of achievements that transitioned from locked to unlocked during this evaluation.
  final List<UserAchievement> newlyUnlockedAchievements;

  /// Count of achievements currently unlocked.
  final int totalUnlockedCount;

  /// Total number of achievements in catalog.
  final int totalAchievementsCount;

  const AchievementEvaluationResult({
    required this.allAchievements,
    required this.newlyUnlockedAchievements,
    required this.totalUnlockedCount,
    required this.totalAchievementsCount,
  });
}

/// Pure, deterministic, condition-driven, and idempotent evaluator for Siyar Al-Sahaba achievements.
///
/// Guaranteed Properties:
/// 1. Pure & Independent: No UI, Isar, or Firebase runtime dependencies.
/// 2. Deterministic: Given the same inputs, always produces identical results.
/// 3. Idempotent: Repeated evaluation yields identical state and empty [newlyUnlockedAchievements].
/// 4. Monotonic: Once unlocked, an achievement is never revoked. Progress counters never decrease.
/// 5. Timestamp Protection: Original [UserAchievement.unlockedAt] timestamps are strictly preserved.
/// 6. Condition-Driven: Evaluates structured conditions (domain, metric, operator, target, filter).
/// 7. Disabled Safe: Inactive achievements cannot be newly earned, but existing earned state is preserved.
class AchievementEvaluator {
  const AchievementEvaluator._();

  /// Canonical 6 categories for validation and exploration tracking.
  static const Set<String> canonicalCategories = {
    'kholafa',
    'muhajir',
    'ansar',
    'qadah',
    'ulama',
    'nisaa',
  };

  /// Evaluates achievement progression against authoritative user progress.
  static AchievementEvaluationResult evaluate({
    required List<UserProgress> userProgressList,
    List<UserLearningProgress> userLearningProgressList = const [],
    required Map<String, List<String>> storyCategoriesMap,
    Map<String, String> lessonCategoryMap = const {},
    required Set<String> bookmarkedStoryIds,
    required List<UserAchievement> existingUserAchievements,
    DateTime? evaluationTime,
    List<Achievement> catalog = SystemAchievements.all,
  }) {
    final now = (evaluationTime ?? DateTime.now()).toUtc();
    final existingMap = {
      for (final ua in existingUserAchievements) ua.achievementId: ua,
    };

    // 1. Authoritative set of completed story IDs
    final completedStoryIds = userProgressList
        .where((p) => p.isCompleted)
        .map((p) => p.storyId)
        .toSet();

    final totalCompletedCount = completedStoryIds.length;

    // 2. Count completed stories per category
    final categoryCompletedCounts = <String, int>{};
    for (final cat in canonicalCategories) {
      categoryCompletedCounts[cat] = 0;
    }

    final exploredCategories = <String>{};

    for (final storyId in completedStoryIds) {
      final categories = storyCategoriesMap[storyId] ?? const <String>[];
      for (final catId in categories) {
        if (canonicalCategories.contains(catId)) {
          categoryCompletedCounts[catId] =
              (categoryCompletedCounts[catId] ?? 0) + 1;
          exploredCategories.add(catId);
        }
      }
    }

    final totalExploredCategories = exploredCategories.length;
    final totalBookmarksCount = bookmarkedStoryIds.length;

    // 3. Authoritative Children's Learning Metrics
    final completedLearningLessonsCount = userLearningProgressList
        .where((p) => p.isVideoCompleted)
        .map((p) => p.lessonId)
        .toSet()
        .length;

    // Count completed learning lessons per category if mapping is available
    final learningCategoryCompletedCounts = <String, int>{};
    for (final lp
        in userLearningProgressList.where((p) => p.isVideoCompleted)) {
      final catId = lessonCategoryMap[lp.lessonId];
      if (catId != null) {
        learningCategoryCompletedCounts[catId] =
            (learningCategoryCompletedCounts[catId] ?? 0) + 1;
      }
    }

    final totalPassedQuizzesCount = userLearningProgressList.fold<int>(
      0,
      (sum, p) => sum + p.passedAttemptsCount,
    );

    final totalHighScoreQuizzesCount = userLearningProgressList.fold<int>(
      0,
      (sum, p) => sum + p.highScoreAttemptsCount,
    );

    final totalPerfectQuizzesCount = userLearningProgressList
        .where((p) => (p.bestScore ?? 0) >= 10 || (p.latestScore ?? 0) >= 10)
        .length;

    final hasPerfectScore = totalPerfectQuizzesCount > 0;

    // 4. Evaluate each achievement definition
    final allResults = <UserAchievement>[];
    final newlyUnlocked = <UserAchievement>[];

    for (final def in catalog) {
      final existing = existingMap[def.id];
      final rawProgress = _computeProgressForAchievement(
        achievement: def,
        totalCompletedStories: totalCompletedCount,
        categoryCompletedCounts: categoryCompletedCounts,
        totalExploredCategories: totalExploredCategories,
        totalBookmarks: totalBookmarksCount,
        completedLearningLessons: completedLearningLessonsCount,
        learningCategoryCompletedCounts: learningCategoryCompletedCounts,
        totalPassedQuizzes: totalPassedQuizzesCount,
        totalHighScoreQuizzes: totalHighScoreQuizzesCount,
        totalPerfectQuizzes: totalPerfectQuizzesCount,
        hasPerfectScore: hasPerfectScore,
      );

      // Monotonic guarantee: progress counter never decreases
      final progressValue = existing != null
          ? max(existing.progressValue, rawProgress)
          : rawProgress;

      // Condition operator evaluation
      final condition = def.effectiveCondition;
      final bool conditionSatisfied;
      if (condition.op == AchievementCondition.opEq) {
        conditionSatisfied = progressValue == def.targetValue;
      } else {
        conditionSatisfied = progressValue >= def.targetValue;
      }

      // Unlocking check:
      // Active definition satisfying condition OR previously unlocked (monotonic preservation)
      final wasAlreadyUnlocked = existing != null && existing.isUnlocked;
      final requirementSatisfied = def.isActive && conditionSatisfied;
      final isUnlocked = wasAlreadyUnlocked || requirementSatisfied;

      // Timestamp preservation: preserve existing unlock time; assign evaluation time only if newly unlocked
      final DateTime? unlockedAt;
      if (wasAlreadyUnlocked) {
        unlockedAt = existing.unlockedAt;
      } else if (requirementSatisfied) {
        unlockedAt = now;
      } else {
        unlockedAt = null;
      }

      final evaluated = UserAchievement(
        achievementId: def.id,
        isUnlocked: isUnlocked,
        unlockedAt: unlockedAt,
        progressValue: min(progressValue, def.targetValue),
        targetValue: def.targetValue,
      );

      allResults.add(evaluated);

      // Newly unlocked: transitioned from false to true in this run
      if (!wasAlreadyUnlocked && isUnlocked) {
        newlyUnlocked.add(evaluated);
      }
    }

    final totalUnlockedCount = allResults.where((a) => a.isUnlocked).length;

    return AchievementEvaluationResult(
      allAchievements: allResults,
      newlyUnlockedAchievements: newlyUnlocked,
      totalUnlockedCount: totalUnlockedCount,
      totalAchievementsCount: catalog.length,
    );
  }

  static int _computeProgressForAchievement({
    required Achievement achievement,
    required int totalCompletedStories,
    required Map<String, int> categoryCompletedCounts,
    required int totalExploredCategories,
    required int totalBookmarks,
    required int completedLearningLessons,
    required Map<String, int> learningCategoryCompletedCounts,
    required int totalPassedQuizzes,
    required int totalHighScoreQuizzes,
    required int totalPerfectQuizzes,
    required bool hasPerfectScore,
  }) {
    final condition = achievement.effectiveCondition;

    switch (condition.metric) {
      case AchievementCondition.metricCompletedStories:
        if (condition.filter != null &&
            condition.filter != 'all' &&
            condition.filter!.isNotEmpty) {
          return categoryCompletedCounts[condition.filter] ?? 0;
        }
        return totalCompletedStories;

      case AchievementCondition.metricCategoryCompletion:
        final cat = condition.filter ?? '';
        return categoryCompletedCounts[cat] ?? 0;

      case AchievementCondition.metricCategoryExplorer:
        return totalExploredCategories;

      case AchievementCondition.metricBookmarkedStories:
        return totalBookmarks;

      case AchievementCondition.metricCompletedLessons:
        if (condition.filter != null &&
            condition.filter != 'all' &&
            condition.filter!.isNotEmpty) {
          return learningCategoryCompletedCounts[condition.filter] ?? 0;
        }
        return completedLearningLessons;

      case AchievementCondition.metricPassedQuizzes:
        return totalPassedQuizzes;

      case AchievementCondition.metricPerfectQuizzes:
        return totalPerfectQuizzes > 0
            ? totalPerfectQuizzes
            : (hasPerfectScore ? 1 : 0);

      case AchievementCondition.metricHighScoreQuizzes:
        return totalHighScoreQuizzes;

      default:
        return _fallbackProgressByLegacyId(
          achievementId: achievement.id,
          totalCompletedStories: totalCompletedStories,
          categoryCompletedCounts: categoryCompletedCounts,
          totalExploredCategories: totalExploredCategories,
          totalBookmarks: totalBookmarks,
          completedLearningLessons: completedLearningLessons,
          totalPassedQuizzes: totalPassedQuizzes,
          totalHighScoreQuizzes: totalHighScoreQuizzes,
          hasPerfectScore: hasPerfectScore,
        );
    }
  }

  static int _fallbackProgressByLegacyId({
    required String achievementId,
    required int totalCompletedStories,
    required Map<String, int> categoryCompletedCounts,
    required int totalExploredCategories,
    required int totalBookmarks,
    required int completedLearningLessons,
    required int totalPassedQuizzes,
    required int totalHighScoreQuizzes,
    required bool hasPerfectScore,
  }) {
    switch (achievementId) {
      // Reading Milestones
      case 'first_story':
      case 'stories_5':
      case 'stories_10':
      case 'stories_25':
      case 'stories_50':
      case 'all_stories':
        return totalCompletedStories;

      // Category Milestones
      case 'kholafa_complete':
        return categoryCompletedCounts['kholafa'] ?? 0;

      case 'category_explorer':
        return totalExploredCategories;

      case 'sahabiyat_reader':
        return categoryCompletedCounts['nisaa'] ?? 0;

      case 'ansar_reader':
        return categoryCompletedCounts['ansar'] ?? 0;

      case 'muhajir_reader':
        return categoryCompletedCounts['muhajir'] ?? 0;

      case 'qadah_reader':
        return categoryCompletedCounts['qadah'] ?? 0;

      case 'ulama_reader':
        return categoryCompletedCounts['ulama'] ?? 0;

      // Bookmark Milestones
      case 'first_bookmark':
        return totalBookmarks;

      // Children's Learning Milestones
      case 'learning_lesson_first':
      case 'learning_lessons_3':
      case 'learning_lessons_5':
      case 'learning_lessons_10':
        return completedLearningLessons;

      case 'learning_quizzes_passed_5':
        return totalPassedQuizzes;

      case 'learning_quiz_perfect_score':
        return hasPerfectScore ? 1 : 0;

      case 'learning_quiz_high_scores_5':
        return totalHighScoreQuizzes;

      default:
        return 0;
    }
  }
}
