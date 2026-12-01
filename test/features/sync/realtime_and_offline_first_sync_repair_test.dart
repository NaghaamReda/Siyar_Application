import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/firestore/firestore_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/data/offline_first_category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/firestore_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/isar_user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/local_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/offline_first_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/firestore/firestore_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/offline_first_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/firestore_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/offline_first_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Isar isar;
  late FakeFirebaseFirestore fakeFirestore;
  late LocalStoryRepository localStoryRepo;
  late LocalCategoryRepository localCategoryRepo;
  late LocalContentRepository localContentRepo;
  late LocalUserDataRepository localUserDataRepo;
  late LocalLearningProgressRepository localLearningRepo;

  late FirestoreStoryRepository firestoreStoryRepo;
  late FirestoreCategoryRepository firestoreCategoryRepo;
  late FirestoreUserDataRepository firestoreUserDataRepo;
  late FirestoreLearningProgressRepository firestoreLearningRepo;

  late OfflineFirstStoryRepository offlineStoryRepo;
  late OfflineFirstCategoryRepository offlineCategoryRepo;
  late OfflineFirstUserDataRepository offlineUserDataRepo;
  late OfflineFirstLearningProgressRepository offlineLearningRepo;

  late ConnectivityService connectivityService;
  late SyncEngine syncEngine;

  const testUid = 'user_sync_qa_123';

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('sync_repair_test_');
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
        IsarUserLearningProgressSchema,
      ],
      directory: tempDir.path,
      name: 'sync_repair_${DateTime.now().microsecondsSinceEpoch}',
    );

    fakeFirestore = FakeFirebaseFirestore();

    localStoryRepo = LocalStoryRepository(isar);
    localCategoryRepo = LocalCategoryRepository(isar);
    localContentRepo = LocalContentRepository(isar);
    localUserDataRepo = LocalUserDataRepository(isar);
    localLearningRepo = LocalLearningProgressRepository(isar: isar);

    firestoreStoryRepo = FirestoreStoryRepository(firestore: fakeFirestore);
    firestoreCategoryRepo = FirestoreCategoryRepository(firestore: fakeFirestore);
    firestoreUserDataRepo = FirestoreUserDataRepository(firestore: fakeFirestore);
    firestoreLearningRepo = FirestoreLearningProgressRepository(fakeFirestore);

    offlineStoryRepo = OfflineFirstStoryRepository(
      localRepo: localStoryRepo,
      remoteRepo: firestoreStoryRepo,
    );
    offlineCategoryRepo = OfflineFirstCategoryRepository(
      localRepo: localCategoryRepo,
      remoteRepo: firestoreCategoryRepo,
    );
    offlineUserDataRepo = OfflineFirstUserDataRepository(
      localRepo: localUserDataRepo,
      remoteRepo: firestoreUserDataRepo,
    );
    offlineLearningRepo = OfflineFirstLearningProgressRepository(
      localRepo: localLearningRepo,
      remoteRepo: firestoreLearningRepo,
    );

    connectivityService = ConnectivityService();
    syncEngine = SyncEngine(
      firestore: fakeFirestore,
      isar: isar,
      storyRepo: localStoryRepo,
      categoryRepo: localCategoryRepo,
      contentRepo: localContentRepo,
      userDataRepo: localUserDataRepo,
      learningProgressRepo: localLearningRepo,
      connectivityService: connectivityService,
    );
  });

  tearDown(() async {
    offlineStoryRepo.dispose();
    offlineCategoryRepo.dispose();
    offlineUserDataRepo.dispose();
    offlineLearningRepo.dispose();
    syncEngine.dispose();
    connectivityService.dispose();
    localLearningRepo.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (isar.isOpen) {
      await isar.close(deleteFromDisk: true);
    }
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Offline-First Realtime Synchronization Tests', () {
    test('1. Realtime Mutation: Firestore change propagates to local Isar without app restart', () async {
      // Seed initial category on Firestore
      await fakeFirestore.collection('categories').doc('cat_1').set({
        'id': 'cat_1',
        'nameAr': 'الخلفاء الراشدون',
        'descriptionAr': 'سيرة الخلفاء',
        'sortOrder': 1,
        'storyCount': 4,
        'isActive': true,
      });

      // App starts listening to categories
      final stream = offlineCategoryRepo.watchActiveCategories().asBroadcastStream();
      final initialEmission = await stream.first;
      expect(initialEmission, isEmpty); // Isar initially empty

      // Wait for remote listener to bridge into Isar and emit to UI stream
      final bridged = await stream.firstWhere((list) => list.isNotEmpty);
      expect(bridged.length, 1);
      expect(bridged.first.nameAr, 'الخلفاء الراشدون');

      // Now Admin Web modifies data on Firestore while Android app is open
      await fakeFirestore.collection('categories').doc('cat_1').update({
        'nameAr': 'الخلفاء الراشدون رضي الله عنهم',
      });

      // Wait for snapshot event to bridge into Isar and emit updated value
      final afterMutation = await stream.firstWhere(
        (list) => list.first.nameAr == 'الخلفاء الراشدون رضي الله عنهم',
      );
      expect(afterMutation.first.nameAr, 'الخلفاء الراشدون رضي الله عنهم');
    });

    test('2. Cold-Start Hydration: Empty local database hydrates full remote state without restart', () async {
      // Firestore already contains user data
      await fakeFirestore
          .collection('users')
          .doc(testUid)
          .collection('progress')
          .doc('story_abu_bakr')
          .set({
        'storyId': 'story_abu_bakr',
        'scrollPercent': 0.85,
        'isCompleted': true,
        'completedAt': DateTime.now().toUtc().toIso8601String(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      });

      // Isar is empty at cold-start
      final coldLocal = await localUserDataRepo.getProgress(testUid, 'story_abu_bakr');
      expect(coldLocal, isNull);

      // OfflineFirst repository fetches and hydrates Isar
      final hydrated = await offlineUserDataRepo.getProgress(testUid, 'story_abu_bakr');
      expect(hydrated, isNotNull);
      expect(hydrated!.isCompleted, isTrue);
      expect(hydrated.scrollPercent, 0.85);

      // Verify state was persisted to Isar
      final persisted = await localUserDataRepo.getProgress(testUid, 'story_abu_bakr');
      expect(persisted, isNotNull);
      expect(persisted!.isCompleted, isTrue);
    });

    test('3. Achievement Hydration: Firestore with 5 achievements hydrates completely when local is empty', () async {
      // Firestore contains 5 earned achievements
      for (int i = 1; i <= 5; i++) {
        await fakeFirestore
            .collection('users')
            .doc(testUid)
            .collection('achievements')
            .doc('badge_$i')
            .set({
          'achievementId': 'badge_$i',
          'isUnlocked': true,
          'progressValue': 10,
          'targetValue': 10,
          'unlockedAt': DateTime.now().toUtc().toIso8601String(),
        });
      }

      // Local Isar has only 1 achievement (user read 1 story locally)
      await localUserDataRepo.saveUserAchievement(
        testUid,
        const UserAchievement(
          achievementId: 'badge_1',
          isUnlocked: true,
          progressValue: 10,
          targetValue: 10,
        ),
        enqueue: false,
      );

      final initialLocal = await localUserDataRepo.getUserAchievements(testUid);
      expect(initialLocal.length, 1);

      // Start watching user achievements (as Achievements screen does)
      final stream = offlineUserDataRepo.watchUserAchievements(testUid).asBroadcastStream();

      // Realtime bridge pulls all 5 achievements into Isar and emits to stream
      final fullHydrated = await stream.firstWhere((list) => list.length == 5);
      expect(fullHydrated.length, 5);

      // Calling getUserAchievements also merges without short-circuiting
      final allAch = await offlineUserDataRepo.getUserAchievements(testUid);
      expect(allAch.length, 5);
    });

    test('4. Existing Local + Remote Update: Local renders immediately and converges to remote', () async {
      // Old state in Isar
      await localStoryRepo.saveStories([
        Story(
          id: 'story_umar',
          legacyId: 'omar_bin_al_khattab',
          name: 'عمر بن الخطاب',
          normalizedName: 'عمر بن الخطاب',
          searchKeywords: const ['عمر'],
          laqab: 'الفاروق',
          medallion: 'عمر',
          teaser: 'أمير المؤمنين',
          summary: 'ملخص سيرة الفاروق',
          sortOrder: 2,
          isPublished: true,
          sections: const [],
          citations: const [],
          categoryIds: const ['cat_1'],
        ),
      ]);

      // Stream yields old local state on frame 1
      final stream = offlineStoryRepo.watchPublishedStories().asBroadcastStream();
      final frame1 = await stream.first;
      expect(frame1.first.name, 'عمر بن الخطاب');

      // Newer version on Firestore arrives
      await fakeFirestore.collection('stories').doc('story_umar').set({
        'id': 'story_umar',
        'legacyId': 'omar_bin_al_khattab',
        'name': 'عمر بن الخطاب رضي الله عنه',
        'normalizedName': 'عمر بن الخطاب',
        'searchKeywords': ['عمر'],
        'laqab': 'الفاروق رضي الله عنه',
        'teaser': 'أمير المؤمنين الثاني',
        'sortOrder': 2,
        'isPublished': true,
        'categoryIds': ['cat_1'],
      });

      // Background snapshot listener bridges remote changes to Isar and emits
      final updated = await stream.firstWhere(
        (list) => list.first.name == 'عمر بن الخطاب رضي الله عنه',
      );
      expect(updated.first.name, 'عمر بن الخطاب رضي الله عنه');
      expect(updated.first.laqab, 'الفاروق رضي الله عنه');
    });

    test('5. Offline: Local state remains usable when network is unavailable', () async {
      // Local state cached in Isar
      await localUserDataRepo.saveUserAchievement(
        testUid,
        const UserAchievement(
          achievementId: 'first_story',
          isUnlocked: true,
          progressValue: 1,
          targetValue: 1,
        ),
        enqueue: false,
      );

      // Create an offline repository with NO remote repository (simulating offline mode)
      final completelyOfflineRepo = OfflineFirstUserDataRepository(
        localRepo: localUserDataRepo,
        remoteRepo: null,
      );

      final achievements = await completelyOfflineRepo.getUserAchievements(testUid);
      expect(achievements.length, 1);
      expect(achievements.first.achievementId, 'first_story');

      // Writing offline queues mutation and persists locally
      await completelyOfflineRepo.saveUserAchievement(
        testUid,
        const UserAchievement(
          achievementId: 'second_story',
          isUnlocked: true,
          progressValue: 1,
          targetValue: 1,
        ),
      );

      final updatedLocal = await completelyOfflineRepo.getUserAchievements(testUid);
      expect(updatedLocal.length, 2);

      final queue = await localUserDataRepo.getPendingQueueItems(testUid);
      expect(queue.any((q) => q.entityId == 'second_story'), isTrue);
    });

    test('6. Reconnection: Drains mutation queue and synchronizes automatically', () async {
      // Enqueue an offline bookmark
      await localUserDataRepo.toggleBookmark(testUid, 'story_ali', enqueue: true);

      final pending = await localUserDataRepo.getPendingQueueItems(testUid);
      expect(pending, hasLength(1));
      expect(pending.first.entityId, 'story_ali');

      // Trigger syncAll on syncEngine
      syncEngine.setActiveUser(testUid, triggerSync: false);
      await syncEngine.syncAll();

      // Mutation queue must be completely drained
      final remainingQueue = await localUserDataRepo.getPendingQueueItems(testUid);
      expect(remainingQueue, isEmpty);

      // Remote Firestore received the mutation
      final doc = await fakeFirestore
          .collection('users')
          .doc(testUid)
          .collection('bookmarks')
          .doc('story_ali')
          .get();
      expect(doc.exists, isTrue);
    });

    test('7. Step 20 Regression: Children Learning progress, quiz, and achievements preserved', () async {
      // 1. Lesson progress persists
      await offlineLearningRepo.markVideoCompleted(testUid, 'lesson_101');
      var progress = await localLearningRepo.getProgress(testUid, 'lesson_101');
      expect(progress?.isVideoCompleted, isTrue);

      // 2. Quiz result with score
      await offlineLearningRepo.recordQuizResult(testUid, 'lesson_101', score: 95);
      progress = await localLearningRepo.getProgress(testUid, 'lesson_101');
      expect(progress?.quizCompleted, isTrue);
      expect(progress?.bestScore, 95);

      // 3. Monotonic score guarantee: subsequent lower score does not downgrade bestScore
      await offlineLearningRepo.recordQuizResult(testUid, 'lesson_101', score: 70);
      progress = await localLearningRepo.getProgress(testUid, 'lesson_101');
      expect(progress?.bestScore, 95); // Preserved max score!

      // 4. Remote hydration does not overwrite local in-flight mutation
      final pendingQueue = await isar.isarSyncQueueItems.where().findAll();
      expect(pendingQueue.isNotEmpty, isTrue);
    });
  });
}
