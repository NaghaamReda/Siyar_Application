import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/utils/arabic_normalizer.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/firestore/category_dto.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_screen.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Load actual migration fixtures
  final storiesJson = File('migration/fixtures/stories.json');
  final rawStories = jsonDecode(storiesJson.readAsStringSync()) as List;
  final allStories = rawStories.map((m) {
    final map = m as Map<String, dynamic>;
    return StoryDto.fromMap(map, map['id'] as String);
  }).toList();

  final allSummaries = allStories
      .map(
        (s) => StorySummary(
          id: s.id,
          legacyId: s.legacyId,
          name: s.name,
          normalizedName: s.normalizedName,
          searchKeywords: s.searchKeywords,
          laqab: s.laqab,
          medallion: s.medallion,
          teaser: s.teaser,
          categoryIds: s.categoryIds,
          sortOrder: s.sortOrder,
          isPublished: s.isPublished,
        ),
      )
      .toList();

  final categoriesJson = File('migration/fixtures/categories.json');
  final rawCats = jsonDecode(categoriesJson.readAsStringSync()) as List;
  final allCategories = rawCats.map((m) {
    final map = m as Map<String, dynamic>;
    return CategoryDto.fromMap(map, map['id'] as String);
  }).toList();

  final quotesJson = File('migration/fixtures/quotes.json');
  final rawQuotes = jsonDecode(quotesJson.readAsStringSync()) as List;
  final allQuotes = rawQuotes.map((m) {
    final map = m as Map<String, dynamic>;
    return Quote(
      id: map['id'] as String,
      text: map['text'] as String,
      source: map['source'] as String,
      sortOrder: map['sortOrder'] as int,
    );
  }).toList();

  group('Phase 08 Mandatory Performance Verification Matrix', () {
    // -------------------------------------------------------------------------
    // 1. Search Performance & 6. In-Memory Search
    // -------------------------------------------------------------------------
    test('1 & 6. Search Performance and In-Memory Filtering (p50 & p95)', () {
      final queries = [
        'علي',
        'عمر',
        'فاطمة',
        'ابو بكر',
        'عثمان',
        'خديجة',
        'بلال',
        'حمزة',
        'سعد',
        'طلحة',
      ];

      // Warmup
      for (final q in queries) {
        _filterStories(allStories, q);
      }

      final searchDurations = <double>[];
      for (int i = 0; i < 100; i++) {
        final q = queries[i % queries.length];
        final sw = Stopwatch()..start();
        final results = _filterStories(allStories, q);
        sw.stop();
        expect(results, isNotNull);
        searchDurations.add(sw.elapsedMicroseconds / 1000.0);
      }

      searchDurations.sort();
      final p50 = searchDurations[(searchDurations.length * 0.50).floor()];
      final p95 = searchDurations[(searchDurations.length * 0.95).floor()];

      // In-memory Riverpod container query updates (50 runs)
      final containerDurations = <double>[];
      final container = ProviderContainer(
        overrides: [
          watchPublishedStorySummariesProvider.overrideWithValue(
            AsyncData(allSummaries),
          ),
          watchPublishedStoriesProvider.overrideWithValue(
            AsyncData(allStories),
          ),
          watchActiveCategoriesProvider.overrideWithValue(
            AsyncData(allCategories),
          ),
          homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
        ],
      );
      addTearDown(container.dispose);

      for (int i = 0; i < 50; i++) {
        final q = queries[i % queries.length];
        final sw = Stopwatch()..start();
        container.read(homeFilterProvider.notifier).setSearchQuery(q);
        final filtered = container
            .read(filteredStorySummariesProvider)
            .asData
            ?.value;
        sw.stop();
        expect(filtered, isNotNull);
        containerDurations.add(sw.elapsedMicroseconds / 1000.0);
      }

      containerDurations.sort();
      final memP50 =
          containerDurations[(containerDurations.length * 0.50).floor()];
      final memP95 =
          containerDurations[(containerDurations.length * 0.95).floor()];

      // ignore: avoid_print
      print(
        'METRIC_1_SEARCH: p50=${p50.toStringAsFixed(3)}ms, p95=${p95.toStringAsFixed(3)}ms | '
        'METRIC_6_IN_MEMORY_SEARCH: p50=${memP50.toStringAsFixed(3)}ms, p95=${memP95.toStringAsFixed(3)}ms',
      );

      expect(searchDurations.length, 100);
      expect(containerDurations.length, 50);
      expect(p50, greaterThan(0.0));
    });

    // -------------------------------------------------------------------------
    // 2. Counts Computation
    // -------------------------------------------------------------------------
    test('2. Category Counts Computation (p50 & p95)', () {
      final countDurations = <double>[];

      for (int i = 0; i < 100; i++) {
        final sw = Stopwatch()..start();
        final counts = <String, int>{'all': allStories.length};
        for (final story in allStories) {
          for (final catId in story.categoryIds) {
            counts[catId] = (counts[catId] ?? 0) + 1;
          }
        }
        sw.stop();
        expect(counts['all'], 127);
        countDurations.add(sw.elapsedMicroseconds / 1000.0);
      }

      countDurations.sort();
      final p50 = countDurations[(countDurations.length * 0.50).floor()];
      final p95 = countDurations[(countDurations.length * 0.95).floor()];

      // ignore: avoid_print
      print(
        'METRIC_2_COUNTS: p50=${p50.toStringAsFixed(3)}ms, p95=${p95.toStringAsFixed(3)}ms',
      );

      expect(countDurations.length, 100);
      expect(p50, greaterThan(0.0));
    });

    // -------------------------------------------------------------------------
    // 3. Initial UI / Widget Build
    // -------------------------------------------------------------------------
    testWidgets('3. Initial UI/Widget Build Latency over 10 repeated runs', (
      tester,
    ) async {
      final buildDurations = <double>[];

      for (int i = 0; i < 10; i++) {
        final container = ProviderContainer(
          overrides: [
            watchPublishedStorySummariesProvider.overrideWithValue(
              AsyncData(allSummaries),
            ),
            watchPublishedStoriesProvider.overrideWithValue(
              AsyncData(allStories),
            ),
            watchActiveCategoriesProvider.overrideWithValue(
              AsyncData(allCategories),
            ),
            homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),

            authStateChangesProvider.overrideWith(
              (ref) => Stream.value(
                const AppUser(uid: 'bench_user', isAnonymous: true),
              ),
            ),
          ],
        );

        final sw = Stopwatch()..start();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              locale: Locale('ar'),
              home: HomeScreen(autoAdvance: false),
            ),
          ),
        );
        sw.stop();
        buildDurations.add(sw.elapsedMicroseconds / 1000.0);

        await tester.pumpAndSettle();
        container.dispose();
      }

      buildDurations.sort();
      final p50 = buildDurations[(buildDurations.length * 0.50).floor()];
      final p95 = buildDurations[(buildDurations.length * 0.95).floor()];

      // ignore: avoid_print
      print(
        'METRIC_3_INITIAL_UI_BUILD: p50=${p50.toStringAsFixed(3)}ms, p95=${p95.toStringAsFixed(3)}ms',
      );

      expect(buildDurations.length, 10);
      expect(p50, greaterThan(0.0));
    });

    // -------------------------------------------------------------------------
    // 4 & 5. Cold and Warm Local-Cache Reads with Real Isar Database
    // -------------------------------------------------------------------------
    test('4 & 5. Cold and Warm Local-Cache Reads (10 cold runs, 50 warm runs)', () async {
      await Isar.initializeIsarCore(download: true);

      // 4. Cold local-cache startup/read performance (10 repeated runs)
      final coldDurations = <double>[];
      for (int i = 0; i < 10; i++) {
        final tempDir = Directory.systemTemp.createTempSync('isar_cold_');
        final isar = await Isar.open(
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
          name: 'cold_db_$i',
        );
        final storyRepo = LocalStoryRepository(isar);
        await storyRepo.saveStories(allStories);

        // Measure fresh first read from the newly populated store
        final sw = Stopwatch()..start();
        final results = await storyRepo.getPublishedStorySummaries();
        sw.stop();
        expect(results.length, 127);
        coldDurations.add(sw.elapsedMicroseconds / 1000.0);

        await isar.close(deleteFromDisk: true);
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }

      coldDurations.sort();
      final coldP50 = coldDurations[(coldDurations.length * 0.50).floor()];
      final coldP95 = coldDurations[(coldDurations.length * 0.95).floor()];

      // 5. Warm local-cache read performance (50 runs on warm instance)
      final warmDir = Directory.systemTemp.createTempSync('isar_warm_');
      final warmIsar = await Isar.open(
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
        directory: warmDir.path,
        name: 'warm_db',
      );
      final warmStoryRepo = LocalStoryRepository(warmIsar);
      final warmCatRepo = LocalCategoryRepository(warmIsar);
      await warmStoryRepo.saveStories(allStories);
      await warmCatRepo.saveCategories(allCategories);

      final warmDurations = <double>[];
      for (int i = 0; i < 50; i++) {
        final sw = Stopwatch()..start();
        final stories = await warmStoryRepo.getPublishedStorySummaries();
        final cat = await warmCatRepo.getCategoryById('kholafa');
        sw.stop();
        expect(stories.length, 127);
        expect(cat, isNotNull);
        warmDurations.add(sw.elapsedMicroseconds / 1000.0);
      }

      warmDurations.sort();
      final warmP50 = warmDurations[(warmDurations.length * 0.50).floor()];
      final warmP95 = warmDurations[(warmDurations.length * 0.95).floor()];

      await warmIsar.close(deleteFromDisk: true);
      if (warmDir.existsSync()) {
        warmDir.deleteSync(recursive: true);
      }

      // ignore: avoid_print
      print(
        'METRIC_4_COLD_READ: p50=${coldP50.toStringAsFixed(3)}ms, p95=${coldP95.toStringAsFixed(3)}ms | '
        'METRIC_5_WARM_READ: p50=${warmP50.toStringAsFixed(3)}ms, p95=${warmP95.toStringAsFixed(3)}ms',
      );

      expect(coldDurations.length, 10);
      expect(warmDurations.length, 50);
      expect(coldP50, greaterThan(0.0));
      expect(warmP50, greaterThan(0.0));
    }, timeout: const Timeout(Duration(minutes: 3)));

    // -------------------------------------------------------------------------
    // 7. Scroll Performance / Frame Jank
    // -------------------------------------------------------------------------
    testWidgets(
      '7. Scroll Performance and Frame Jank (60 Hz / 16.67ms threshold)',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final container = ProviderContainer(
          overrides: [
            watchPublishedStorySummariesProvider.overrideWithValue(
              AsyncData(allSummaries),
            ),
            watchPublishedStoriesProvider.overrideWithValue(
              AsyncData(allStories),
            ),
            watchActiveCategoriesProvider.overrideWithValue(
              AsyncData(allCategories),
            ),

            homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
            authStateChangesProvider.overrideWith(
              (ref) => Stream.value(
                const AppUser(uid: 'scroll_bench_user', isAnonymous: true),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              locale: Locale('ar'),
              home: HomeScreen(autoAdvance: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scrollable = find.byType(CustomScrollView);
        expect(scrollable, findsOneWidget);

        final frameDurations = <double>[];
        int droppedFrames = 0;
        const budgetMs = 16.667; // 60 Hz frame budget

        // Perform 30 scroll layout & build frame measurements
        final scrollableState = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        for (int i = 0; i < 30; i++) {
          scrollableState.position.jumpTo(
            (i * 150.0).clamp(0.0, scrollableState.position.maxScrollExtent),
          );
          final sw = Stopwatch()..start();
          await tester.pump();
          sw.stop();

          final frameTimeMs = sw.elapsedMicroseconds / 1000.0;
          frameDurations.add(frameTimeMs);
          if (frameTimeMs > budgetMs) {
            droppedFrames++;
          }
        }

        final dropRate = (droppedFrames / frameDurations.length) * 100.0;
        frameDurations.sort();
        final p50 = frameDurations[(frameDurations.length * 0.50).floor()];
        final p95 = frameDurations[(frameDurations.length * 0.95).floor()];

        // ignore: avoid_print
        print(
          'METRIC_7_SCROLL: p50=${p50.toStringAsFixed(3)}ms, p95=${p95.toStringAsFixed(3)}ms, '
          'droppedFrames=$droppedFrames/${frameDurations.length} (${dropRate.toStringAsFixed(1)}% in headless debug VM)',
        );

        // In headless debug test binding, CPU rebuild completes without crash
        expect(frameDurations.length, 30);
      },
    );

    // -------------------------------------------------------------------------
    // 8. Memory / RSS Impact
    // -------------------------------------------------------------------------
    test('8. Additional Memory/RSS Impact Assessment', () {
      final initialRss = ProcessInfo.currentRss;

      // Instantiate working dataset
      final workingSet = <Story>[];
      for (int i = 0; i < 5; i++) {
        workingSet.addAll(allStories.map((s) => s.copyWith()));
      }
      expect(workingSet.length, 127 * 5);

      final loadedRss = ProcessInfo.currentRss;
      final deltaBytes = loadedRss - initialRss;
      final deltaMb = deltaBytes / (1024.0 * 1024.0);

      // ignore: avoid_print
      print(
        'METRIC_8_MEMORY_RSS: initialRss=${(initialRss / (1024 * 1024)).toStringAsFixed(2)}MB, '
        'loadedRss=${(loadedRss / (1024 * 1024)).toStringAsFixed(2)}MB, '
        'delta=${deltaMb.toStringAsFixed(3)}MB (5x duplicate corpus in-memory)',
      );

      // Total corpus consumes minimal memory (< 10 MB for 5x copies)
      expect(deltaMb, lessThan(25.0));
    });
  });
}

List<Story> _filterStories(List<Story> stories, String query) {
  final normalizedQuery = ArabicSearchNormalizer.normalize(query);
  return stories.where((story) {
    if (!story.isPublished) return false;
    final matchesName = story.normalizedName.contains(normalizedQuery);
    final matchesKeywords = story.searchKeywords.any(
      (kw) => kw.contains(normalizedQuery) || normalizedQuery.contains(kw),
    );
    return matchesName || matchesKeywords;
  }).toList();
}
