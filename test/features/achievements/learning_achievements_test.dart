import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_evaluator.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';

void main() {
  group('Step 9 — Children\'s Learning Achievements Test Suite', () {
    final evalTime = DateTime.utc(2026, 10, 2, 12, 0);

    // =========================================================================
    // A. Catalog Tests
    // =========================================================================
    group('A. Catalog', () {
      test('exactly 7 learning achievements exist in catalog', () {
        final learningAchievements = SystemAchievements.learningAchievements;
        expect(learningAchievements.length, 7);
      });

      test('exact Arabic titles, descriptions, and group metadata', () {
        final byId = SystemAchievements.byId;

        // 1. أول خطوة
        final a1 = byId['learning_lesson_first'];
        expect(a1, isNotNull);
        expect(a1!.titleAr, 'أول خطوة');
        expect(a1.descriptionAr, 'أكمل أول درس من دروس تعلم الأطفال');
        expect(a1.targetValue, 1);
        expect(a1.group, Achievement.groupLearning);

        // 2. متعلم صغير
        final a2 = byId['learning_lessons_3'];
        expect(a2, isNotNull);
        expect(a2!.titleAr, 'متعلم صغير');
        expect(a2.descriptionAr, 'أكمل 3 دروس من دروس تعلم الأطفال');
        expect(a2.targetValue, 3);
        expect(a2.group, Achievement.groupLearning);

        // 3. محب العلم
        final a3 = byId['learning_lessons_5'];
        expect(a3, isNotNull);
        expect(a3!.titleAr, 'محب العلم');
        expect(a3.descriptionAr, 'أكمل 5 دروس من دروس تعلم الأطفال');
        expect(a3.targetValue, 5);
        expect(a3.group, Achievement.groupLearning);

        // 4. نجم التعلم
        final a4 = byId['learning_lessons_10'];
        expect(a4, isNotNull);
        expect(a4!.titleAr, 'نجم التعلم');
        expect(a4.descriptionAr, 'أكمل 10 دروس من دروس تعلم الأطفال');
        expect(a4.targetValue, 10);
        expect(a4.group, Achievement.groupLearning);

        // 5. بطل الاختبارات
        final a5 = byId['learning_quizzes_passed_5'];
        expect(a5, isNotNull);
        expect(a5!.titleAr, 'بطل الاختبارات');
        expect(a5.descriptionAr, 'اجتز 5 اختبارات في دروس تعلم الأطفال');
        expect(a5.targetValue, 5);
        expect(a5.group, Achievement.groupLearning);

        // 6. درجة كاملة
        final a6 = byId['learning_quiz_perfect_score'];
        expect(a6, isNotNull);
        expect(a6!.titleAr, 'درجة كاملة');
        expect(a6.descriptionAr, 'حقق درجة كاملة 10/10 في أحد اختبارات تعلم الأطفال');
        expect(a6.targetValue, 1);
        expect(a6.group, Achievement.groupLearning);

        // 7. متعلم متميز
        final a7 = byId['learning_quiz_high_scores_5'];
        expect(a7, isNotNull);
        expect(a7!.titleAr, 'متعلم متميز');
        expect(a7.descriptionAr, 'حقق درجة 8/10 أو أعلى في 5 اختبارات من دروس تعلم الأطفال');
        expect(a7.targetValue, 5);
        expect(a7.group, Achievement.groupLearning);
      });

      test('existing 14 general achievements are preserved', () {
        final general = SystemAchievements.generalAchievements;
        expect(general.length, 14);
        expect(SystemAchievements.all.length, 21);
      });
    });

    // =========================================================================
    // B. Lesson Completion Milestones
    // =========================================================================
    group('B. Lesson completion', () {
      test('1 completed lesson unlocks أول خطوة (1/1)', () {
        final learningProgress = [
          UserLearningProgress(
            userId: 'user1',
            lessonId: 'lesson_1',
            isVideoCompleted: true,
          ),
        ];

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: learningProgress,
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
          evaluationTime: evalTime,
        );

        final a1 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lesson_first');
        expect(a1.isUnlocked, isTrue);
        expect(a1.progressValue, 1);
        expect(a1.targetValue, 1);
        expect(res.newlyUnlockedAchievements.map((a) => a.achievementId), contains('learning_lesson_first'));
      });

      test('3 completed lessons unlocks متعلم صغير (3/3)', () {
        final learningProgress = [
          UserLearningProgress(userId: 'u1', lessonId: 'l1', isVideoCompleted: true),
          UserLearningProgress(userId: 'u1', lessonId: 'l2', isVideoCompleted: true),
          UserLearningProgress(userId: 'u1', lessonId: 'l3', isVideoCompleted: true),
        ];

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: learningProgress,
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a1 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lesson_first');
        final a2 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_3');
        final a3 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_5');

        expect(a1.isUnlocked, isTrue);
        expect(a2.isUnlocked, isTrue);
        expect(a2.progressValue, 3);
        expect(a3.isUnlocked, isFalse);
        expect(a3.progressValue, 3);
      });

      test('5 and 10 completed lessons unlock محب العلم and نجم التعلم', () {
        final list10 = List.generate(
          10,
          (i) => UserLearningProgress(userId: 'u1', lessonId: 'l_$i', isVideoCompleted: true),
        );

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: list10,
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a5 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_5');
        final a10 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_10');

        expect(a5.isUnlocked, isTrue);
        expect(a5.progressValue, 5);
        expect(a10.isUnlocked, isTrue);
        expect(a10.progressValue, 10);
      });

      test('duplicate completion on same lesson does not increase completed count', () {
        final p1 = UserLearningProgress(userId: 'u1', lessonId: 'l1', isVideoCompleted: true);
        final p1Replay = p1.withVideoCompleted();

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p1Replay],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a1 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lesson_first');
        final a2 = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_lessons_3');

        expect(a1.progressValue, 1);
        expect(a2.progressValue, 1);
        expect(a2.isUnlocked, isFalse);
      });
    });

    // =========================================================================
    // C. Quiz Passing Thresholds
    // =========================================================================
    group('C. Quiz passing', () {
      test('4/10 does not count as passed quiz', () {
        final p = UserLearningProgress(
          userId: 'u1',
          lessonId: 'l1',
          isVideoCompleted: true,
        ).withQuizResult(score: 4);

        expect(p.passedAttemptsCount, 0);

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quizzes_passed_5');
        expect(a.isUnlocked, isFalse);
        expect(a.progressValue, 0);
      });

      test('5/10 and 10/10 count as passed quiz', () {
        final p1 = UserLearningProgress(userId: 'u1', lessonId: 'l1').withQuizResult(score: 5);
        final p2 = UserLearningProgress(userId: 'u1', lessonId: 'l2').withQuizResult(score: 10);

        expect(p1.passedAttemptsCount, 1);
        expect(p2.passedAttemptsCount, 1);

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p1, p2],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quizzes_passed_5');
        expect(a.progressValue, 2);
        expect(a.isUnlocked, isFalse);
      });

      test('5 passed quizzes earns بطل الاختبارات', () {
        final quizzes = List.generate(
          5,
          (i) => UserLearningProgress(userId: 'u1', lessonId: 'l_$i').withQuizResult(score: 6),
        );

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: quizzes,
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quizzes_passed_5');
        expect(a.isUnlocked, isTrue);
        expect(a.progressValue, 5);
      });
    });

    // =========================================================================
    // D. Perfect Score (10/10)
    // =========================================================================
    group('D. Perfect score', () {
      test('9/10 does not qualify for درجة كاملة', () {
        final p = UserLearningProgress(userId: 'u1', lessonId: 'l1').withQuizResult(score: 9);

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_perfect_score');
        expect(a.isUnlocked, isFalse);
        expect(a.progressValue, 0);
      });

      test('10/10 qualifies and unlocks درجة كاملة', () {
        final p = UserLearningProgress(userId: 'u1', lessonId: 'l1').withQuizResult(score: 10);

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_perfect_score');
        expect(a.isUnlocked, isTrue);
        expect(a.progressValue, 1);
      });

      test('repeated 10/10 does not duplicate achievement grants', () {
        final p1 = UserLearningProgress(userId: 'u1', lessonId: 'l1').withQuizResult(score: 10);
        final p2 = UserLearningProgress(userId: 'u1', lessonId: 'l2').withQuizResult(score: 10);

        final existing = [
          UserAchievement(
            achievementId: 'learning_quiz_perfect_score',
            isUnlocked: true,
            unlockedAt: DateTime.utc(2026, 10, 1),
            progressValue: 1,
            targetValue: 1,
          ),
        ];

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p1, p2],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: existing,
        );

        expect(res.newlyUnlockedAchievements, isEmpty);
        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_perfect_score');
        expect(a.isUnlocked, isTrue);
        expect(a.unlockedAt, DateTime.utc(2026, 10, 1));
      });
    });

    // =========================================================================
    // E. High-Score Tests (8/10 or higher)
    // =========================================================================
    group('E. High-score tests', () {
      test('7/10 does not qualify for متعلم متميز', () {
        final p = UserLearningProgress(userId: 'u1', lessonId: 'l1').withQuizResult(score: 7);
        expect(p.highScoreAttemptsCount, 0);

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_high_scores_5');
        expect(a.isUnlocked, isFalse);
        expect(a.progressValue, 0);
      });

      test('8/10 and 10/10 qualify and 5 attempts earn متعلم متميز', () {
        final p1 = UserLearningProgress(userId: 'u1', lessonId: 'l1').withQuizResult(score: 8);
        final p2 = UserLearningProgress(userId: 'u1', lessonId: 'l2').withQuizResult(score: 9);
        final p3 = UserLearningProgress(userId: 'u1', lessonId: 'l3').withQuizResult(score: 10);
        final p4 = UserLearningProgress(userId: 'u1', lessonId: 'l4').withQuizResult(score: 8);
        final p5 = UserLearningProgress(userId: 'u1', lessonId: 'l5').withQuizResult(score: 10);

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p1, p2, p3, p4, p5],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_high_scores_5');
        expect(a.isUnlocked, isTrue);
        expect(a.progressValue, 5);
      });

      test('multiple qualifying attempts on same lesson accumulate towards target', () {
        final p = UserLearningProgress(userId: 'u1', lessonId: 'l1')
            .withQuizResult(score: 8)
            .withQuizResult(score: 9);

        expect(p.highScoreAttemptsCount, 2);
        expect(p.attemptsCount, 2);

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_high_scores_5');
        expect(a.progressValue, 2);
      });
    });

    // =========================================================================
    // F. Monotonicity & Preservation
    // =========================================================================
    group('F. Monotonicity', () {
      test('bestScore never decreases on lower subsequent attempts', () {
        final p = UserLearningProgress(userId: 'u1', lessonId: 'l1')
            .withQuizResult(score: 9)
            .withQuizResult(score: 4);

        expect(p.bestScore, 9);
        expect(p.latestScore, 4);
        expect(p.attemptsCount, 2);
      });

      test('earned achievement is never revoked even with lower subsequent score', () {
        final existing = [
          UserAchievement(
            achievementId: 'learning_quiz_high_scores_5',
            isUnlocked: true,
            unlockedAt: DateTime.utc(2026, 10, 1),
            progressValue: 5,
            targetValue: 5,
          ),
        ];

        final res = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: const [],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: existing,
        );

        final a = res.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_high_scores_5');
        expect(a.isUnlocked, isTrue);
        expect(a.progressValue, 5);
        expect(a.unlockedAt, DateTime.utc(2026, 10, 1));
      });
    });

    // =========================================================================
    // G. Idempotency & Repeat Protection
    // =========================================================================
    group('G. Idempotency', () {
      test('re-evaluating identical progress yields identical results with no new unlocks', () {
        final p = UserLearningProgress(userId: 'u1', lessonId: 'l1', isVideoCompleted: true)
            .withQuizResult(score: 10);

        final res1 = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
          evaluationTime: evalTime,
        );

        expect(res1.newlyUnlockedAchievements, isNotEmpty);

        final res2 = AchievementEvaluator.evaluate(
          userProgressList: const [],
          userLearningProgressList: [p],
          storyCategoriesMap: const {},
          bookmarkedStoryIds: const {},
          existingUserAchievements: res1.allAchievements,
          evaluationTime: evalTime.add(const Duration(minutes: 5)),
        );

        expect(res2.newlyUnlockedAchievements, isEmpty);
        expect(res2.totalUnlockedCount, res1.totalUnlockedCount);
      });
    });
  });
}
