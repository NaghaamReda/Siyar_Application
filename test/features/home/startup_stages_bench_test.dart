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

  final all12Schemas = [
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

  group('Granular 9-Stage Startup Path & Schema Architecture Investigation', () {
    test('Stages 1-7: Bootstrap, Isar.open, First Read, Providers & Schema Counts', () async {
      // 1. App Bootstrap
      final swBootstrap = Stopwatch()..start();
      WidgetsFlutterBinding.ensureInitialized();
      swBootstrap.stop();
      final bootstrapMs = swBootstrap.elapsedMicroseconds / 1000.0;

      // 2. Isar FFI Core check
      final swIsarInit = Stopwatch()..start();
      swIsarInit.stop();
      final isarInitMs = swIsarInit.elapsedMicroseconds / 1000.0;

      // Setup disk store
      final tempDir = Directory.systemTemp.createTempSync(
        'startup_investigation_',
      );
      final dbDir = Directory('${tempDir.path}/isar_db');
      dbDir.createSync(recursive: true);

      final seedIsar = await Isar.open(
        all12Schemas,
        directory: dbDir.path,
        name: 'investigation_store',
        inspector: false,
      );
      await seedIsar.writeTxn(() async {
        await seedIsar.isarStorys.putAll(
          allStories.map(IsarStoryMapper.toIsar).toList(),
        );
        await seedIsar.isarCategorys.putAll(
          allCategories.map(IsarCategoryMapper.toIsar).toList(),
        );
      });
      await seedIsar.close();

      // 3 & 4. Isar.open() on disk store (LMDB environment + 12 schemas)
      final swOpen = Stopwatch()..start();
      final isar = await Isar.open(
        all12Schemas,
        directory: dbDir.path,
        name: 'investigation_store',
        inspector: false,
      );
      swOpen.stop();
      final openMs = swOpen.elapsedMicroseconds / 1000.0;

      // 5. Repository init & First un-cached read
      final swRepoInit = Stopwatch()..start();
      final storyRepo = LocalStoryRepository(isar);
      swRepoInit.stop();
      final repoInitMs = swRepoInit.elapsedMicroseconds / 1000.0;

      final swFirstRead = Stopwatch()..start();
      final summaries = await storyRepo.getPublishedStorySummaries();
      swFirstRead.stop();
      final firstReadMs = swFirstRead.elapsedMicroseconds / 1000.0;

      // 6 & 7. Provider container init & Derived providers
      final swProviderInit = Stopwatch()..start();
      final container = ProviderContainer(
        overrides: [
          watchPublishedStorySummariesProvider.overrideWithValue(
            AsyncData(summaries),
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
              const AppUser(
                uid: 'startup_investigation_user',
                isAnonymous: true,
              ),
            ),
          ),
        ],
      );
      container.read(filteredStorySummariesProvider);
      container.read(categoryStoryCountsProvider);
      container.read(categoryNameMapProvider);
      swProviderInit.stop();
      final providerInitMs = swProviderInit.elapsedMicroseconds / 1000.0;

      await isar.close(deleteFromDisk: true);
      tempDir.deleteSync(recursive: true);
      container.dispose();

      // -----------------------------------------------------------------------
      // Schema Count Scalability Test (1 vs 2 vs 6 vs 12 schemas)
      // -----------------------------------------------------------------------
      final schemaDir1 = Directory.systemTemp.createTempSync('schema_1_');
      final sw1 = Stopwatch()..start();
      final isar1 = await Isar.open(
        [IsarStorySchema],
        directory: schemaDir1.path,
        inspector: false,
      );
      sw1.stop();
      final open1Ms = sw1.elapsedMicroseconds / 1000.0;
      await isar1.close(deleteFromDisk: true);
      schemaDir1.deleteSync(recursive: true);

      final schemaDir2 = Directory.systemTemp.createTempSync('schema_2_');
      final sw2 = Stopwatch()..start();
      final isar2 = await Isar.open(
        [IsarStorySchema, IsarCategorySchema],
        directory: schemaDir2.path,
        inspector: false,
      );
      sw2.stop();
      final open2Ms = sw2.elapsedMicroseconds / 1000.0;
      await isar2.close(deleteFromDisk: true);
      schemaDir2.deleteSync(recursive: true);

      final schemaDir6 = Directory.systemTemp.createTempSync('schema_6_');
      final sw6 = Stopwatch()..start();
      final isar6 = await Isar.open(
        [
          IsarStorySchema,
          IsarCategorySchema,
          IsarQuoteSchema,
          IsarUserBookmarkSchema,
          IsarUserProgressSchema,
          IsarSyncMetadataSchema,
        ],
        directory: schemaDir6.path,
        inspector: false,
      );
      sw6.stop();
      final open6Ms = sw6.elapsedMicroseconds / 1000.0;
      await isar6.close(deleteFromDisk: true);
      schemaDir6.deleteSync(recursive: true);

      final schemaDir12 = Directory.systemTemp.createTempSync('schema_12_');
      final sw12 = Stopwatch()..start();
      final isar12 = await Isar.open(
        all12Schemas,
        directory: schemaDir12.path,
        inspector: false,
      );
      sw12.stop();
      final open12Ms = sw12.elapsedMicroseconds / 1000.0;
      await isar12.close(deleteFromDisk: true);
      schemaDir12.deleteSync(recursive: true);

      // ignore: avoid_print
      print('''
================================================================================
STAGES 1-7: DATA & PROVIDER PIPELINE BREAKDOWN
--------------------------------------------------------------------------------
Stage 1: App Bootstrap (WidgetsBinding ensureInitialized): ${bootstrapMs.toStringAsFixed(3)} ms
Stage 2: Isar Core / FFI Init:                             ${isarInitMs.toStringAsFixed(3)} ms
Stage 3 & 4: Isar.open() (12 Schemas on NTFS disk):        ${openMs.toStringAsFixed(3)} ms
Stage 5: Repository Init (LocalStoryRepository):           ${repoInitMs.toStringAsFixed(3)} ms
Stage 6: First Discovery Read (Un-cached summaries query): ${firstReadMs.toStringAsFixed(3)} ms
Stage 7: Provider Container & Derived Providers:           ${providerInitMs.toStringAsFixed(3)} ms
Subtotal Data & Providers Pipeline:                        ${(bootstrapMs + isarInitMs + openMs + repoInitMs + firstReadMs + providerInitMs).toStringAsFixed(3)} ms
================================================================================

================================================================================
SCHEMA COUNT IMPACT ON ISAR.OPEN() LATENCY
--------------------------------------------------------------------------------
1 Schema  (IsarStory only):                               ${open1Ms.toStringAsFixed(3)} ms
2 Schemas (Story + Category):                              ${open2Ms.toStringAsFixed(3)} ms
6 Schemas (HomeScreen subset):                             ${open6Ms.toStringAsFixed(3)} ms
12 Schemas (Full Application Suite):                       ${open12Ms.toStringAsFixed(3)} ms
================================================================================
''');
    });

    testWidgets(
      'Stages 8 & 9: HomeScreen Construction and First Meaningful Frame',
      (tester) async {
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
                const AppUser(uid: 'ui_user', isAnonymous: true),
              ),
            ),
          ],
        );

        // Stage 8: HomeScreen Widget Construction
        final swConstruct = Stopwatch()..start();
        const homeWidget = HomeScreen(autoAdvance: false);
        swConstruct.stop();
        final constructMs = swConstruct.elapsedMicroseconds / 1000.0;

        // Stage 9: First Frame (pumpWidget + pump)
        final swFirstFrame = Stopwatch()..start();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(locale: Locale('ar'), home: homeWidget),
          ),
        );
        await tester.pump();
        swFirstFrame.stop();
        final firstFrameMs = swFirstFrame.elapsedMicroseconds / 1000.0;

        container.dispose();

        // ignore: avoid_print
        print('''
================================================================================
STAGES 8 & 9: WIDGET CONSTRUCTION & FIRST FRAME
--------------------------------------------------------------------------------
Stage 8: HomeScreen Widget Construction:                   ${constructMs.toStringAsFixed(3)} ms
Stage 9: First Meaningful Frame (pumpWidget + pump):       ${firstFrameMs.toStringAsFixed(3)} ms
================================================================================
''');
      },
    );
  });
}
