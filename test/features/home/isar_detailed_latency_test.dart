import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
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
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Load authentic datasets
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

  group('Phase 08 Rigorous Latency Breakdown & Environment Analysis', () {
    // -------------------------------------------------------------------------
    // 1. Cold and Warm Local-Cache Reads (De-conflated)
    // -------------------------------------------------------------------------
    test('1. De-conflated Cold & Warm Isar Local-Cache Reads', () async {
      await Isar.initializeIsarCore(download: true);

      // Pre-populate a persistent store to represent an existing hydrated database on disk
      final dbDir = Directory.systemTemp.createTempSync('isar_steady_state_');
      final initIsar = await Isar.open(
        schemas,
        directory: dbDir.path,
        name: 'persisted_store',
      );
      final initStoryRepo = LocalStoryRepository(initIsar);
      final initCatRepo = LocalCategoryRepository(initIsar);
      await initStoryRepo.saveStories(allStories);
      await initCatRepo.saveCategories(allCategories);
      await initIsar.close();

      // Cold starts: Opening existing on-disk database files and executing first query
      final openDurations = <double>[];
      final firstQueryDurations = <double>[];
      final totalColdDurations = <double>[];

      for (int i = 0; i < 20; i++) {
        // Measure database open cost
        final swOpen = Stopwatch()..start();
        final isar = await Isar.open(
          schemas,
          directory: dbDir.path,
          name: 'persisted_store',
        );
        swOpen.stop();
        final openMs = swOpen.elapsedMicroseconds / 1000.0;
        openDurations.add(openMs);

        final storyRepo = LocalStoryRepository(isar);

        // Measure first un-cached query
        final swQuery = Stopwatch()..start();
        final stories = await storyRepo.getPublishedStorySummaries();
        swQuery.stop();
        final queryMs = swQuery.elapsedMicroseconds / 1000.0;
        firstQueryDurations.add(queryMs);

        expect(stories.length, 127);
        totalColdDurations.add(openMs + queryMs);

        await isar.close();
      }

      openDurations.sort();
      firstQueryDurations.sort();
      totalColdDurations.sort();

      final openP50 = openDurations[(openDurations.length * 0.50).floor()];
      final openP95 = openDurations[(openDurations.length * 0.95).floor()];

      final firstQP50 =
          firstQueryDurations[(firstQueryDurations.length * 0.50).floor()];
      final firstQP95 =
          firstQueryDurations[(firstQueryDurations.length * 0.95).floor()];

      final coldP50 =
          totalColdDurations[(totalColdDurations.length * 0.50).floor()];
      final coldP95 =
          totalColdDurations[(totalColdDurations.length * 0.95).floor()];

      // Steady-state Warm queries on open database (100 runs)
      final warmIsar = await Isar.open(
        schemas,
        directory: dbDir.path,
        name: 'persisted_store',
      );
      final warmStoryRepo = LocalStoryRepository(warmIsar);
      final warmCatRepo = LocalCategoryRepository(warmIsar);

      // Warmup 5 runs
      for (int i = 0; i < 5; i++) {
        await warmStoryRepo.getPublishedStorySummaries();
        await warmCatRepo.getCategoryById('kholafa');
      }

      final warmStoriesOnly = <double>[];
      final warmTotal = <double>[];

      for (int i = 0; i < 100; i++) {
        final swS = Stopwatch()..start();
        final stories = await warmStoryRepo.getPublishedStorySummaries();
        swS.stop();
        final sMs = swS.elapsedMicroseconds / 1000.0;
        warmStoriesOnly.add(sMs);

        final swC = Stopwatch()..start();
        final cat = await warmCatRepo.getCategoryById('kholafa');
        swC.stop();
        final cMs = swC.elapsedMicroseconds / 1000.0;
        warmTotal.add(sMs + cMs);

        expect(stories.length, 127);
        expect(cat, isNotNull);
      }

      warmStoriesOnly.sort();
      warmTotal.sort();

      final warmSP50 = warmStoriesOnly[(warmStoriesOnly.length * 0.50).floor()];
      final warmSP95 = warmStoriesOnly[(warmStoriesOnly.length * 0.95).floor()];

      final warmTP50 = warmTotal[(warmTotal.length * 0.50).floor()];
      final warmTP95 = warmTotal[(warmTotal.length * 0.95).floor()];

      await warmIsar.close(deleteFromDisk: true);
      if (dbDir.existsSync()) {
        dbDir.deleteSync(recursive: true);
      }

      // Print comprehensive breakdown
      // ignore: avoid_print
      print('''
================================================================================
ISAR LOCAL-CACHE DE-CONFLATED LATENCY REPORT (20 Cold Runs, 100 Warm Runs)
--------------------------------------------------------------------------------
1. Database Open Cost (Existing On-Disk Store):
   - p50: ${openP50.toStringAsFixed(3)} ms
   - p95: ${openP95.toStringAsFixed(3)} ms
2. First Un-cached Query Cost (All 127 Stories):
   - p50: ${firstQP50.toStringAsFixed(3)} ms
   - p95: ${firstQP95.toStringAsFixed(3)} ms
3. Total Cold Read (DB Open + First Query):
   - p50: ${coldP50.toStringAsFixed(3)} ms
   - p95: ${coldP95.toStringAsFixed(3)} ms
4. Steady-State Warm Query (All 127 Stories):
   - p50: ${warmSP50.toStringAsFixed(3)} ms
   - p95: ${warmSP95.toStringAsFixed(3)} ms
5. Steady-State Warm Total (Stories + Category Query):
   - p50: ${warmTP50.toStringAsFixed(3)} ms
   - p95: ${warmTP95.toStringAsFixed(3)} ms
================================================================================
''');
    }, timeout: const Timeout(Duration(minutes: 3)));

    // -------------------------------------------------------------------------
    // 2. Initial UI Build Latency Breakdown (Startup vs 1st Frame vs Steady State)
    // -------------------------------------------------------------------------
    testWidgets(
      '2. HomeScreen Initial UI Build Latency Breakdown (Cold JIT vs Steady State)',
      (tester) async {
        double? coldJitFirstBuildMs;
        final steadyStateBuildMs = <double>[];
        final frameDurations = <double>[];

        for (int i = 0; i < 20; i++) {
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
                  const AppUser(uid: 'ui_bench_user', isAnonymous: true),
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
          final buildMs = sw.elapsedMicroseconds / 1000.0;

          // First meaningful frame
          final swFrame = Stopwatch()..start();
          await tester.pump();
          swFrame.stop();
          final frameMs = swFrame.elapsedMicroseconds / 1000.0;

          if (i == 0) {
            coldJitFirstBuildMs = buildMs;
          } else {
            steadyStateBuildMs.add(buildMs);
          }
          frameDurations.add(frameMs);

          await tester.pumpAndSettle();
          container.dispose();
        }

        steadyStateBuildMs.sort();
        frameDurations.sort();

        final steadyP50 =
            steadyStateBuildMs[(steadyStateBuildMs.length * 0.50).floor()];
        final steadyP95 =
            steadyStateBuildMs[(steadyStateBuildMs.length * 0.95).floor()];

        final frameP50 = frameDurations[(frameDurations.length * 0.50).floor()];
        final frameP95 = frameDurations[(frameDurations.length * 0.95).floor()];

        // ignore: avoid_print
        print('''
================================================================================
INITIAL UI / WIDGET BUILD BREAKDOWN (20 Iterations in WidgetTester)
--------------------------------------------------------------------------------
1. One-time Cold JIT / Compiler Startup Build:
   - Cold First Build: ${coldJitFirstBuildMs?.toStringAsFixed(3)} ms
2. Steady-State HomeScreen Widget Build Cost (Subsequent 19 builds):
   - p50: ${steadyP50.toStringAsFixed(3)} ms
   - p95: ${steadyP95.toStringAsFixed(3)} ms
3. First Meaningful Frame Pump Duration (post-build render frame):
   - p50: ${frameP50.toStringAsFixed(3)} ms
   - p95: ${frameP95.toStringAsFixed(3)} ms
================================================================================
''');
      },
    );
  });
}
