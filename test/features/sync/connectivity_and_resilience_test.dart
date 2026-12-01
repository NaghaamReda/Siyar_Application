import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/core/sync/sync_status.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/offline_first_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Isar isar;
  late FakeFirebaseFirestore fakeFirestore;
  late LocalStoryRepository storyRepo;
  late LocalCategoryRepository categoryRepo;
  late LocalContentRepository contentRepo;
  late LocalUserDataRepository userDataRepo;
  late OfflineFirstStoryRepository offlineStoryRepo;
  late ConnectivityService connectivityService;
  late SyncEngine syncEngine;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('isar_resilience_test_');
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
      name: 'resilience_test_${DateTime.now().microsecondsSinceEpoch}',
    );

    fakeFirestore = FakeFirebaseFirestore();
    storyRepo = LocalStoryRepository(isar);
    categoryRepo = LocalCategoryRepository(isar);
    contentRepo = LocalContentRepository(isar);
    userDataRepo = LocalUserDataRepository(isar);
    offlineStoryRepo = OfflineFirstStoryRepository(localRepo: storyRepo);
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

  group('Phase 07: Connectivity, Resilience & Failure Handling', () {
    test('1. First launch completely offline does not crash and preserves offline state', () async {
      // Empty local database, remote unavailable (e.g. throws)
      expect(await syncEngine.isHydrationComplete(), isFalse);

      final stories = await offlineStoryRepo.getPublishedStories();
      expect(stories.isEmpty, isTrue); // Graceful empty list, zero crash
      expect(syncEngine.currentStatus.phase, SyncPhase.idle);
    });

    test('2. Poison mutations (exceeding max retries) do not block subsequent queue items', () async {
      const uid = 'test_poison_user';
      syncEngine.setActiveUser(uid);

      // Enqueue a poison mutation (manually increment retryCount to 5)
      await userDataRepo.saveProgress(
        uid,
        UserProgress(
          storyId: 'poison_story',
          isStarted: true,
          isCompleted: false,
          scrollPercent: 0.1,
        ),
      );
      final items = await userDataRepo.getPendingQueueItems(uid);
      await userDataRepo.updateQueueItemFailure(
        items.first.id,
        5,
        'Simulated poison payload error',
      );

      // Enqueue a valid mutation behind it
      await userDataRepo.toggleBookmark(uid, 'valid_story');

      // Drain queue
      await syncEngine.drainMutationQueue(uid);

      // The valid bookmark MUST have been processed despite the poison item at the head of the queue!
      final bookmarkSnap = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('bookmarks')
          .doc('valid_story')
          .get();
      expect(bookmarkSnap.exists, isTrue);

      // The poison item remains isolated
      final remaining = await userDataRepo.getPendingQueueItems(uid);
      expect(remaining.length, 1);
      expect(remaining.first.entityId, 'poison_story');
    });

    test('3. Connectivity trigger initializes and listens without custom polling or DNS loops', () async {
      expect(connectivityService.onInterfaceSignal, isNotNull);
      expect(connectivityService.onConnectivityChanged, isNotNull);

      // Verify no exceptions on initialize
      syncEngine.initialize();
      expect(syncEngine.currentStatus.phase, SyncPhase.idle);
    });
  });

  group('Phase 07: Performance & Latency Benchmarks', () {
    test(
      '4. Benchmark: Cold local read median is <= 80 ms over 30 runs',
      () async {
        // Pre-seed local database with sample corpus (30 biographies)
        final sampleStories = List.generate(
          30,
          (i) => Story(
            id: 'companion-$i',
            legacyId: 'companion-$i',
            name: 'الصحابي $i',
            normalizedName: 'الصحابي $i',
            searchKeywords: ['الصحابي', '$i'],
            medallion: 'ص',
            teaser: 'نبذة عن الصحابي $i',
            categoryIds: const ['kholafa'],
            summary: 'موجز السيرة التاريخية',
            sections: [
              StorySection(
                title: 'القسم الأول',
                body: 'نص تاريخي موثق عن الصحابي $i',
              ),
              StorySection(
                title: 'القسم الثاني',
                body: 'تفاصيل إضافية عن السيرة',
              ),
            ],
            citations: const [
              StoryCitation(
                rawText: '«الإصابة في تمييز الصحابة»',
                workTitle: 'الإصابة',
              ),
            ],
            sortOrder: i + 1,
            isPublished: true,
          ),
        );
        await storyRepo.saveStories(sampleStories);

        final latencies = <int>[];

        // 30 runs
        for (int i = 0; i < 30; i++) {
          final stopwatch = Stopwatch()..start();
          final results = await storyRepo.getPublishedStories();
          stopwatch.stop();
          expect(results.length, 30);
          latencies.add(stopwatch.elapsedMilliseconds);
        }

        latencies.sort();
        final median = latencies[latencies.length ~/ 2];

        // Verification constraint: Cold read median <= 80 ms
        expect(
          median,
          lessThanOrEqualTo(80),
          reason: 'Cold read median ($median ms) must be <= 80 ms',
        );
      },
    );

    test(
      '5. Benchmark: Warm category read median is <= 15 ms over 50 runs',
      () async {
        final sampleCategory = const Category(
          id: 'kholafa',
          nameAr: 'الخلفاء الراشدون',
          descriptionAr: 'سيرة الخلفاء الأربعة',
          sortOrder: 1,
          storyCount: 4,
        );
        await categoryRepo.saveCategories([sampleCategory]);

        final latencies = <int>[];

        // 50 runs
        for (int i = 0; i < 50; i++) {
          final stopwatch = Stopwatch()..start();
          final cat = await categoryRepo.getCategoryById('kholafa');
          stopwatch.stop();
          expect(cat, isNotNull);
          latencies.add(stopwatch.elapsedMilliseconds);
        }

        latencies.sort();
        final median = latencies[latencies.length ~/ 2];

        // Verification constraint: Warm category read median <= 15 ms
        expect(
          median,
          lessThanOrEqualTo(15),
          reason: 'Warm category read median ($median ms) must be <= 15 ms',
        );
      },
    );
  });
}
