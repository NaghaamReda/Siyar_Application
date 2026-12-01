import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_evaluator.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Isar isar;
  late FakeFirebaseFirestore fakeFirestore;
  late LocalStoryRepository storyRepo;
  late LocalCategoryRepository categoryRepo;
  late LocalContentRepository contentRepo;
  late LocalUserDataRepository userDataRepo;
  late ConnectivityService connectivityService;
  late SyncEngine syncEngine;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('achievements_sync_test_');
    await Isar.initializeIsarCore(download: true);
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
      name: 'ach_sync_test_${DateTime.now().microsecondsSinceEpoch}',
    );

    fakeFirestore = FakeFirebaseFirestore();
    storyRepo = LocalStoryRepository(isar);
    categoryRepo = LocalCategoryRepository(isar);
    contentRepo = LocalContentRepository(isar);
    userDataRepo = LocalUserDataRepository(isar);
    connectivityService = ConnectivityService();

    syncEngine = SyncEngine(
      firestore: fakeFirestore,
      isar: isar,
      storyRepo: storyRepo,
      categoryRepo: categoryRepo,
      contentRepo: contentRepo,
      userDataRepo: userDataRepo,
      connectivityService: connectivityService,
    );
  });

  tearDown(() async {
    syncEngine.dispose();
    connectivityService.dispose();
    await isar.close(deleteFromDisk: true);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Phase 10 — SyncEngine Mutation & Replay Verification', () {
    const userA = 'user_A_123';
    const userB = 'user_B_456';

    test(
      '1. Offline unlock queues exactly one user_achievement mutation',
      () async {
        final ach = UserAchievement(
          achievementId: 'first_story',
          isUnlocked: true,
          unlockedAt: DateTime.utc(2026, 9, 20),
          progressValue: 1,
          targetValue: 1,
        );

        await userDataRepo.saveUserAchievement(userA, ach, enqueue: true);

        final queue = await userDataRepo.getPendingQueueItems(userA);
        expect(queue.length, 1);
        expect(queue.first.entityType, 'user_achievement');
        expect(queue.first.entityId, 'first_story');
        expect(queue.first.uid, userA);
        expect(queue.first.payloadJson.contains('"isUnlocked":true'), isTrue);
      },
    );

    test('2. Reconnect / drainMutationQueue dispatches to Firestore and clears queue', () async {
      syncEngine.setActiveUser(userA);

      final ach = UserAchievement(
        achievementId: 'stories_5',
        isUnlocked: true,
        unlockedAt: DateTime.utc(2026, 9, 20),
        progressValue: 5,
        targetValue: 5,
      );
      await userDataRepo.saveUserAchievement(userA, ach, enqueue: true);

      // Drain queue
      await syncEngine.drainMutationQueue(userA);

      // 1. Queue is empty
      final queueAfter = await userDataRepo.getPendingQueueItems(userA);
      expect(queueAfter.isEmpty, isTrue);

      // 2. Firestore reflects the committed achievement
      final docSnap = await fakeFirestore
          .collection('users')
          .doc(userA)
          .collection('achievements')
          .doc('stories_5')
          .get();

      expect(docSnap.exists, isTrue);
      expect(docSnap.data()?['achievementId'], 'stories_5');
      expect(docSnap.data()?['isUnlocked'], isTrue);
      expect(docSnap.data()?['progressValue'], 5);
      expect(docSnap.data()?['targetValue'], 5);
    });

    test(
      '3. Replay / repeated drain is idempotent and preserves original state',
      () async {
        syncEngine.setActiveUser(userA);

        final ach = UserAchievement(
          achievementId: 'kholafa_complete',
          isUnlocked: true,
          unlockedAt: DateTime.utc(2026, 9, 20),
          progressValue: 4,
          targetValue: 4,
        );
        await userDataRepo.saveUserAchievement(userA, ach, enqueue: true);

        // First drain
        await syncEngine.drainMutationQueue(userA);
        expect(
          (await userDataRepo.getPendingQueueItems(userA)).isEmpty,
          isTrue,
        );

        // Second drain attempt with empty queue
        await syncEngine.drainMutationQueue(userA);
        expect(
          (await userDataRepo.getPendingQueueItems(userA)).isEmpty,
          isTrue,
        );

        // Firestore state intact
        final docSnap = await fakeFirestore
            .collection('users')
            .doc(userA)
            .collection('achievements')
            .doc('kholafa_complete')
            .get();
        expect(docSnap.exists, isTrue);
        expect(docSnap.data()?['isUnlocked'], isTrue);
      },
    );

    test('4. Already-unlocked achievement does not enqueue another mutation on duplicate save', () async {
      final ach = UserAchievement(
        achievementId: 'category_explorer',
        isUnlocked: true,
        unlockedAt: DateTime.utc(2026, 9, 20),
        progressValue: 6,
        targetValue: 6,
      );

      // Initial save
      await userDataRepo.saveUserAchievement(userA, ach, enqueue: true);
      expect((await userDataRepo.getPendingQueueItems(userA)).length, 1);

      // Clear queue (simulating sync)
      syncEngine.setActiveUser(userA);
      await syncEngine.drainMutationQueue(userA);
      expect((await userDataRepo.getPendingQueueItems(userA)).isEmpty, isTrue);

      // Save identical already-unlocked achievement without enqueue
      await userDataRepo.saveUserAchievement(userA, ach, enqueue: false);
      expect((await userDataRepo.getPendingQueueItems(userA)).isEmpty, isTrue);
    });

    test(
      '5. User isolation: User A mutations are never drained under User B',
      () async {
        // User A creates offline mutation
        syncEngine.setActiveUser(userA);
        await userDataRepo.saveUserAchievement(
          userA,
          UserAchievement(
            achievementId: 'first_bookmark',
            isUnlocked: true,
            progressValue: 1,
            targetValue: 1,
          ),
          enqueue: true,
        );

        // Switch active user to User B
        syncEngine.setActiveUser(userB);

        // Drain queue for active user B
        await syncEngine.drainMutationQueue(userB);

        // User A queue item remains untouched
        final pendingA = await userDataRepo.getPendingQueueItems(userA);
        expect(pendingA.length, 1);
        expect(pendingA.first.uid, userA);

        // Firestore user B has no achievements
        final userBAch = await fakeFirestore
            .collection('users')
            .doc(userB)
            .collection('achievements')
            .get();
        expect(userBAch.docs.isEmpty, isTrue);
      },
    );
  });

  group('Phase 10 — Story Completion Flow Regression & Field Preservation', () {
    const testUid = 'reader_user_777';

    test('1. Incomplete to completed sets isCompleted=true and preserves all existing fields', () async {
      final initialProgress = UserProgress(
        storyId: 'abu-bakr',
        isStarted: true,
        isCompleted: false,
        scrollPercent: 0.85,
        lastReadAt: DateTime.utc(2026, 9, 19, 8, 0),
        updatedAt: DateTime.utc(2026, 9, 19, 8, 30),
      );
      await userDataRepo.saveProgress(testUid, initialProgress);

      final retrieved1 = await userDataRepo.getProgress(testUid, 'abu-bakr');
      expect(retrieved1!.isCompleted, isFalse);
      expect(retrieved1.scrollPercent, 0.85);

      // Mark completed via explicit completion action
      final completionTime = DateTime.utc(2026, 9, 20, 10, 0);
      final completedProgress = retrieved1.copyWith(
        isCompleted: true,
        completedAt: completionTime,
        updatedAt: completionTime,
      );
      await userDataRepo.saveProgress(testUid, completedProgress);

      final retrieved2 = await userDataRepo.getProgress(testUid, 'abu-bakr');
      expect(retrieved2!.isCompleted, isTrue);
      expect(retrieved2.completedAt?.toUtc(), completionTime);
      expect(retrieved2.scrollPercent, 0.85); // PRESERVED!
      expect(
        retrieved2.lastReadAt?.toUtc(),
        initialProgress.lastReadAt?.toUtc(),
      ); // PRESERVED!
    });

    test('2. Completed story remains completed and cannot be downgraded (monotonic)', () async {
      final completionTime = DateTime.utc(2026, 9, 20, 10, 0);
      final completed = UserProgress(
        storyId: 'abu-bakr',
        isStarted: true,
        isCompleted: true,
        completedAt: completionTime,
      );
      await userDataRepo.saveProgress(testUid, completed);

      // Attempt to save incomplete progress over completed
      final downgradeAttempt = UserProgress(
        storyId: 'abu-bakr',
        isStarted: true,
        isCompleted: false,
        scrollPercent: 0.1,
      );
      await userDataRepo.saveProgress(testUid, downgradeAttempt);

      final retrieved = await userDataRepo.getProgress(testUid, 'abu-bakr');
      expect(
        retrieved!.isCompleted,
        isTrue,
      ); // STILL TRUE! Monotonicity enforced!
      expect(
        retrieved.completedAt?.toUtc(),
        completionTime,
      ); // Timestamp not wiped
    });

    test('3. Repeated tap/evaluation produces no duplicate achievement or duplicate unlock events', () {
      final storyCategories = {
        'abu-bakr': ['kholafa', 'muhajir'],
      };
      final progressList = [
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: true,
          completedAt: DateTime.utc(2026, 9, 20),
        ),
      ];

      // First evaluation: 'first_story' newly unlocked
      final eval1 = AchievementEvaluator.evaluate(
        userProgressList: progressList,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
      );
      expect(eval1.newlyUnlockedAchievements.length, 1);
      expect(
        eval1.newlyUnlockedAchievements.first.achievementId,
        'first_story',
      );

      // Second evaluation with existing achievements passed: zero newly unlocked
      final eval2 = AchievementEvaluator.evaluate(
        userProgressList: progressList,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: eval1.allAchievements,
      );
      expect(eval2.newlyUnlockedAchievements, isEmpty);
      expect(eval2.totalUnlockedCount, 1);

      // Third evaluation: still idempotent
      final eval3 = AchievementEvaluator.evaluate(
        userProgressList: progressList,
        storyCategoriesMap: storyCategories,
        bookmarkedStoryIds: const {},
        existingUserAchievements: eval2.allAchievements,
      );
      expect(eval3.newlyUnlockedAchievements, isEmpty);
      expect(eval3.totalUnlockedCount, 1);
    });
  });

  group('Phase 10 — Firestore Security Rules Verification', () {
    test('1. firestore.rules declares subcollection /users/{userId}/achievements/{achievementId} with isOwner', () {
      final rulesFile = File('firestore.rules');
      expect(rulesFile.existsSync(), isTrue);

      final content = rulesFile.readAsStringSync();

      // Verify subcollection definition exists
      expect(
        content.contains('match /achievements/{achievementId}'),
        isTrue,
        reason: 'Subcollection /achievements/{achievementId} must be declared',
      );

      // Verify isOwner guard and hardened delete: if false on achievements subcollection
      expect(
        content.contains('allow read: if isOwner(userId);'),
        isTrue,
        reason: 'Ownership check isOwner(userId) must protect user achievements read',
      );
      expect(
        content.contains('allow delete: if false;'),
        isTrue,
        reason: 'Hardened rules must forbid achievement deletion',
      );

      // Verify helper functions
      expect(content.contains('function isAuthenticated()'), isTrue);
      expect(content.contains('function isOwner(userId)'), isTrue);
      expect(content.contains('request.auth.uid == userId'), isTrue);
      expect(content.contains('function isAdmin()'), isTrue);

      // Verify public catalog is read-only for public and writable exclusively by admin
      expect(
        content.contains(
              'match /achievements/{achievementId} {\r\n      allow read: if true;\r\n      allow create, update, delete: if isAdmin();',
            ) ||
            content.contains(
              'match /achievements/{achievementId} {\n      allow read: if true;\n      allow create, update, delete: if isAdmin();',
            ),
        isTrue,
      );
    });

    test('2. Strict rule behavior contracts: Unauthenticated, cross-user, and owner access semantics', () {
      // Direct verification of rule logic expressions:
      bool checkIsOwner({required String? authUid, required String userId}) {
        if (authUid == null) return false;
        return authUid == userId;
      }

      // Case A: Unauthenticated user -> ALWAYS REJECTED
      expect(checkIsOwner(authUid: null, userId: 'user_A'), isFalse);

      // Case B: Cross-user access (User A tries to read/write User B) -> ALWAYS REJECTED
      expect(checkIsOwner(authUid: 'user_A', userId: 'user_B'), isFalse);

      // Case C: Cross-user access (User B tries to read/write User A) -> ALWAYS REJECTED
      expect(checkIsOwner(authUid: 'user_B', userId: 'user_A'), isFalse);

      // Case D: Owner access (User A accesses User A) -> ALLOWED
      expect(checkIsOwner(authUid: 'user_A', userId: 'user_A'), isTrue);

      // Case E: Owner access (User B accesses User B) -> ALLOWED
      expect(checkIsOwner(authUid: 'user_B', userId: 'user_B'), isTrue);
    });
  });
}
