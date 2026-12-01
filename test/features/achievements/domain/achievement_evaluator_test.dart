import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_evaluator.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';

void main() {
  group('AchievementEvaluator Unit Tests', () {
    final evalTime = DateTime.utc(2026, 9, 20, 10, 0);

    // Simulated story categories map
    final storyCategories = <String, List<String>>{
      'abu-bakr': ['kholafa', 'muhajir'],
      'omar': ['kholafa', 'muhajir'],
      'othman': ['kholafa', 'muhajir'],
      'ali': ['kholafa', 'muhajir'],
      'saad-waqqas': ['qadah', 'muhajir'],
      'khadijah': ['nisaa', 'muhajir'],
      'aisha': ['nisaa', 'ulama'],
      'fatima': ['nisaa'],
      'asma-abu-bakr': ['nisaa'],
      'umm-sulaym': ['nisaa', 'ansar'],
      'muadh-jabal': ['ulama', 'ansar'],
      'abu-ubaydah': ['qadah', 'muhajir'],
      'khalid-walid': ['qadah'],
      'amr-aas': ['qadah'],
      'saad-muadh': ['ansar', 'qadah'],
      'ubayy-kaab': ['ulama', 'ansar'],
      'zaid-thabit': ['ulama', 'ansar'],
      'abdullah-masud': ['ulama', 'muhajir'],
      'abu-darda': ['ulama', 'ansar'],
    };

    test('1. Empty progress results in 0 unlocked and 0 progress values', () {
      final res = AchievementEvaluator.evaluate(
        userProgressList: const [],
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        evaluationTime: evalTime,
      );

      expect(res.totalUnlockedCount, 0);
      expect(res.newlyUnlockedAchievements, isEmpty);
      expect(res.allAchievements.length, SystemAchievements.all.length);
      for (final a in res.allAchievements) {
        expect(a.isUnlocked, isFalse);
        expect(a.progressValue, 0);
        expect(a.unlockedAt, isNull);
      }
    });

    test(
      '2. Single completed story unlocks first_story and increments progress',
      () {
        final progress = [
          UserProgress(
            storyId: 'abu-bakr',
            isStarted: true,
            isCompleted: true,
            completedAt: evalTime,
          ),
        ];

        final res = AchievementEvaluator.evaluate(
          userProgressList: progress,
          storyCategoriesMap: storyCategories,
          bookmarkedStoryIds: const {},
          existingUserAchievements: const [],
          evaluationTime: evalTime,
        );

        expect(res.totalUnlockedCount, 1);
        expect(res.newlyUnlockedAchievements.length, 1);
        final unlocked = res.newlyUnlockedAchievements.first;
        expect(unlocked.achievementId, 'first_story');
        expect(unlocked.isUnlocked, isTrue);
        expect(unlocked.unlockedAt, evalTime);
        expect(unlocked.progressValue, 1);

        // Verify category explorer got progress (Abu Bakr is in kholafa and muhajir -> 2 categories)
        final catExp = res.allAchievements.firstWhere(
          (a) => a.achievementId == 'category_explorer',
        );
        expect(catExp.isUnlocked, isFalse);
        expect(catExp.progressValue, 2);
      },
    );

    test('3. Completing all 4 Khulafa unlocks kholafa_complete and counts multi-category', () {
      final progress = [
        UserProgress(storyId: 'abu-bakr', isCompleted: true),
        UserProgress(storyId: 'omar', isCompleted: true),
        UserProgress(storyId: 'othman', isCompleted: true),
        UserProgress(storyId: 'ali', isCompleted: true),
      ];

      final res = AchievementEvaluator.evaluate(
        userProgressList: progress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        evaluationTime: evalTime,
      );

      final kholafa = res.allAchievements.firstWhere(
        (a) => a.achievementId == 'kholafa_complete',
      );
      expect(kholafa.isUnlocked, isTrue);
      expect(kholafa.progressValue, 4);

      // Muhajir reader got 4 progress because all 4 khulafa are also muhajir!
      final muhajir = res.allAchievements.firstWhere(
        (a) => a.achievementId == 'muhajir_reader',
      );
      expect(muhajir.isUnlocked, isFalse);
      expect(muhajir.progressValue, 4);
    });

    test('4. Exploring all 6 categories unlocks category_explorer', () {
      // 6 stories touching all 6 canonical categories
      final progress = [
        UserProgress(
          storyId: 'abu-bakr',
          isCompleted: true,
        ), // kholafa, muhajir
        UserProgress(storyId: 'khadijah', isCompleted: true), // nisaa
        UserProgress(storyId: 'muadh-jabal', isCompleted: true), // ulama, ansar
        UserProgress(storyId: 'khalid-walid', isCompleted: true), // qadah
      ];

      final res = AchievementEvaluator.evaluate(
        userProgressList: progress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        evaluationTime: evalTime,
      );

      final catExp = res.allAchievements.firstWhere(
        (a) => a.achievementId == 'category_explorer',
      );
      expect(catExp.isUnlocked, isTrue);
      expect(catExp.progressValue, 6);
    });

    test('5. Bookmark milestone unlocks first_bookmark', () {
      final res = AchievementEvaluator.evaluate(
        userProgressList: const [],
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: {'abu-bakr'},
        existingUserAchievements: const [],
        evaluationTime: evalTime,
      );

      final bmk = res.allAchievements.firstWhere(
        (a) => a.achievementId == 'first_bookmark',
      );
      expect(bmk.isUnlocked, isTrue);
      expect(bmk.progressValue, 1);
      expect(
        res.newlyUnlockedAchievements.map((a) => a.achievementId),
        contains('first_bookmark'),
      );
    });

    test('6. Monotonicity: Lower progress or lost records never revoke unlocked achievement or overwrite timestamp', () {
      final originalUnlockTime = DateTime.utc(2026, 1, 1, 12, 0);
      final existing = [
        UserAchievement(
          achievementId: 'first_story',
          isUnlocked: true,
          unlockedAt: originalUnlockTime,
          progressValue: 1,
          targetValue: 1,
        ),
        UserAchievement(
          achievementId: 'stories_5',
          isUnlocked: true,
          unlockedAt: originalUnlockTime,
          progressValue: 5,
          targetValue: 5,
        ),
      ];

      // Empty current progress (e.g. temporary offline glitch or stale cache)
      final res = AchievementEvaluator.evaluate(
        userProgressList: const [],
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: existing,
        evaluationTime: evalTime, // Later evaluation time
      );

      final firstStory = res.allAchievements.firstWhere(
        (a) => a.achievementId == 'first_story',
      );
      expect(firstStory.isUnlocked, isTrue);
      expect(firstStory.unlockedAt, originalUnlockTime); // PRESERVED!

      final stories5 = res.allAchievements.firstWhere(
        (a) => a.achievementId == 'stories_5',
      );
      expect(stories5.isUnlocked, isTrue);
      expect(stories5.unlockedAt, originalUnlockTime); // PRESERVED!

      // Newly unlocked must be empty because they were already unlocked
      expect(res.newlyUnlockedAchievements, isEmpty);
    });

    test('7. Idempotence: Repeated evaluation produces identical state with 0 newly unlocked', () {
      final progress = [
        UserProgress(storyId: 'abu-bakr', isCompleted: true),
        UserProgress(storyId: 'omar', isCompleted: true),
      ];

      final run1 = AchievementEvaluator.evaluate(
        userProgressList: progress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
        evaluationTime: evalTime,
      );

      expect(run1.newlyUnlockedAchievements.map((a) => a.achievementId), [
        'first_story',
      ]);

      // Run 2 with run1's achievements as existing
      final run2 = AchievementEvaluator.evaluate(
        userProgressList: progress,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: run1.allAchievements,
        evaluationTime: evalTime.add(const Duration(minutes: 5)),
      );

      expect(run2.totalUnlockedCount, run1.totalUnlockedCount);
      expect(run2.newlyUnlockedAchievements, isEmpty); // IDEMPOTENT!
      for (int i = 0; i < run1.allAchievements.length; i++) {
        expect(
          run2.allAchievements[i].isUnlocked,
          run1.allAchievements[i].isUnlocked,
        );
        expect(
          run2.allAchievements[i].progressValue,
          run1.allAchievements[i].progressValue,
        );
        expect(
          run2.allAchievements[i].unlockedAt,
          run1.allAchievements[i].unlockedAt,
        );
      }
    });
  });
}
