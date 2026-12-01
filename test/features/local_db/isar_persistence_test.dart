import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

void main() {
  group('Isar Schema Mappers & Data Integrity', () {
    test('1. Story Domain ↔ Isar roundtrip preserves embedded sections and citations', () {
      final story = Story(
        id: 'bura-a',
        legacyId: "bura'a",
        name: 'البراء بن مالك',
        normalizedName: 'البراء بن مالك',
        searchKeywords: const ['البراء', 'مالك'],
        laqab: 'فارس اليمامة',
        medallion: 'ب',
        teaser: 'فارس الأنصار في معركة اليمامة.',
        categoryIds: const ['qadah', 'ansar'],
        summary: 'الموجز التاريخي...',
        sections: const [
          StorySection(title: 'البطولة', body: 'اقتحم الحديقة...'),
        ],
        citations: const [
          StoryCitation(
            rawText: '«الاستيعاب» لابن عبد البر.',
            workTitle: 'الاستيعاب',
            author: 'ابن عبد البر',
            refId: 'ref-03',
          ),
        ],
        sortOrder: 41,
        isPublished: true,
        version: 1,
        audioUrl: null,
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 2),
      );

      final isarModel = IsarStoryMapper.toIsar(story);
      expect(isarModel.canonicalId, 'bura-a');
      expect(isarModel.legacyId, "bura'a");
      expect(isarModel.sections.length, 1);
      expect(isarModel.sections[0].title, 'البطولة');
      expect(isarModel.citations.length, 1);
      expect(isarModel.citations[0].rawText, '«الاستيعاب» لابن عبد البر.');
      expect(isarModel.citations[0].refId, 'ref-03');

      final domainBack = IsarStoryMapper.toDomain(isarModel);
      expect(domainBack.id, story.id);
      expect(domainBack.legacyId, story.legacyId);
      expect(domainBack.name, story.name);
      expect(domainBack.sections.length, 1);
      expect(domainBack.sections.first.title, 'البطولة');
      expect(domainBack.citations.length, 1);
      expect(domainBack.citations.first.rawText, '«الاستيعاب» لابن عبد البر.');
      expect(domainBack.citations.first.refId, 'ref-03');
    });

    test('2. Category Domain ↔ Isar roundtrip', () {
      final category = Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'أئمة الهدى.',
        sortOrder: 1,
        storyCount: 4,
        isActive: true,
        updatedAt: DateTime.utc(2026, 1, 1),
      );

      final isarModel = IsarCategoryMapper.toIsar(category);
      expect(isarModel.categoryId, 'kholafa');
      expect(isarModel.storyCount, 4);

      final domainBack = IsarCategoryMapper.toDomain(isarModel);
      expect(domainBack, equals(category));
    });

    test('3. UserProgress Domain ↔ Isar roundtrip', () {
      final progress = UserProgress(
        storyId: 'bura-a',
        isStarted: true,
        isCompleted: true,
        scrollPercent: 0.95,
        lastReadAt: DateTime.utc(2026, 1, 1, 10, 0),
        completedAt: DateTime.utc(2026, 1, 1, 10, 30),
        updatedAt: DateTime.utc(2026, 1, 1, 10, 30),
      );

      final isarModel = IsarUserProgressMapper.toIsar('user_abc', progress);
      expect(isarModel.uid, 'user_abc');
      expect(isarModel.storyId, 'bura-a');
      expect(isarModel.isCompleted, isTrue);

      final domainBack = IsarUserProgressMapper.toDomain(isarModel);
      expect(domainBack.storyId, progress.storyId);
      expect(domainBack.isCompleted, isTrue);
      expect(domainBack.scrollPercent, 0.95);
    });

    test('4. UserBookmark Domain ↔ Isar roundtrip', () {
      final bookmark = UserBookmark(
        storyId: 'omar',
        createdAt: DateTime.utc(2026, 1, 1, 14, 0),
      );

      final isarModel = IsarUserBookmarkMapper.toIsar('user_abc', bookmark);
      expect(isarModel.uid, 'user_abc');
      expect(isarModel.storyId, 'omar');

      final domainBack = IsarUserBookmarkMapper.toDomain(isarModel);
      expect(domainBack.storyId, 'omar');
      expect(domainBack.createdAt, bookmark.createdAt);
    });
  });

  group('Isar Local Database Queries & Index Verification', () {
    late Directory tempDir;
    late Isar isar;
    late LocalStoryRepository storyRepo;
    late LocalCategoryRepository catRepo;
    late LocalUserDataRepository userDataRepo;

    setUpAll(() async {
      tempDir = Directory.systemTemp.createTempSync('isar_test_');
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
        name: 'test_db_${DateTime.now().microsecondsSinceEpoch}',
      );
      storyRepo = LocalStoryRepository(isar);
      catRepo = LocalCategoryRepository(isar);
      userDataRepo = LocalUserDataRepository(isar);
    });

    tearDownAll(() async {
      await isar.close(deleteFromDisk: true);
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('1. Stories: save, query by sortOrder, category filtering, and canonical/legacy lookup', () async {
      final story1 = Story(
        id: 'abu-bakr',
        legacyId: 'abu-bakr',
        name: 'أبو بكر الصديق',
        normalizedName: 'ابو بكر الصديق',
        searchKeywords: const ['ابو', 'بكر'],
        medallion: 'أ',
        teaser: 'خليفة رسول الله.',
        categoryIds: const ['kholafa', 'muhajir'],
        summary: 'الموجز...',
        sections: const [],
        citations: const [],
        sortOrder: 1,
        isPublished: true,
      );

      final story2 = Story(
        id: 'bura-a',
        legacyId: "bura'a", // Legacy slug
        name: 'البراء بن مالك',
        normalizedName: 'البراء بن مالك',
        searchKeywords: const ['البراء', 'مالك'],
        medallion: 'ب',
        teaser: 'فارس الأنصار.',
        categoryIds: const ['qadah', 'ansar'],
        summary: 'الموجز...',
        sections: const [],
        citations: const [],
        sortOrder: 41,
        isPublished: true,
      );

      await storyRepo.saveStories([story1, story2]);

      // All published stories ordered
      final all = await storyRepo.getPublishedStories();
      expect(all.length, 2);
      expect(all[0].id, 'abu-bakr');
      expect(all[1].id, 'bura-a');

      // Category filter
      final kholafaList = await storyRepo.getStoriesByCategory('kholafa');
      expect(kholafaList.length, 1);
      expect(kholafaList.first.id, 'abu-bakr');

      // Lookup by canonical ID
      final byCanonical = await storyRepo.getStoryById('bura-a');
      expect(byCanonical, isNotNull);
      expect(byCanonical!.name, 'البراء بن مالك');

      // Lookup by legacy alias ("bura'a")
      final byLegacy = await storyRepo.getStoryById("bura'a");
      expect(byLegacy, isNotNull);
      expect(byLegacy!.id, 'bura-a');
      expect(byLegacy.name, 'البراء بن مالك');
    });

    test('2. User Progress: (uid, storyId) unique lookup, all progress, completed progress, monotonic completion', () async {
      const uid1 = 'user_111';
      const uid2 = 'user_222';

      // User 1 reads story 1 (completed)
      await userDataRepo.saveProgress(
        uid1,
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: true,
          scrollPercent: 1.0,
          completedAt: DateTime.now(),
        ),
      );

      // User 1 reads story 2 (in progress)
      await userDataRepo.saveProgress(
        uid1,
        UserProgress(
          storyId: 'bura-a',
          isStarted: true,
          isCompleted: false,
          scrollPercent: 0.5,
        ),
      );

      // User 2 reads story 1 (in progress)
      await userDataRepo.saveProgress(
        uid2,
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: false,
          scrollPercent: 0.2,
        ),
      );

      // (uid, storyId) unique lookup
      final p1 = await userDataRepo.getProgress(uid1, 'abu-bakr');
      expect(p1, isNotNull);
      expect(p1!.isCompleted, isTrue);

      final p2 = await userDataRepo.getProgress(uid2, 'abu-bakr');
      expect(p2, isNotNull);
      expect(p2!.isCompleted, isFalse);

      // All progress for user 1
      final allUser1 = await userDataRepo.getAllProgress(uid1);
      expect(allUser1.length, 2);

      // Completed progress for user 1
      final completedUser1 = await userDataRepo.getCompletedProgress(uid1);
      expect(completedUser1.length, 1);
      expect(completedUser1.first.storyId, 'abu-bakr');

      // Monotonic guarantee: writing a partial read to an already completed story keeps isCompleted=true
      await userDataRepo.saveProgress(
        uid1,
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: false, // Attempt to downgrade
          scrollPercent: 0.3,
        ),
      );
      final checkMonotonic = await userDataRepo.getProgress(uid1, 'abu-bakr');
      expect(checkMonotonic!.isCompleted, isTrue);
    });

    test(
      '3. Bookmarks: (uid, storyId) lookup, toggle, remove, all bookmarks',
      () async {
        const uid = 'user_111';

        expect(await userDataRepo.isBookmarked(uid, 'abu-bakr'), isFalse);

        // Toggle ON
        final added = await userDataRepo.toggleBookmark(uid, 'abu-bakr');
        expect(added, isTrue);
        expect(await userDataRepo.isBookmarked(uid, 'abu-bakr'), isTrue);

        // Add another bookmark
        await userDataRepo.toggleBookmark(uid, 'bura-a');
        final bookmarks = await userDataRepo.getAllBookmarks(uid);
        expect(bookmarks.length, 2);

        // Toggle OFF
        final removed = await userDataRepo.toggleBookmark(uid, 'abu-bakr');
        expect(removed, isFalse);
        expect(await userDataRepo.isBookmarked(uid, 'abu-bakr'), isFalse);
        expect((await userDataRepo.getAllBookmarks(uid)).length, 1);
      },
    );

    test('4. Categories: save, query active ordered, lookup by ID', () async {
      final cat1 = Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'أئمة الهدى.',
        sortOrder: 1,
        storyCount: 4,
        isActive: true,
      );
      final cat2 = Category(
        id: 'ulama',
        nameAr: 'العلماء والحفاظ',
        descriptionAr: 'فقهاء الصحابة.',
        sortOrder: 2,
        storyCount: 40,
        isActive: true,
      );

      await catRepo.saveCategories([cat1, cat2]);

      final active = await catRepo.getActiveCategories();
      expect(active.length, 2);
      expect(active[0].id, 'kholafa');
      expect(active[1].id, 'ulama');

      final single = await catRepo.getCategoryById('kholafa');
      expect(single, isNotNull);
      expect(single!.nameAr, 'الخلفاء الراشدون');
    });
  });
}
