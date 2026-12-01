import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';

void main() {
  late Directory tempDir;
  late Isar isar;
  late LocalUserDataRepository repo;
  const userA = 'user-alpha';
  const userB = 'user-beta';

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
    tempDir = Directory.systemTemp.createTempSync('isar_ach_test_');
  });

  setUp(() async {
    isar = await Isar.open(
      [
        IsarStorySchema,
        IsarCategorySchema,
        IsarTimelineEventSchema,
        IsarReferenceWorkSchema,
        IsarWisdomArticleSchema,
        IsarQuoteSchema,
        IsarUserProgressSchema,
        IsarUserBookmarkSchema,
        IsarSyncQueueItemSchema,
        IsarSyncMetadataSchema,
        IsarAchievementSchema,
        IsarUserAchievementSchema,
      ],
      directory: tempDir.path,
      name: 'test_achievements_db_${DateTime.now().microsecondsSinceEpoch}',
    );
    repo = LocalUserDataRepository(isar);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
  });

  tearDownAll(() async {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('LocalUserDataRepository Achievement Tests', () {
    test(
      '1. Save and retrieve user achievements with user isolation',
      () async {
        final achA = UserAchievement(
          achievementId: 'first_story',
          isUnlocked: true,
          unlockedAt: DateTime.utc(2026, 9, 20, 10, 0),
          progressValue: 1,
          targetValue: 1,
        );

        final achB = UserAchievement(
          achievementId: 'first_story',
          isUnlocked: false,
          progressValue: 0,
          targetValue: 1,
        );

        await repo.saveUserAchievement(userA, achA);
        await repo.saveUserAchievement(userB, achB);

        final listA = await repo.getUserAchievements(userA);
        final listB = await repo.getUserAchievements(userB);

        expect(listA.length, 1);
        expect(listA.first.isUnlocked, isTrue);
        expect(listA.first.progressValue, 1);
        expect(listA.first.unlockedAt!.toUtc(), achA.unlockedAt);

        expect(listB.length, 1);
        expect(listB.first.isUnlocked, isFalse);
        expect(listB.first.progressValue, 0);
      },
    );

    test('2. Monotonic guarantee: cannot downgrade unlocked state or progressValue', () async {
      final unlockTime = DateTime.utc(2026, 9, 20, 10, 0);
      final unlocked = UserAchievement(
        achievementId: 'stories_5',
        isUnlocked: true,
        unlockedAt: unlockTime,
        progressValue: 5,
        targetValue: 5,
      );
      await repo.saveUserAchievement(userA, unlocked);

      // Attempt downgrade with stale progress
      final downgraded = UserAchievement(
        achievementId: 'stories_5',
        isUnlocked: false,
        progressValue: 2,
        targetValue: 5,
      );
      await repo.saveUserAchievement(userA, downgraded);

      final fetched = await repo.getUserAchievements(userA);
      expect(fetched.length, 1);
      expect(fetched.first.isUnlocked, isTrue);
      expect(fetched.first.progressValue, 5);
      expect(fetched.first.unlockedAt!.toUtc(), unlockTime);
    });

    test(
      '3. Enqueues sync queue item on local save when enqueue is true',
      () async {
        final ach = UserAchievement(
          achievementId: 'first_bookmark',
          isUnlocked: true,
          unlockedAt: DateTime.utc(2026, 9, 20, 10, 0),
          progressValue: 1,
          targetValue: 1,
        );

        await repo.saveUserAchievement(userA, ach, enqueue: true);

        final queue = await repo.getPendingQueueItems(userA);
        expect(queue.length, 1);
        expect(queue.first.entityType, 'user_achievement');
        expect(queue.first.entityId, 'first_bookmark');
        expect(queue.first.payloadJson.contains('"isUnlocked":true'), isTrue);
      },
    );

    test('4. System achievements save and get', () async {
      await repo.saveSystemAchievements(SystemAchievements.all);
      final systemList = await repo.getSystemAchievements();

      expect(systemList.length, SystemAchievements.all.length);
      expect(systemList.first.id, 'first_story');
    });

    test('5. watchUserAchievements stream emits reactive updates', () async {
      final stream = repo.watchUserAchievements(userA);

      expectLater(stream, emitsInOrder([isEmpty, hasLength(1)]));

      await repo.saveUserAchievement(
        userA,
        UserAchievement(
          achievementId: 'first_story',
          isUnlocked: true,
          progressValue: 1,
          targetValue: 1,
        ),
      );
    });
  });
}
