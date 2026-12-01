import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/features/achievements/data/firestore/achievement_dto.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/firestore/category_dto.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/quotes/data/firestore/quote_dto.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/references/data/firestore/reference_work_dto.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/timeline/data/firestore/timeline_event_dto.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/data/firestore/wisdom_article_dto.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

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
    tempDir = Directory.systemTemp.createTempSync('isar_sync_test_');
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
      name: 'sync_test_${DateTime.now().microsecondsSinceEpoch}',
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

  group('Phase 07: Initial Hydration & Checkpoint Lifecycle', () {
    test('1. Initial hydration executes in strict dependency order and marks completion', () async {
      // Seed remote Firestore
      final cat = const Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'سيرة الخلفاء الأربعة',
        sortOrder: 1,
        storyCount: 4,
      );
      await fakeFirestore
          .collection('categories')
          .doc(cat.id)
          .set(CategoryDto.toMap(cat));

      final ref = const ReferenceWork(
        id: 'ref-01',
        title: 'سير أعلام النبلاء',
        author: 'الذهبي',
        deathYear: 'ت ٧٤٨هـ',
        deathYearAH: 748,
        sortOrder: 1,
      );
      await fakeFirestore
          .collection('reference_works')
          .doc(ref.id)
          .set(ReferenceWorkDto.toMap(ref));

      final event = const TimelineEvent(
        id: 'event-01',
        yearCE: 622,
        badge: '١هـ / ٦٢٢م',
        datetimeTag: '0622',
        title: 'الهجرة النبوية',
        description: 'هجرة النبي إلى المدينة',
        sortOrder: 1,
      );
      await fakeFirestore
          .collection('timeline_events')
          .doc(event.id)
          .set(TimelineEventDto.toMap(event));

      final art = const WisdomArticle(
        id: 'wisdom-01',
        numberBadge: '١',
        title: 'فصل الخطاب',
        body: 'مقال تربوي موثق',
        sortOrder: 1,
      );
      await fakeFirestore
          .collection('wisdom_articles')
          .doc(art.id)
          .set(WisdomArticleDto.toMap(art));

      final quote = const Quote(
        id: 'quote-01',
        text: 'أرحنا بها يا بلال',
        source: 'سنن أبي داود',
        sortOrder: 1,
      );
      await fakeFirestore
          .collection('quotes')
          .doc(quote.id)
          .set(QuoteDto.toMap(quote));

      final ach = const Achievement(
        id: 'ach-01',
        titleAr: 'القارئ الأول',
        descriptionAr: 'قراءة سيرة واحدة',
        badgeIcon: 'book',
        targetValue: 1,
        sortOrder: 1,
      );
      await fakeFirestore
          .collection('achievements')
          .doc(ach.id)
          .set(AchievementDto.toMap(ach));

      final story = Story(
        id: 'bura-a',
        legacyId: "bura'a",
        name: 'البراء بن مالك',
        normalizedName: 'البراء بن مالك',
        searchKeywords: const ['البراء'],
        medallion: 'ب',
        teaser: 'فارس الأنصار',
        categoryIds: const ['kholafa'],
        summary: 'موجز تاريخي',
        sections: const [StorySection(title: 'البطولة', body: 'اقتحم الحديقة')],
        citations: const [
          StoryCitation(rawText: 'الاستيعاب', workTitle: 'الاستيعاب'),
        ],
        sortOrder: 41,
        isPublished: true,
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      await fakeFirestore
          .collection('stories')
          .doc(story.id)
          .set(StoryDto.toMap(story));

      expect(await syncEngine.isHydrationComplete(), isFalse);

      // Perform hydration
      await syncEngine.performInitialHydration();

      expect(await syncEngine.isHydrationComplete(), isTrue);

      // Verify all cached entities in Isar
      final localStories = await storyRepo.getPublishedStories();
      expect(localStories.length, 1);
      expect(localStories.first.id, 'bura-a');
      expect(localStories.first.legacyId, "bura'a");
      expect(localStories.first.sections.first.title, 'البطولة');
      expect(localStories.first.citations.first.rawText, 'الاستيعاب');

      final localCats = await categoryRepo.getActiveCategories();
      expect(localCats.length, 1);
      expect(localCats.first.id, 'kholafa');

      final localTimeline = await contentRepo.getTimelineEvents();
      expect(localTimeline.length, 1);
      expect(localTimeline.first.id, 'event-01');

      final localAchievements = await userDataRepo.getSystemAchievements();
      expect(localAchievements.length, 1);
      expect(localAchievements.first.id, 'ach-01');

      // Verify checkpoint metadata exists
      final meta = await syncEngine.getMetadata('stories');
      expect(meta, isNotNull);
      expect(meta!.lastSyncedDocId, 'bura-a');
      expect(meta.isInitialSyncComplete, isTrue);
    });

    test('2. Resume after interrupted sync safely preserves completed phase without duplicate work', () async {
      // Seed Phase 1 in remote Firestore
      final cat = const Category(
        id: 'ansar',
        nameAr: 'الأنصار',
        descriptionAr: 'أهل يثرب',
        sortOrder: 2,
        storyCount: 42,
      );
      await fakeFirestore
          .collection('categories')
          .doc(cat.id)
          .set(CategoryDto.toMap(cat));

      final ref = const ReferenceWork(
        id: 'ref-02',
        title: 'الإصابة',
        author: 'ابن حجر',
        deathYear: 'ت ٨٥٢هـ',
        deathYearAH: 852,
        sortOrder: 2,
      );
      await fakeFirestore
          .collection('reference_works')
          .doc(ref.id)
          .set(ReferenceWorkDto.toMap(ref));

      // Simulate Phase 1 completed previously
      await categoryRepo.saveCategories([cat]);
      await contentRepo.saveReferenceWorks([ref]);
      await isar.writeTxn(() async {
        final m = IsarSyncMetadata()
          ..collectionKey = 'hydration_phase'
          ..lastSyncedAt = DateTime.now().toUtc()
          ..isInitialSyncComplete = false
          ..recordCount = 1;
        await isar.isarSyncMetadatas.put(m);
      });

      // Seed Phase 2 & 3
      final quote = const Quote(
        id: 'q-02',
        text: 'حكمة بليغة',
        source: 'نهج البلاغة',
        sortOrder: 1,
      );
      await fakeFirestore
          .collection('quotes')
          .doc(quote.id)
          .set(QuoteDto.toMap(quote));

      final story = Story(
        id: 'ali-bin-abi-talib',
        legacyId: 'ali-bin-abi-talib',
        name: 'علي بن أبي طالب',
        normalizedName: 'علي بن ابي طالب',
        searchKeywords: const ['علي'],
        medallion: 'ع',
        teaser: 'أمير المؤمنين',
        categoryIds: const ['ansar'],
        summary: 'موجز',
        sections: const [],
        citations: const [],
        sortOrder: 4,
        isPublished: true,
        updatedAt: DateTime.utc(2026, 1, 10),
      );
      await fakeFirestore
          .collection('stories')
          .doc(story.id)
          .set(StoryDto.toMap(story));

      // Resume hydration
      await syncEngine.performInitialHydration();

      expect(await syncEngine.isHydrationComplete(), isTrue);
      final stories = await storyRepo.getPublishedStories();
      expect(stories.length, 1);
      expect(stories.first.id, 'ali-bin-abi-talib');
    });
  });

  group('Phase 07: Compound Cursor Delta Sync & Tie-Breaking', () {
    test('3. Compound cursor handles identical timestamps using docId tie-breaking', () async {
      // Seed stories with the exact same server updatedAt timestamp
      final sameTimestamp = DateTime.utc(2026, 2, 1, 12, 0, 0);

      final story1 = Story(
        id: 'companion-a',
        legacyId: 'companion-a',
        name: 'صحابي أ',
        normalizedName: 'صحابي أ',
        searchKeywords: const ['أ'],
        medallion: 'أ',
        teaser: 'سيرة',
        categoryIds: const ['kholafa'],
        summary: 'موجز',
        sections: const [],
        citations: const [],
        sortOrder: 1,
        isPublished: true,
        updatedAt: sameTimestamp,
      );

      final story2 = Story(
        id: 'companion-b',
        legacyId: 'companion-b',
        name: 'صحابي ب',
        normalizedName: 'صحابي ب',
        searchKeywords: const ['ب'],
        medallion: 'ب',
        teaser: 'سيرة',
        categoryIds: const ['kholafa'],
        summary: 'موجز',
        sections: const [],
        citations: const [],
        sortOrder: 2,
        isPublished: true,
        updatedAt: sameTimestamp,
      );

      final map1 = StoryDto.toMap(story1);
      map1['updatedAt'] = Timestamp.fromDate(sameTimestamp);
      await fakeFirestore.collection('stories').doc(story1.id).set(map1);

      final map2 = StoryDto.toMap(story2);
      map2['updatedAt'] = Timestamp.fromDate(sameTimestamp);
      await fakeFirestore.collection('stories').doc(story2.id).set(map2);

      // Perform delta sync
      await syncEngine.performDeltaSync();

      final localStories = await storyRepo.getPublishedStories();
      expect(localStories.length, 2);

      // Verify checkpoint has the compound cursor
      final meta = await syncEngine.getMetadata('stories');
      expect(meta, isNotNull);
      expect(meta!.lastSyncedAt.toUtc(), sameTimestamp);
      expect(meta.lastSyncedDocId, isNotEmpty);
    });

    test('4. Zero-update delta sync does not rewrite Isar records or corrupt checkpoints', () async {
      final story = Story(
        id: 'omar-bin-al-khattab',
        legacyId: 'omar-bin-al-khattab',
        name: 'عمر بن الخطاب',
        normalizedName: 'عمر بن الخطاب',
        searchKeywords: const ['عمر'],
        medallion: 'ع',
        teaser: 'الفاروق',
        categoryIds: const ['kholafa'],
        summary: 'موجز',
        sections: const [],
        citations: const [],
        sortOrder: 2,
        isPublished: true,
        updatedAt: DateTime.utc(2026, 3, 1),
      );
      await fakeFirestore
          .collection('stories')
          .doc(story.id)
          .set(StoryDto.toMap(story));

      await syncEngine.performDeltaSync();
      final metaBefore = await syncEngine.getMetadata('stories');

      // Second sync without any remote changes
      await syncEngine.performDeltaSync();
      final metaAfter = await syncEngine.getMetadata('stories');

      expect(metaAfter!.lastSyncedAt, metaBefore!.lastSyncedAt);
      expect(metaAfter.lastSyncedDocId, metaBefore.lastSyncedDocId);
    });

    test('5. Remote unpublish immediately removes biography from local active reader queries', () async {
      // 1. Initial published story
      final story = Story(
        id: 'draft-companion',
        legacyId: 'draft-companion',
        name: 'صحابي تجريبي',
        normalizedName: 'صحابي تجريبي',
        searchKeywords: const ['تجريبي'],
        medallion: 'ت',
        teaser: 'سيرة',
        categoryIds: const ['kholafa'],
        summary: 'موجز',
        sections: const [],
        citations: const [],
        sortOrder: 10,
        isPublished: true,
        updatedAt: DateTime.utc(2026, 3, 1),
      );
      await fakeFirestore
          .collection('stories')
          .doc(story.id)
          .set(StoryDto.toMap(story));
      await syncEngine.performDeltaSync();

      expect((await storyRepo.getPublishedStories()).length, 1);

      // 2. Admin unpublishes the story remotely
      await fakeFirestore.collection('stories').doc(story.id).update({
        'isPublished': false,
        'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 3, 2)),
      });

      // 3. Delta sync + reconciliation runs
      await syncEngine.performDeltaSync();

      // Verified: Immediately disappears from public reader queries
      final published = await storyRepo.getPublishedStories();
      expect(published.isEmpty, isTrue);
    });
  });

  group('Phase 07: User Offline Mutation Queue, Coalescing, & Conflicts', () {
    const testUid = 'user_test_uid_123';

    test('6. Atomic write + durable queue insertion survives and coalesces rapid updates', () async {
      syncEngine.setActiveUser(testUid);

      final p1 = UserProgress(
        storyId: 'bura-a',
        isStarted: true,
        isCompleted: false,
        scrollPercent: 0.25,
        updatedAt: DateTime.utc(2026, 4, 1, 10, 0),
      );
      await userDataRepo.saveProgress(testUid, p1);

      // Verify local state and queue item
      var local = await userDataRepo.getProgress(testUid, 'bura-a');
      expect(local!.scrollPercent, 0.25);

      var queue = await userDataRepo.getPendingQueueItems(testUid);
      expect(queue.length, 1);
      expect(queue.first.entityType, 'progress');
      expect(queue.first.entityId, 'bura-a');

      // Rapid scroll mutation coalescing
      final p2 = UserProgress(
        storyId: 'bura-a',
        isStarted: true,
        isCompleted: false,
        scrollPercent: 0.85,
        updatedAt: DateTime.utc(2026, 4, 1, 10, 5),
      );
      await userDataRepo.saveProgress(testUid, p2);

      // Queue length must still be 1 (coalesced!)
      queue = await userDataRepo.getPendingQueueItems(testUid);
      expect(queue.length, 1);
      expect(queue.first.payloadJson.contains('0.85'), isTrue);

      local = await userDataRepo.getProgress(testUid, 'bura-a');
      expect(local!.scrollPercent, 0.85);
    });

    test('7. Monotonic completion guarantee: once completed locally or remotely, never reverts', () async {
      final pCompleted = UserProgress(
        storyId: 'abu-bakr',
        isStarted: true,
        isCompleted: true,
        scrollPercent: 1.0,
        completedAt: DateTime.utc(2026, 4, 1),
        updatedAt: DateTime.utc(2026, 4, 1),
      );
      await userDataRepo.saveProgress(testUid, pCompleted);

      // Attempt to save an incomplete progress record from stale remote sync
      final pStale = UserProgress(
        storyId: 'abu-bakr',
        isStarted: true,
        isCompleted: false,
        scrollPercent: 0.5,
        updatedAt: DateTime.utc(2026, 3, 20),
      );
      await userDataRepo.saveProgress(testUid, pStale, enqueue: false);

      final local = await userDataRepo.getProgress(testUid, 'abu-bakr');
      expect(local!.isCompleted, isTrue); // Monotonic invariant preserved
    });

    test('8. Bookmark in-flight mutation takes precedence over incoming remote state', () async {
      syncEngine.setActiveUser(testUid);

      // User bookmarks a story offline
      await userDataRepo.toggleBookmark(testUid, 'uthman-bin-affan');
      expect(
        await userDataRepo.isBookmarked(testUid, 'uthman-bin-affan'),
        isTrue,
      );

      // Remote sync arrives without this bookmark
      final remoteBookmarks = <UserBookmark>[];
      await userDataRepo.saveBookmarksFromRemote(testUid, remoteBookmarks);

      // Because local mutation is in-flight, it must NOT be erased by stale remote state
      expect(
        await userDataRepo.isBookmarked(testUid, 'uthman-bin-affan'),
        isTrue,
      );
    });

    test(
      '9. Queue draining successfully dispatches to Firestore and clears queue',
      () async {
        syncEngine.setActiveUser(testUid);

        // Create offline progress
        final p = UserProgress(
          storyId: 'khadijah',
          isStarted: true,
          isCompleted: true,
          scrollPercent: 1.0,
          completedAt: DateTime.utc(2026, 4, 2),
          updatedAt: DateTime.utc(2026, 4, 2),
        );
        await userDataRepo.saveProgress(testUid, p);

        // Create offline bookmark
        await userDataRepo.toggleBookmark(testUid, 'khadijah');

        expect((await userDataRepo.getPendingQueueItems(testUid)).length, 2);

        // Drain queue
        await syncEngine.drainMutationQueue(testUid);

        // Queue must be empty
        expect(
          (await userDataRepo.getPendingQueueItems(testUid)).isEmpty,
          isTrue,
        );

        // Firestore must reflect the committed state
        final firestoreProgSnap = await fakeFirestore
            .collection('users')
            .doc(testUid)
            .collection('progress')
            .doc('khadijah')
            .get();
        expect(firestoreProgSnap.exists, isTrue);
        expect(firestoreProgSnap.data()?['isCompleted'], isTrue);

        final firestoreBookmarkSnap = await fakeFirestore
            .collection('users')
            .doc(testUid)
            .collection('bookmarks')
            .doc('khadijah')
            .get();
        expect(firestoreBookmarkSnap.exists, isTrue);
      },
    );

    test('10. Strict UID isolation: never drain or overwrite mutations of another user', () async {
      const userA = 'user_A';
      const userB = 'user_B';

      // User A enqueues mutation
      syncEngine.setActiveUser(userA);
      await userDataRepo.saveProgress(
        userA,
        UserProgress(
          storyId: 'story_a',
          isStarted: true,
          isCompleted: true,
          scrollPercent: 1.0,
        ),
      );

      // Switch active user to User B
      syncEngine.setActiveUser(userB);

      // Drain queue for active user B
      await syncEngine.drainMutationQueue(userB);

      // User A's queue items must remain intact and NOT be drained under User B
      final pendingA = await userDataRepo.getPendingQueueItems(userA);
      expect(pendingA.length, 1);
      expect(pendingA.first.uid, userA);

      // Firestore for user B must have 0 documents in progress
      final userBProg = await fakeFirestore
          .collection('users')
          .doc(userB)
          .collection('progress')
          .get();
      expect(userBProg.docs.isEmpty, isTrue);
    });
  });
}
