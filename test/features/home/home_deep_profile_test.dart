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
import 'package:siyar_al_sahaba/features/home/presentation/widgets/companion_card.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/continue_reading_card.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/hero_quotes_carousel.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/home_search_and_filter_bar.dart';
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

  group('Deep Investigation & Profiling', () {
    // -------------------------------------------------------------------------
    // A. Cold Startup Sequence Breakdown
    // -------------------------------------------------------------------------
    test('A. Cold Startup Sequence: Granular Timing of Every Step', () async {
      final tempDir = Directory.systemTemp.createTempSync('startup_profile_');
      final dbDir = Directory('${tempDir.path}/isar_startup');
      dbDir.createSync(recursive: true);

      // Pre-seed an existing on-disk store with 127 stories
      final seedIsar = await Isar.open(
        schemas,
        directory: dbDir.path,
        name: 'startup_test_db',
        inspector: false,
      );
      final isarStories = allStories.map(IsarStoryMapper.toIsar).toList();
      final isarCats = allCategories.map(IsarCategoryMapper.toIsar).toList();
      await seedIsar.writeTxn(() async {
        await seedIsar.isarStorys.putAll(isarStories);
        await seedIsar.isarCategorys.putAll(isarCats);
      });
      await seedIsar.close();

      // Measure Step 1: Application Bootstrap (Binding & Environment)
      final swBootstrap = Stopwatch()..start();
      WidgetsFlutterBinding.ensureInitialized();
      swBootstrap.stop();
      final bootstrapMs = swBootstrap.elapsedMicroseconds / 1000.0;

      // Measure Step 2 & 3: Isar.open & Schema Opening (On-disk existing store)
      final swOpen = Stopwatch()..start();
      final isar = await Isar.open(
        schemas,
        directory: dbDir.path,
        name: 'startup_test_db',
        inspector: false,
      );
      swOpen.stop();
      final isarOpenMs = swOpen.elapsedMicroseconds / 1000.0;

      // Measure Step 4: First Discovery Repository Read (Uncached from disk)
      final localRepo = LocalStoryRepository(isar);
      final swFirstRead = Stopwatch()..start();
      final summaries = await localRepo.getPublishedStorySummaries();
      swFirstRead.stop();
      final firstReadMs = swFirstRead.elapsedMicroseconds / 1000.0;

      // Measure Step 5: Provider Initialization (Setting up ProviderContainer)
      final swProviders = Stopwatch()..start();
      final container = ProviderContainer(
        overrides: [
          watchPublishedStorySummariesProvider.overrideWithValue(
            AsyncData(summaries),
          ),
          watchActiveCategoriesProvider.overrideWithValue(
            AsyncData(allCategories),
          ),
          homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
          authStateChangesProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(uid: 'startup_user', isAnonymous: true),
            ),
          ),
        ],
      );
      // Read providers to initialize
      container.read(filteredStorySummariesProvider);
      container.read(categoryStoryCountsProvider);
      container.read(categoryNameMapProvider);
      swProviders.stop();
      final providerInitMs = swProviders.elapsedMicroseconds / 1000.0;

      await isar.close(deleteFromDisk: true);
      tempDir.deleteSync(recursive: true);
      container.dispose();

      // ignore: avoid_print
      print('''
================================================================================
A. COLD STARTUP SEQUENCE BREAKDOWN
--------------------------------------------------------------------------------
1. Application Bootstrap (WidgetsBinding ensureInitialized): ${bootstrapMs.toStringAsFixed(3)} ms
2. Isar.open (12 Schemas on NTFS Disk):                      ${isarOpenMs.toStringAsFixed(3)} ms
3. First Discovery Read (Un-cached summaries query):          ${firstReadMs.toStringAsFixed(3)} ms
4. Provider Container & Derived Providers Initialization:     ${providerInitMs.toStringAsFixed(3)} ms
Total Pre-Frame Pipeline:                                     ${(bootstrapMs + isarOpenMs + firstReadMs + providerInitMs).toStringAsFixed(3)} ms
================================================================================
''');
    });

    // -------------------------------------------------------------------------
    // B. HomeScreen Build & Laziness Verification
    // -------------------------------------------------------------------------
    testWidgets('B. HomeScreen Laziness, Sub-Widgets & Rebuild Verification', (
      tester,
    ) async {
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

      // Render HomeScreen
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            home: HomeScreen(autoAdvance: false),
          ),
        ),
      );

      // Question 1 & 2: How many CompanionCards are currently instantiated on screen?
      final instantiatedCards = tester.widgetList(find.byType(CompanionCard));
      final cardCount = instantiatedCards.length;

      // Question 3 & 4: Sub-widget breakdown timing (isolated pumping)
      // Profile HeroQuotesCarousel alone
      final swCarousel = Stopwatch()..start();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            home: Scaffold(body: HeroQuotesCarousel(autoAdvance: false)),
          ),
        ),
      );
      swCarousel.stop();
      final carouselBuildMs = swCarousel.elapsedMicroseconds / 1000.0;

      // Profile HomeSearchAndFilterBar alone
      final swFilterBar = Stopwatch()..start();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            home: Scaffold(body: HomeSearchAndFilterBar()),
          ),
        ),
      );
      swFilterBar.stop();
      final filterBarBuildMs = swFilterBar.elapsedMicroseconds / 1000.0;

      // Profile ContinueReadingCard alone
      final swContinue = Stopwatch()..start();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            home: Scaffold(body: ContinueReadingCard()),
          ),
        ),
      );
      swContinue.stop();
      final continueBuildMs = swContinue.elapsedMicroseconds / 1000.0;

      // Profile Single CompanionCard alone
      final swCard = Stopwatch()..start();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('ar'),
            home: Scaffold(body: CompanionCard(story: allSummaries.first)),
          ),
        ),
      );
      swCard.stop();
      final singleCardBuildMs = swCard.elapsedMicroseconds / 1000.0;

      // Profile Empty Scaffold/MaterialApp alone (baseline overhead of WidgetTester pump)
      final swBaseline = Stopwatch()..start();
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('ar'),
          home: Scaffold(backgroundColor: Color(0xFFF2E7CF)),
        ),
      );
      swBaseline.stop();
      final emptyAppBuildMs = swBaseline.elapsedMicroseconds / 1000.0;

      // Question 7: Test Rebuild Isolation:
      // Does changing filter search query rebuild the whole screen or just the grid?
      // Re-mount HomeScreen
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            home: HomeScreen(autoAdvance: false),
          ),
        ),
      );

      final swSearchRebuild = Stopwatch()..start();
      container.read(homeFilterProvider.notifier).setSearchQuery('عمر');
      await tester.pump();
      swSearchRebuild.stop();
      final searchRebuildMs = swSearchRebuild.elapsedMicroseconds / 1000.0;

      // ignore: avoid_print
      print('''
================================================================================
B. HOMESCREEN PROFILING & LAZINESS VERIFICATION
--------------------------------------------------------------------------------
1. CompanionCards in Viewport (Default 800x600 surface): $cardCount of 127
   -> Is SliverGrid genuinely lazy? ${cardCount < 127 ? 'YES (only $cardCount instantiated)' : 'NO (eagerly instantiated all 127)'}
2. Sub-Widget Build Timings in WidgetTester:
   - Empty MaterialApp + Scaffold (Baseline Harness Cost): ${emptyAppBuildMs.toStringAsFixed(3)} ms
   - HeroQuotesCarousel:                                    ${carouselBuildMs.toStringAsFixed(3)} ms
   - HomeSearchAndFilterBar:                                ${filterBarBuildMs.toStringAsFixed(3)} ms
   - ContinueReadingCard:                                   ${continueBuildMs.toStringAsFixed(3)} ms
   - Single CompanionCard:                                  ${singleCardBuildMs.toStringAsFixed(3)} ms
3. State Rebuild Latency on Search Query ('عمر'):          ${searchRebuildMs.toStringAsFixed(3)} ms
================================================================================
''');

      container.dispose();
    });
  });
}
