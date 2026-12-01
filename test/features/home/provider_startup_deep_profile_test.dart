import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/database/isar_database_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/firestore/category_dto.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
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

  late Directory tempDir;
  late Isar isar;

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('provider_prof_');
    isar = await Isar.open(
      schemas,
      directory: tempDir.path,
      name: 'provider_prof_db',
      inspector: false,
    );
    await isar.writeTxn(() async {
      await isar.isarStorys.putAll(
        allStories.map(IsarStoryMapper.toIsar).toList(),
      );
      await isar.isarCategorys.putAll(
        allCategories.map(IsarCategoryMapper.toIsar).toList(),
      );
      await isar.isarQuotes.putAll(
        allQuotes
            .map(
              (q) => IsarQuote()
                ..quoteId = q.id
                ..text = q.text
                ..source = q.source
                ..sortOrder = q.sortOrder,
            )
            .toList(),
      );
    });
  });

  tearDownAll(() async {
    await isar.close(deleteFromDisk: true);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Provider Initialization Fine-Grained Timing Breakdown', () {
    test(
      '1. Baseline Container Creation & Individual Provider Cold Evaluation',
      () {
        // Benchmark A: ProviderContainer creation without overrides
        final swEmptyContainer = Stopwatch()..start();
        final emptyContainer = ProviderContainer();
        swEmptyContainer.stop();
        final emptyContainerMs = swEmptyContainer.elapsedMicroseconds / 1000.0;
        emptyContainer.dispose();

        // Benchmark B: ProviderContainer creation with overrides
        final swOverridesContainer = Stopwatch()..start();
        final overridesContainer = ProviderContainer(
          overrides: [
            isarDatabaseServiceProvider.overrideWithValue(
              IsarDatabaseService(isar),
            ),
            watchPublishedStorySummariesProvider.overrideWithValue(
              AsyncData(allSummaries),
            ),
            watchActiveCategoriesProvider.overrideWithValue(
              AsyncData(allCategories),
            ),
            homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
            authStateChangesProvider.overrideWith(
              (ref) => Stream.value(
                const AppUser(uid: 'prof_user', isAnonymous: true),
              ),
            ),
          ],
        );
        swOverridesContainer.stop();
        final overridesContainerMs =
            swOverridesContainer.elapsedMicroseconds / 1000.0;
        overridesContainer.dispose();

        // Helper function to measure cold read of a single provider in a fresh container
        double measureColdProvider(
          void Function(ProviderContainer container) reader,
        ) {
          final c = ProviderContainer(
            overrides: [
              isarDatabaseServiceProvider.overrideWithValue(
                IsarDatabaseService(isar),
              ),
              watchPublishedStorySummariesProvider.overrideWithValue(
                AsyncData(allSummaries),
              ),
              watchActiveCategoriesProvider.overrideWithValue(
                AsyncData(allCategories),
              ),
              homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
              authStateChangesProvider.overrideWith(
                (ref) => Stream.value(
                  const AppUser(uid: 'prof_user', isAnonymous: true),
                ),
              ),
            ],
          );
          final sw = Stopwatch()..start();
          reader(c);
          sw.stop();
          final ms = sw.elapsedMicroseconds / 1000.0;
          c.dispose();
          return ms;
        }

        // Profile each HomeScreen provider individually in isolation
        final msHomeFilter = measureColdProvider(
          (c) => c.read(homeFilterProvider),
        );
        final msCategoryNameMap = measureColdProvider(
          (c) => c.read(categoryNameMapProvider),
        );
        final msCategoryCounts = measureColdProvider(
          (c) => c.read(categoryStoryCountsProvider),
        );
        final msFilteredSummaries = measureColdProvider(
          (c) => c.read(filteredStorySummariesProvider),
        );
        final msFilteredStories = measureColdProvider(
          (c) => c.read(filteredStoriesProvider),
        );
        final msContinueReading = measureColdProvider(
          (c) => c.read(continueReadingStoryProvider),
        );
        final msUserBookmarks = measureColdProvider(
          (c) => c.read(userBookmarksMapProvider),
        );
        final msQuotes = measureColdProvider((c) => c.read(homeQuotesProvider));
        final msActiveCats = measureColdProvider(
          (c) => c.read(watchActiveCategoriesProvider),
        );
        final msSummariesStream = measureColdProvider(
          (c) => c.read(watchPublishedStorySummariesProvider),
        );
        final msSyncStatus = measureColdProvider(
          (c) => c.read(syncStatusProvider),
        );

        // Benchmark C: Cumulative first-paint provider initialization (reading all first-frame providers)
        final swFirstPaint = Stopwatch()..start();
        final fpContainer = ProviderContainer(
          overrides: [
            isarDatabaseServiceProvider.overrideWithValue(
              IsarDatabaseService(isar),
            ),
            watchPublishedStorySummariesProvider.overrideWithValue(
              AsyncData(allSummaries),
            ),
            watchActiveCategoriesProvider.overrideWithValue(
              AsyncData(allCategories),
            ),
            homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
            authStateChangesProvider.overrideWith(
              (ref) => Stream.value(
                const AppUser(uid: 'prof_user', isAnonymous: true),
              ),
            ),
          ],
        );
        // Providers read on first paint of HomeScreen:
        fpContainer.read(homeFilterProvider);
        fpContainer.read(categoryNameMapProvider);
        fpContainer.read(categoryStoryCountsProvider);
        fpContainer.read(filteredStorySummariesProvider);
        fpContainer.read(homeQuotesProvider);
        fpContainer.read(syncStatusProvider);
        swFirstPaint.stop();
        final firstPaintTotalMs = swFirstPaint.elapsedMicroseconds / 1000.0;
        fpContainer.dispose();

        // Benchmark D: Repeated runs (30 iterations) to establish p50 and p95
        final cumulativeRuns = <double>[];
        for (int i = 0; i < 30; i++) {
          final sw = Stopwatch()..start();
          final c = ProviderContainer(
            overrides: [
              isarDatabaseServiceProvider.overrideWithValue(
                IsarDatabaseService(isar),
              ),
              watchPublishedStorySummariesProvider.overrideWithValue(
                AsyncData(allSummaries),
              ),
              watchActiveCategoriesProvider.overrideWithValue(
                AsyncData(allCategories),
              ),
              homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
              authStateChangesProvider.overrideWith(
                (ref) => Stream.value(
                  const AppUser(uid: 'prof_user', isAnonymous: true),
                ),
              ),
            ],
          );
          c.read(homeFilterProvider);
          c.read(categoryNameMapProvider);
          c.read(categoryStoryCountsProvider);
          c.read(filteredStorySummariesProvider);
          c.read(homeQuotesProvider);
          c.read(syncStatusProvider);
          sw.stop();
          cumulativeRuns.add(sw.elapsedMicroseconds / 1000.0);
          c.dispose();
        }
        cumulativeRuns.sort();
        final p50 = cumulativeRuns[(cumulativeRuns.length * 0.50).floor()];
        final p95 = cumulativeRuns[(cumulativeRuns.length * 0.95).floor()];

        // ignore: avoid_print
        print('''
================================================================================
PROVIDER INITIALIZATION FINE-GRAINED LATENCY PROFILE (ms)
--------------------------------------------------------------------------------
1. Baseline Container Setup:
   ├── Empty ProviderContainer():                     ${emptyContainerMs.toStringAsFixed(3)} ms
   └── ProviderContainer(5 overrides):                 ${overridesContainerMs.toStringAsFixed(3)} ms

2. Individual Cold Provider Evaluation (Isolated in fresh container):
   ├── homeFilterProvider (StateNotifier):             ${msHomeFilter.toStringAsFixed(3)} ms
   ├── categoryNameMapProvider (O(1) Map):             ${msCategoryNameMap.toStringAsFixed(3)} ms
   ├── categoryStoryCountsProvider (Map aggregation):  ${msCategoryCounts.toStringAsFixed(3)} ms
   ├── filteredStorySummariesProvider (Where + Sort):   ${msFilteredSummaries.toStringAsFixed(3)} ms
   ├── filteredStoriesProvider (Full Story filter):    ${msFilteredStories.toStringAsFixed(3)} ms
   ├── continueReadingStoryProvider (FutureProvider):  ${msContinueReading.toStringAsFixed(3)} ms
   ├── userBookmarksMapProvider (StreamProvider):      ${msUserBookmarks.toStringAsFixed(3)} ms
   ├── homeQuotesProvider (FutureProvider):            ${msQuotes.toStringAsFixed(3)} ms
   ├── watchActiveCategoriesProvider (StreamProvider): ${msActiveCats.toStringAsFixed(3)} ms
   ├── watchPublishedStorySummariesProvider (Stream):  ${msSummariesStream.toStringAsFixed(3)} ms
   └── syncStatusProvider (StreamProvider):            ${msSyncStatus.toStringAsFixed(3)} ms

3. First-Paint Critical Providers (Single Batch):
   └── Total Cold First-Paint Resolution:             ${firstPaintTotalMs.toStringAsFixed(3)} ms
   └── 30-Run Distribution (Container + 6 Providers):
       ├── p50: ${p50.toStringAsFixed(3)} ms
       └── p95: ${p95.toStringAsFixed(3)} ms
================================================================================
''');
      },
    );

    test(
      '2. Synchronous Collection Work Benchmark (Where, Sort, Map, Normalize)',
      () {
        // 1. Arabic normalization of query
        final swNorm = Stopwatch()..start();
        for (int i = 0; i < 1000; i++) {
          // ignore: unused_local_variable
          final norm = allSummaries[i % allSummaries.length].normalizedName;
        }
        swNorm.stop();
        final normPer1kUs = swNorm.elapsedMicroseconds;

        // 2. Filter & Sort over 127 summaries (simulating filteredStorySummariesProvider body)
        final swFilterSort = Stopwatch()..start();
        for (int i = 0; i < 100; i++) {
          final list = allSummaries.where((s) => s.isPublished).toList();
          list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        }
        swFilterSort.stop();
        final filterSortPerRunUs = swFilterSort.elapsedMicroseconds / 100.0;

        // 3. Category count aggregation over 127 summaries
        final swCounts = Stopwatch()..start();
        for (int i = 0; i < 100; i++) {
          final counts = <String, int>{'all': allSummaries.length};
          for (final item in allSummaries) {
            for (final catId in item.categoryIds) {
              counts[catId] = (counts[catId] ?? 0) + 1;
            }
          }
        }
        swCounts.stop();
        final countsPerRunUs = swCounts.elapsedMicroseconds / 100.0;

        // 4. Category name map construction (6 categories)
        final swNameMap = Stopwatch()..start();
        for (int i = 0; i < 100; i++) {
          // ignore: unused_local_variable
          final map = {for (final c in allCategories) c.id: c.nameAr};
        }
        swNameMap.stop();
        final nameMapPerRunUs = swNameMap.elapsedMicroseconds / 100.0;

        // ignore: avoid_print
        print('''
================================================================================
SYNCHRONOUS COLLECTION COMPUTATION PROFILE
--------------------------------------------------------------------------------
1. 1,000 Normalization Lookups:        ${(normPer1kUs / 1000.0).toStringAsFixed(3)} ms (~${(normPer1kUs / 1000.0).toStringAsFixed(2)} µs / lookup)
2. Filter & Sort 127 Summaries:        ${(filterSortPerRunUs / 1000.0).toStringAsFixed(3)} ms (${filterSortPerRunUs.toStringAsFixed(1)} µs)
3. Category Counts Aggregation (127):  ${(countsPerRunUs / 1000.0).toStringAsFixed(3)} ms (${countsPerRunUs.toStringAsFixed(1)} µs)
4. Category Name Map (6 entries):       ${(nameMapPerRunUs / 1000.0).toStringAsFixed(3)} ms (${nameMapPerRunUs.toStringAsFixed(1)} µs)
Subtotal Synchronous Dart Computation: ${((filterSortPerRunUs + countsPerRunUs + nameMapPerRunUs) / 1000.0).toStringAsFixed(3)} ms
================================================================================
''');
      },
    );
  });
}
