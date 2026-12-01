import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/firestore/firestore_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/offline_first_user_data_repository.dart';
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
  late LocalUserDataRepository localUserDataRepo;
  late FirestoreUserDataRepository firestoreUserDataRepo;
  late ConnectivityService connectivityService;
  late SyncEngine syncEngine;
  late OfflineFirstUserDataRepository offlineFirstRepo;

  final schemas = [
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
  ];

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('progress_sync_test_');
    await Isar.initializeIsarCore(download: true);
    isar = await Isar.open(
      schemas,
      directory: tempDir.path,
      name: 'progress_test_${DateTime.now().microsecondsSinceEpoch}',
    );

    fakeFirestore = FakeFirebaseFirestore();
    storyRepo = LocalStoryRepository(isar);
    categoryRepo = LocalCategoryRepository(isar);
    contentRepo = LocalContentRepository(isar);
    localUserDataRepo = LocalUserDataRepository(isar);
    firestoreUserDataRepo = FirestoreUserDataRepository(
      firestore: fakeFirestore,
    );
    connectivityService = ConnectivityService();

    syncEngine = SyncEngine(
      firestore: fakeFirestore,
      isar: isar,
      storyRepo: storyRepo,
      categoryRepo: categoryRepo,
      contentRepo: contentRepo,
      userDataRepo: localUserDataRepo,
      connectivityService: connectivityService,
    );

    offlineFirstRepo = OfflineFirstUserDataRepository(
      localRepo: localUserDataRepo,
      remoteRepo: firestoreUserDataRepo,
      syncEngine: syncEngine,
    );
  });

  tearDown(() async {
    syncEngine.dispose();
    connectivityService.dispose();
    offlineFirstRepo.dispose();
    if (isar.isOpen) {
      await isar.close(deleteFromDisk: true);
    }
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('User Progress Persistence & Android -> Firestore Sync', () {
    test('Test 1 — Online reading completion persists to Firestore and updates local state', () async {
      const uid = 'user_online_001';
      syncEngine.setActiveUser(uid);

      final progress = UserProgress(
        storyId: 'abu-bakr',
        isStarted: true,
        isCompleted: true,
        scrollPercent: 1.0,
        completedAt: DateTime.now().toUtc(),
        lastReadAt: DateTime.now().toUtc(),
      );

      // Save via offline-first repository while online
      await offlineFirstRepo.saveProgress(uid, progress);

      // Verify local Isar state
      final local = await localUserDataRepo.getProgress(uid, 'abu-bakr');
      expect(local, isNotNull);
      expect(local!.isCompleted, isTrue);
      expect(local.scrollPercent, 1.0);

      // Verify Firestore remote state
      final firestoreDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('progress')
          .doc('abu-bakr')
          .get();

      expect(firestoreDoc.exists, isTrue);
      expect(firestoreDoc.data()?['isCompleted'], isTrue);
      expect(firestoreDoc.data()?['scrollPercent'], 1.0);

      // Verify mutation queue is clean (dispatched directly and cleared)
      final queueItems = await localUserDataRepo.getPendingQueueItems(uid);
      expect(queueItems, isEmpty);
    });

    test('Test 2 — Offline reading completion creates durable pending mutation in Isar', () async {
      const uid = 'user_offline_002';
      syncEngine.setActiveUser(uid);

      // Offline repository with null remoteRepo simulates disconnected device
      final offlineOnlyRepo = OfflineFirstUserDataRepository(
        localRepo: localUserDataRepo,
        remoteRepo: null, // Device offline, remote unavailable
        syncEngine: null,
      );

      final progress = UserProgress(
        storyId: 'omar-ibn-al-khattab',
        isStarted: true,
        isCompleted: true,
        scrollPercent: 1.0,
        completedAt: DateTime.now().toUtc(),
      );

      await offlineOnlyRepo.saveProgress(uid, progress);

      // Local state is updated immediately
      final local = await localUserDataRepo.getProgress(uid, 'omar-ibn-al-khattab');
      expect(local, isNotNull);
      expect(local!.isCompleted, isTrue);

      // Mutation is queued in durable Isar table
      final queueItems = await localUserDataRepo.getPendingQueueItems(uid);
      expect(queueItems.length, 1);
      expect(queueItems.first.entityType, 'progress');
      expect(queueItems.first.entityId, 'omar-ibn-al-khattab');

      // Remote Firestore does NOT have it yet
      final firestoreDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('progress')
          .doc('omar-ibn-al-khattab')
          .get();
      expect(firestoreDoc.exists, isFalse);
    });

    test('Test 3 — Reconnect drains durable pending mutation to Firestore', () async {
      const uid = 'user_reconnect_003';
      syncEngine.setActiveUser(uid);

      // Simulate offline action
      final offlineOnlyRepo = OfflineFirstUserDataRepository(
        localRepo: localUserDataRepo,
        remoteRepo: null,
        syncEngine: null,
      );

      await offlineOnlyRepo.saveProgress(
        uid,
        UserProgress(
          storyId: 'uthman-ibn-affan',
          isStarted: true,
          isCompleted: true,
          scrollPercent: 1.0,
          completedAt: DateTime.now().toUtc(),
        ),
      );

      expect(await localUserDataRepo.hasPendingMutationFor(uid, 'progress', 'uthman-ibn-affan'), isTrue);

      // Network returns: drain mutation queue
      await syncEngine.drainMutationQueue(uid);

      // Remote Firestore now has the progress
      final firestoreDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('progress')
          .doc('uthman-ibn-affan')
          .get();
      expect(firestoreDoc.exists, isTrue);
      expect(firestoreDoc.data()?['isCompleted'], isTrue);

      // Pending queue is no longer pending
      expect(await localUserDataRepo.hasPendingMutationFor(uid, 'progress', 'uthman-ibn-affan'), isFalse);
    });

    test('Test 4 — Achievement unlock persists remotely to Firestore and ignores locked items', () async {
      const uid = 'user_achievement_004';
      syncEngine.setActiveUser(uid);

      // 1. Partial progress (locked achievement) should NOT enqueue or push to Firestore
      final lockedAchievement = UserAchievement(
        achievementId: SystemAchievements.stories5.id,
        isUnlocked: false,
        progressValue: 3,
        targetValue: 5,
      );
      await offlineFirstRepo.saveUserAchievement(uid, lockedAchievement);

      // Verify not in Firestore
      final lockedDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('achievements')
          .doc(SystemAchievements.stories5.id)
          .get();
      expect(lockedDoc.exists, isFalse);

      // 2. Newly unlocked achievement persists to Firestore
      final unlockedAchievement = UserAchievement(
        achievementId: SystemAchievements.firstStory.id,
        isUnlocked: true,
        progressValue: 1,
        targetValue: 1,
        unlockedAt: DateTime.now().toUtc(),
      );
      await offlineFirstRepo.saveUserAchievement(uid, unlockedAchievement);

      // Verify local Isar state
      final local = await localUserDataRepo.getUserAchievements(uid);
      expect(local.any((a) => a.achievementId == SystemAchievements.firstStory.id && a.isUnlocked), isTrue);

      // Verify Firestore state
      final unlockedDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('achievements')
          .doc(SystemAchievements.firstStory.id)
          .get();
      expect(unlockedDoc.exists, isTrue);
      expect(unlockedDoc.data()?['isUnlocked'], isTrue);
      expect(unlockedDoc.data()?['achievementId'], SystemAchievements.firstStory.id);
    });

    test('Test 5 — App restart preserves pending mutations and resumes synchronization', () async {
      const uid = 'user_restart_005';
      final isarDbName = isar.name;

      // 1. Create offline progress
      final offlineRepo = OfflineFirstUserDataRepository(
        localRepo: localUserDataRepo,
        remoteRepo: null,
        syncEngine: null,
      );
      await offlineRepo.saveProgress(
        uid,
        UserProgress(
          storyId: 'ali-ibn-abi-talib',
          isStarted: true,
          isCompleted: true,
          scrollPercent: 1.0,
          completedAt: DateTime.now().toUtc(),
        ),
      );

      // 2. Terminate app: close engine and Isar without deleting files
      syncEngine.dispose();
      await isar.close(deleteFromDisk: false);

      // 3. Reopen app: re-open existing Isar database
      final reopenedIsar = await Isar.open(
        schemas,
        directory: tempDir.path,
        name: isarDbName,
      );
      final newUserDataRepo = LocalUserDataRepository(reopenedIsar);
      final newStoryRepo = LocalStoryRepository(reopenedIsar);
      final newCategoryRepo = LocalCategoryRepository(reopenedIsar);
      final newContentRepo = LocalContentRepository(reopenedIsar);

      // Verify pending queue item survived app termination
      final pendingAfterRestart = await newUserDataRepo.getPendingQueueItems(uid);
      expect(pendingAfterRestart.length, 1);
      expect(pendingAfterRestart.first.entityId, 'ali-ibn-abi-talib');

      // 4. Start new sync engine and synchronize
      final newSyncEngine = SyncEngine(
        firestore: fakeFirestore,
        isar: reopenedIsar,
        storyRepo: newStoryRepo,
        categoryRepo: newCategoryRepo,
        contentRepo: newContentRepo,
        userDataRepo: newUserDataRepo,
        connectivityService: connectivityService,
      );
      newSyncEngine.setActiveUser(uid);
      await newSyncEngine.drainMutationQueue(uid);

      // Verify remote Firestore now contains progress
      final firestoreDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('progress')
          .doc('ali-ibn-abi-talib')
          .get();
      expect(firestoreDoc.exists, isTrue);
      expect(firestoreDoc.data()?['isCompleted'], isTrue);

      // Clean up reopened database
      newSyncEngine.dispose();
      await reopenedIsar.close(deleteFromDisk: true);
    });

    test('Test 6 — App data deletion / reinstall restores progress & achievements from Firestore', () async {
      const uid = 'user_reinstall_006';
      syncEngine.setActiveUser(uid);

      // 1. User completes 2 stories and unlocks 2 achievements on Android while online
      await offlineFirstRepo.saveProgress(
        uid,
        UserProgress(storyId: 'story_1', isCompleted: true, scrollPercent: 1.0),
      );
      await offlineFirstRepo.saveProgress(
        uid,
        UserProgress(storyId: 'story_2', isCompleted: true, scrollPercent: 1.0),
      );
      await offlineFirstRepo.saveUserAchievement(
        uid,
        UserAchievement(
          achievementId: SystemAchievements.firstStory.id,
          isUnlocked: true,
          targetValue: 1,
          unlockedAt: DateTime.now().toUtc(),
        ),
      );
      await offlineFirstRepo.saveUserAchievement(
        uid,
        UserAchievement(
          achievementId: SystemAchievements.firstBookmark.id,
          isUnlocked: true,
          targetValue: 1,
          unlockedAt: DateTime.now().toUtc(),
        ),
      );

      // Verify Firestore has the data
      final remoteProgress = await firestoreUserDataRepo.getAllProgress(uid);
      expect(remoteProgress.length, 2);
      final remoteAchievements = await firestoreUserDataRepo.getUserAchievements(uid);
      expect(remoteAchievements.length, 2);

      // 2. Simulate complete app data deletion: wipe local Isar completely
      syncEngine.dispose();
      await isar.close(deleteFromDisk: true);

      // 3. User re-installs app: fresh new Isar database is created
      final freshIsar = await Isar.open(
        schemas,
        directory: tempDir.path,
        name: 'fresh_install_${DateTime.now().microsecondsSinceEpoch}',
      );
      final freshLocalUserDataRepo = LocalUserDataRepository(freshIsar);
      final freshStoryRepo = LocalStoryRepository(freshIsar);
      final freshCategoryRepo = LocalCategoryRepository(freshIsar);
      final freshContentRepo = LocalContentRepository(freshIsar);

      // Verify fresh install has NO local progress or achievements initially
      expect(await freshLocalUserDataRepo.getAllProgress(uid), isEmpty);
      expect(await freshLocalUserDataRepo.getUserAchievements(uid), isEmpty);

      // 4. User logs in with same UID -> SyncEngine hydrates from Firestore
      final freshSyncEngine = SyncEngine(
        firestore: fakeFirestore,
        isar: freshIsar,
        storyRepo: freshStoryRepo,
        categoryRepo: freshCategoryRepo,
        contentRepo: freshContentRepo,
        userDataRepo: freshLocalUserDataRepo,
        connectivityService: connectivityService,
      );

      freshSyncEngine.setActiveUser(uid);
      await freshSyncEngine.syncRemoteUserData(uid);

      // 5. Verify local state was fully restored from Firestore
      final restoredProgress = await freshLocalUserDataRepo.getCompletedProgress(uid);
      expect(restoredProgress.length, 2);
      expect(restoredProgress.map((p) => p.storyId).toSet(), containsAll(['story_1', 'story_2']));

      final restoredAchievements = await freshLocalUserDataRepo.getUserAchievements(uid);
      expect(restoredAchievements.length, 2);
      expect(
        restoredAchievements.map((a) => a.achievementId).toSet(),
        containsAll([
          SystemAchievements.firstStory.id,
          SystemAchievements.firstBookmark.id,
        ]),
      );

      // Clean up fresh database
      freshSyncEngine.dispose();
      await freshIsar.close(deleteFromDisk: true);
    });

    test('Test 7 — User isolation: progress and mutations of User A never leak to User B', () async {
      const userA = 'user_A_111';
      const userB = 'user_B_222';

      syncEngine.setActiveUser(userA);
      await offlineFirstRepo.saveProgress(
        userA,
        UserProgress(storyId: 'story_A', isCompleted: true, scrollPercent: 1.0),
      );

      syncEngine.setActiveUser(userB);
      await offlineFirstRepo.saveProgress(
        userB,
        UserProgress(storyId: 'story_B', isCompleted: true, scrollPercent: 1.0),
      );

      // Verify User A progress in Firestore
      final docA = await fakeFirestore
          .collection('users')
          .doc(userA)
          .collection('progress')
          .doc('story_A')
          .get();
      expect(docA.exists, isTrue);

      final docANotB = await fakeFirestore
          .collection('users')
          .doc(userA)
          .collection('progress')
          .doc('story_B')
          .get();
      expect(docANotB.exists, isFalse);

      // Verify User B progress in Firestore
      final docB = await fakeFirestore
          .collection('users')
          .doc(userB)
          .collection('progress')
          .doc('story_B')
          .get();
      expect(docB.exists, isTrue);

      final docBNotA = await fakeFirestore
          .collection('users')
          .doc(userB)
          .collection('progress')
          .doc('story_A')
          .get();
      expect(docBNotA.exists, isFalse);

      // Verify local Isar isolation
      final localA = await localUserDataRepo.getAllProgress(userA);
      expect(localA.map((p) => p.storyId).toList(), ['story_A']);

      final localB = await localUserDataRepo.getAllProgress(userB);
      expect(localB.map((p) => p.storyId).toList(), ['story_B']);
    });
  });
}
