import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';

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
    tempDir = Directory.systemTemp.createTempSync(
      'isar_offline_failures_test_',
    );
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
      name: 'sync_fail_test_${DateTime.now().microsecondsSinceEpoch}',
    );

    fakeFirestore = FakeFirebaseFirestore();
    storyRepo = LocalStoryRepository(isar);
    categoryRepo = LocalCategoryRepository(isar);
    contentRepo = LocalContentRepository(isar);
    userDataRepo = LocalUserDataRepository(isar);
    connectivityService = ConnectivityService(
      debounceDuration: const Duration(milliseconds: 10),
    );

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

  group('Offline / Sync Failure QA (Phase 12)', () {
    test('1. Checkpoint integrity: zero updates prevent rollback and maintain exact cursor', () async {
      final story = Story(
        id: 'abu-bakr',
        legacyId: 'abu-bakr',
        name: 'أبو بكر الصديق',
        normalizedName: 'ابو بكر الصديق',
        searchKeywords: const ['ابو'],
        medallion: 'أ',
        teaser: 'الصديق',
        categoryIds: const ['kholafa'],
        summary: 'موجز',
        sections: const [],
        citations: const [],
        sortOrder: 1,
        isPublished: true,
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      await fakeFirestore
          .collection('stories')
          .doc(story.id)
          .set(StoryDto.toMap(story));

      // Initial delta sync
      await syncEngine.performDeltaSync();
      final meta1 = await syncEngine.getMetadata('stories');
      expect(meta1, isNotNull);

      // Perform second delta sync with no remote changes
      await syncEngine.performDeltaSync();
      final meta2 = await syncEngine.getMetadata('stories');

      expect(meta2!.lastSyncedAt, equals(meta1!.lastSyncedAt));
      expect(meta2.lastSyncedDocId, equals(meta1.lastSyncedDocId));
    });

    test('2. Rapid offline reading progress updates maintain monotonic completion and intact queue', () async {
      const uid = 'rapid_reader_user';
      syncEngine.setActiveUser(uid);

      // User rapidly reads across multiple sections offline
      for (int i = 1; i <= 5; i++) {
        await userDataRepo.saveProgress(
          uid,
          UserProgress(
            storyId: 'ali-ibn-abi-talib',
            isStarted: true,
            isCompleted: i == 5, // Completed on final update
            scrollPercent: i * 0.2,
            lastReadAt: DateTime.utc(2026, 5, 1, 10, i),
            updatedAt: DateTime.utc(2026, 5, 1, 10, i),
          ),
        );
      }

      // Check local state
      final currentProg = await userDataRepo.getProgress(
        uid,
        'ali-ibn-abi-talib',
      );
      expect(currentProg, isNotNull);
      expect(currentProg!.isCompleted, isTrue);
      expect(currentProg.scrollPercent, equals(1.0));

      // Check mutation queue is bounded and retains valid entries
      final queueItems = await userDataRepo.getPendingQueueItems(uid);
      expect(queueItems.isNotEmpty, isTrue);

      // Draining commits valid state to Firestore
      await syncEngine.drainMutationQueue(uid);

      final snap = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('progress')
          .doc('ali-ibn-abi-talib')
          .get();

      expect(snap.exists, isTrue);
      expect(snap.data()?['isCompleted'], isTrue);
      expect(snap.data()?['scrollPercent'], equals(1.0));
    });

    test('3. Network failure simulation during mutation queue preserves items and avoids data loss', () async {
      const uid = 'network_drop_user';
      syncEngine.setActiveUser(uid);

      // Enqueue bookmark while offline
      await userDataRepo.toggleBookmark(uid, 'saad-ibn-abi-waqqas');
      final items = await userDataRepo.getPendingQueueItems(uid);
      expect(items.length, 1);

      // Simulate a transient failure during queue processing by registering retry count
      await userDataRepo.updateQueueItemFailure(
        items.first.id,
        1,
        'Transient network socket timeout',
      );

      // Verify item remains in queue for next reconnect cycle
      final remaining = await userDataRepo.getPendingQueueItems(uid);
      expect(remaining.length, 1);
      expect(remaining.first.retryCount, 1);

      // Successful retry on reconnect
      await syncEngine.drainMutationQueue(uid);

      final firestoreSnap = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('bookmarks')
          .doc('saad-ibn-abi-waqqas')
          .get();

      expect(firestoreSnap.exists, isTrue);
    });
  });
}
