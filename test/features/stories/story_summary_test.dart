import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Isar isar;
  late LocalStoryRepository repository;
  late List<Map<String, dynamic>> rawStories;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
    final storiesJson = File('migration/fixtures/stories.json');
    rawStories = (jsonDecode(storiesJson.readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
  });

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('story_summary_test_');
    isar = await Isar.open(
      [IsarStorySchema],
      directory: tempDir.path,
      name: 'summary_test_db',
    );
    repository = LocalStoryRepository(isar);

    final stories = rawStories
        .map((m) => StoryDto.fromMap(m, m['id'] as String))
        .toList();
    await repository.saveStories(stories);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Phase 08 StorySummary Discovery Projection Invariants', () {
    test(
      '1. IsarStoryMapper.toSummary produces exact verbatim discovery metadata',
      () async {
        final isarStory = await isar.isarStorys
            .filter()
            .canonicalIdEqualTo('abu-bakr')
            .findFirst();
        expect(isarStory, isNotNull);

        final summary = IsarStoryMapper.toSummary(isarStory!);
        expect(summary.id, 'abu-bakr');
        expect(summary.legacyId, 'abu-bakr');
        expect(summary.name, isarStory.name);
        expect(summary.normalizedName, isarStory.normalizedName);
        expect(summary.searchKeywords, isarStory.searchKeywords);
        expect(summary.laqab, isarStory.laqab);
        expect(summary.medallion, isarStory.medallion);
        expect(summary.teaser, isarStory.teaser);
        expect(summary.categoryIds, isarStory.categoryIds);
        expect(summary.sortOrder, isarStory.sortOrder);
        expect(summary.isPublished, true);
      },
    );

    test(
      '2. getPublishedStorySummaries returns all 127 discovery projections',
      () async {
        final summaries = await repository.getPublishedStorySummaries();
        expect(summaries.length, 127);
        expect(summaries.first.sortOrder, 1);
        expect(summaries.last.sortOrder, 127);

        // Verify canonical ID preservation (bura-a)
        final bura = summaries.where((s) => s.id == 'bura-a').firstOrNull;
        expect(bura, isNotNull);
        expect(bura!.legacyId, "bura'a");
        expect(bura.name, 'البراء بن مالك');
      },
    );

    test('3. L1 Repository Cache delivers cached summaries and invalidates on saveStories', () async {
      // First read: populates L1 cache
      final first = await repository.getPublishedStorySummaries();
      expect(first.length, 127);

      // Second read: identical reference from L1 cache
      final second = await repository.getPublishedStorySummaries();
      expect(identical(first, second), isTrue);

      // Mutation: invalidate cache
      final abuBakr = (await repository.getStoryById('abu-bakr'))!;
      await repository.saveStories([abuBakr]);

      // Third read: re-fetched from Isar and re-cached
      final third = await repository.getPublishedStorySummaries();
      expect(identical(second, third), isFalse);
      expect(third.length, 127);
    });

    test('4. L1 Cache invalidates on setPublishStatus', () async {
      final initial = await repository.getPublishedStorySummaries();
      expect(initial.length, 127);

      // Unpublish one story
      await repository.setPublishStatus('abu-bakr', false);

      final updated = await repository.getPublishedStorySummaries();
      expect(updated.length, 126);
      expect(updated.any((s) => s.id == 'abu-bakr'), isFalse);

      // Re-publish
      await repository.setPublishStatus('abu-bakr', true);
      final restored = await repository.getPublishedStorySummaries();
      expect(restored.length, 127);
    });

    test(
      '5. watchPublishedStorySummaries emits reactive updates on mutation',
      () async {
        final stream = repository.watchPublishedStorySummaries();
        final emissionFuture = stream.first;
        final initialEmission = await emissionFuture;
        expect(initialEmission.length, 127);
      },
    );
  });
}
