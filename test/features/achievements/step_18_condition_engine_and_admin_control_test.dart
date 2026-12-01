import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/achievements/data/firestore/achievement_dto.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_condition.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_evaluator.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';

void main() {
  group('STEP 18 — Achievement Engine & Condition Model Unit Tests', () {
    final evalTime = DateTime.utc(2026, 10, 14, 12, 0);

    final storyCategories = <String, List<String>>{
      'abu-bakr': ['kholafa', 'muhajir'],
      'omar': ['kholafa', 'muhajir'],
      'othman': ['kholafa', 'muhajir'],
      'ali': ['kholafa', 'muhajir'],
      'khadijah': ['nisaa', 'muhajir'],
      'aisha': ['nisaa', 'ulama'],
      'fatima': ['nisaa'],
      'asma-abu-bakr': ['nisaa'],
      'umm-sulaym': ['nisaa', 'ansar'],
      'muadh-jabal': ['ulama', 'ansar'],
      'saad-waqqas': ['qadah', 'muhajir'],
    };

    // =========================================================================
    // 1. Serialization & Deserialization Tests
    // =========================================================================
    test('1. AchievementCondition serialization round-trip', () {
      const condition = AchievementCondition(
        domain: AchievementCondition.domainLearning,
        metric: AchievementCondition.metricCompletedLessons,
        op: AchievementCondition.opGte,
        targetValue: 10,
        filter: 'all',
      );

      final map = condition.toMap();
      expect(map['domain'], equals('learning'));
      expect(map['metric'], equals('completed_lessons'));
      expect(map['op'], equals('>='));
      expect(map['targetValue'], equals(10));
      expect(map['filter'], equals('all'));

      final restored = AchievementCondition.fromMap(map);
      expect(restored, equals(condition));
      expect(restored.domain, equals(condition.domain));
      expect(restored.metric, equals(condition.metric));
      expect(restored.targetValue, equals(condition.targetValue));
    });

    test('2. AchievementDto serialization with condition, isSystem, and isActive', () {
      final achievement = Achievement(
        id: 'custom_learning_star',
        titleAr: 'نجم التعلم المخصص',
        descriptionAr: 'أكمل 15 درساً تعليمياً',
        badgeIcon: 'star',
        targetValue: 15,
        sortOrder: 22,
        group: Achievement.groupLearning,
        isSystem: false,
        isActive: true,
        condition: const AchievementCondition(
          domain: AchievementCondition.domainLearning,
          metric: AchievementCondition.metricCompletedLessons,
          op: AchievementCondition.opGte,
          targetValue: 15,
          filter: 'all',
        ),
      );

      final map = AchievementDto.toMap(achievement);
      expect(map['id'], equals('custom_learning_star'));
      expect(map['isSystem'], isFalse);
      expect(map['isActive'], isTrue);
      expect(map['condition'], isA<Map<String, dynamic>>());

      final fromMap = AchievementDto.fromMap(map, 'custom_learning_star');
      expect(fromMap.id, equals('custom_learning_star'));
      expect(fromMap.isSystem, isFalse);
      expect(fromMap.isActive, isTrue);
      expect(fromMap.targetValue, equals(15));
      expect(fromMap.effectiveCondition.metric, equals('completed_lessons'));
    });

    test('3. Backward compatibility: Legacy document without condition derives from legacy ID', () {
      final legacyMap = {
        'id': 'kholafa_complete',
        'titleAr': 'خلفاء الهدى',
        'descriptionAr': 'إتمام قراءة سير الخلفاء الراشدين الأربعة',
        'badgeIcon': 'kholafa_complete',
        'targetValue': 4,
        'sortOrder': 7,
        'group': 'general',
      };

      final reconstructed = AchievementDto.fromMap(legacyMap, 'kholafa_complete');
      expect(reconstructed.id, equals('kholafa_complete'));
      expect(reconstructed.isSystem, isTrue); // recognized as canonical system achievement
      expect(reconstructed.isActive, isTrue);
      expect(reconstructed.effectiveCondition.metric, equals('category_completion'));
      expect(reconstructed.effectiveCondition.filter, equals('kholafa'));
      expect(reconstructed.effectiveCondition.targetValue, equals(4));
    });

    // =========================================================================
    // 2. Evaluator Condition-Driven Tests
    // =========================================================================
    test('4. Learning lesson completion condition evaluates accurately', () {
      final learningProgress = [
        UserLearningProgress(
          userId: 'user-1',
          lessonId: 'lesson-1',
          isVideoCompleted: true,
          quizCompleted: false,
        ),
        UserLearningProgress(
          userId: 'user-1',
          lessonId: 'lesson-2',
          isVideoCompleted: true,
          quizCompleted: false,
        ),
        UserLearningProgress(
          userId: 'user-1',
          lessonId: 'lesson-3',
          isVideoCompleted: true,
          quizCompleted: false,
        ),
      ];

      final res = AchievementEvaluator.evaluate(
        userProgressList: const [],
        userLearningProgressList: learningProgress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        evaluationTime: evalTime,
      );

      // lesson 1 & 3 should be unlocked; 5 & 10 should be locked
      final lFirst = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lesson_first');
      final l3 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_3');
      final l5 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_5');
      final l10 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_10');

      expect(lFirst.isUnlocked, isTrue);
      expect(lFirst.progressValue, equals(1));
      expect(l3.isUnlocked, isTrue);
      expect(l3.progressValue, equals(3));
      expect(l5.isUnlocked, isFalse);
      expect(l5.progressValue, equals(3));
      expect(l10.isUnlocked, isFalse);
      expect(l10.progressValue, equals(3));
    });

    test('5. Learning quizzes passed and high scores evaluate accurately', () {
      final learningProgress = [
        UserLearningProgress(
          userId: 'user-1',
          lessonId: 'lesson-1',
          isVideoCompleted: true,
          quizCompleted: true,
          passedAttemptsCount: 3,
          highScoreAttemptsCount: 2,
          bestScore: 9,
        ),
        UserLearningProgress(
          userId: 'user-1',
          lessonId: 'lesson-2',
          isVideoCompleted: true,
          quizCompleted: true,
          passedAttemptsCount: 2,
          highScoreAttemptsCount: 3,
          bestScore: 10,
        ),
      ];

      final res = AchievementEvaluator.evaluate(
        userProgressList: const [],
        userLearningProgressList: learningProgress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        evaluationTime: evalTime,
      );

      // Total passed = 3 + 2 = 5 -> unlocks learning_quizzes_passed_5
      final passed5 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quizzes_passed_5');
      expect(passed5.isUnlocked, isTrue);
      expect(passed5.progressValue, equals(5));

      // Perfect score = lesson-2 bestScore is 10 -> unlocks learning_quiz_perfect_score
      final perfect = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_perfect_score');
      expect(perfect.isUnlocked, isTrue);
      expect(perfect.progressValue, equals(1));

      // High scores = 2 + 3 = 5 -> unlocks learning_quiz_high_scores_5
      final highScores = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_high_scores_5');
      expect(highScores.isUnlocked, isTrue);
      expect(highScores.progressValue, equals(5));
    });

    test('6. Inactive achievement cannot be newly unlocked, but preserves existing unlocked state', () {
      final inactiveAchievement = SystemAchievements.kholafaComplete.copyWith(
        isActive: false,
      );

      final progress = [
        UserProgress(storyId: 'abu-bakr', isCompleted: true),
        UserProgress(storyId: 'omar', isCompleted: true),
        UserProgress(storyId: 'othman', isCompleted: true),
        UserProgress(storyId: 'ali', isCompleted: true),
      ];

      // Case A: User has not earned it yet -> Inactive prevents new unlocking
      final resA = AchievementEvaluator.evaluate(
        userProgressList: progress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        catalog: [inactiveAchievement],
        evaluationTime: evalTime,
      );
      expect(resA.newlyUnlockedAchievements, isEmpty);
      expect(resA.allAchievements.first.isUnlocked, isFalse);

      // Case B: User already earned it previously -> Preserved!
      final pastUnlock = DateTime.utc(2026, 8, 1, 10, 0);
      final existingUnlocked = UserAchievement(
        achievementId: inactiveAchievement.id,
        isUnlocked: true,
        unlockedAt: pastUnlock,
        progressValue: 4,
        targetValue: 4,
      );

      final resB = AchievementEvaluator.evaluate(
        userProgressList: progress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: [existingUnlocked],
        catalog: [inactiveAchievement],
        evaluationTime: evalTime,
      );
      expect(resB.newlyUnlockedAchievements, isEmpty);
      final preserved = resB.allAchievements.first;
      expect(preserved.isUnlocked, isTrue);
      expect(preserved.unlockedAt, equals(pastUnlock));
    });

    test('7. Custom achievement dynamic evaluation with custom target', () {
      const customAchievement = Achievement(
        id: 'reading_century_75',
        titleAr: 'قارئ السبعين',
        descriptionAr: 'قراءة 75 سيرة من سير الصحابة',
        badgeIcon: 'century_75',
        targetValue: 75,
        sortOrder: 25,
        isSystem: false,
        isActive: true,
        condition: AchievementCondition(
          domain: AchievementCondition.domainGeneral,
          metric: AchievementCondition.metricCompletedStories,
          op: AchievementCondition.opGte,
          targetValue: 75,
          filter: 'all',
        ),
      );

      // Generate 75 completed stories
      final progress = List.generate(
        75,
        (i) => UserProgress(storyId: 'story-$i', isCompleted: true),
      );

      final res = AchievementEvaluator.evaluate(
        userProgressList: progress,
        storyCategoriesMap: const {},
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        catalog: [customAchievement],
        evaluationTime: evalTime,
      );

      expect(res.newlyUnlockedAchievements.length, 1);
      final unlocked = res.newlyUnlockedAchievements.first;
      expect(unlocked.achievementId, equals('reading_century_75'));
      expect(unlocked.isUnlocked, isTrue);
      expect(unlocked.progressValue, equals(75));
    });

    test('8. Human-readable condition preview generation for Admin UI', () {
      const cLessons = AchievementCondition(
        domain: AchievementCondition.domainLearning,
        metric: AchievementCondition.metricCompletedLessons,
        op: AchievementCondition.opGte,
        targetValue: 10,
        filter: 'all',
      );
      expect(
        cLessons.toHumanReadableText(),
        contains('إكمال المستخدم 10 دروس تعليمية على الأقل'),
      );

      const cQuizzes = AchievementCondition(
        domain: AchievementCondition.domainLearning,
        metric: AchievementCondition.metricPassedQuizzes,
        op: AchievementCondition.opGte,
        targetValue: 5,
      );
      expect(
        cQuizzes.toHumanReadableText(),
        contains('اجتياز المستخدم 5 اختبارات تعليمية على الأقل'),
      );

      const cKholafa = AchievementCondition(
        domain: AchievementCondition.domainGeneral,
        metric: AchievementCondition.metricCategoryCompletion,
        op: AchievementCondition.opGte,
        targetValue: 4,
        filter: 'kholafa',
      );
      expect(
        cKholafa.toHumanReadableText(),
        contains('الخلفاء الراشدون'),
      );
    });

    test('9. Short description strings for Admin Shelf cards', () {
      const c1 = AchievementCondition(
        domain: AchievementCondition.domainLearning,
        metric: AchievementCondition.metricCompletedLessons,
        op: AchievementCondition.opGte,
        targetValue: 10,
      );
      expect(c1.toShortDescription(), equals('إكمال الدروس ≥ 10'));

      const c2 = AchievementCondition(
        domain: AchievementCondition.domainGeneral,
        metric: AchievementCondition.metricCategoryCompletion,
        op: AchievementCondition.opGte,
        targetValue: 4,
        filter: 'kholafa',
      );
      expect(c2.toShortDescription(), equals('إكمال الخلفاء الراشدون ≥ 4'));
    });
  });
}
