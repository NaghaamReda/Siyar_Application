import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/categories/data/firestore/category_dto.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_screen.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/companion_card.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/continue_reading_card.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/hero_quotes_carousel.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/home_search_and_filter_bar.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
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

  ProviderContainer createContainer() => ProviderContainer(
    overrides: [
      watchPublishedStorySummariesProvider.overrideWithValue(
        AsyncData(allSummaries),
      ),
      watchPublishedStoriesProvider.overrideWithValue(AsyncData(allStories)),
      watchActiveCategoriesProvider.overrideWithValue(AsyncData(allCategories)),
      homeQuotesProvider.overrideWithValue(AsyncData(allQuotes)),
      authStateChangesProvider.overrideWith(
        (ref) => Stream.value(const AppUser(uid: 'wt_user', isAnonymous: true)),
      ),
    ],
  );

  group('HomeScreen Widget Tree Component-by-Component Profile', () {
    testWidgets('1. Granular Sub-Widget Tree Construction & Pumping Latency', (
      tester,
    ) async {
      final container = createContainer();

      // Warm up JIT compiler by pumping once
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            home: Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );

      // Measure isolated sub-widget rendering:
      Future<double> measureWidgetPump(Widget widget) async {
        final sw = Stopwatch()..start();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('ar'),
              home: Scaffold(body: widget),
            ),
          ),
        );
        sw.stop();
        return sw.elapsedMicroseconds / 1000.0;
      }

      // 1. Scaffold alone (harness baseline)
      final msScaffold = await measureWidgetPump(const SizedBox.shrink());

      // 2. HeroQuotesCarousel alone
      final msCarousel = await measureWidgetPump(
        const HeroQuotesCarousel(autoAdvance: false),
      );

      // 3. HomeSearchAndFilterBar alone
      final msFilterBar = await measureWidgetPump(
        const HomeSearchAndFilterBar(),
      );

      // 4. ContinueReadingCard alone
      final msContinueReading = await measureWidgetPump(
        const ContinueReadingCard(),
      );

      // 5. Single CompanionCard alone
      final msCompanionCard = await measureWidgetPump(
        CompanionCard(story: allSummaries.first),
      );

      // 6. Complete HomeScreen mounted
      final swHomeMount = Stopwatch()..start();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('ar'),
            home: HomeScreen(autoAdvance: false),
          ),
        ),
      );
      swHomeMount.stop();
      final msHomeMount = swHomeMount.elapsedMicroseconds / 1000.0;

      // 7. Post-build first frame render (tester.pump())
      final swPostBuildFrame = Stopwatch()..start();
      await tester.pump();
      swPostBuildFrame.stop();
      final msPostBuildFrame = swPostBuildFrame.elapsedMicroseconds / 1000.0;

      // 8. Steady-state repeated builds over 20 runs
      final steadyBuilds = <double>[];
      final steadyFrames = <double>[];

      for (int i = 0; i < 20; i++) {
        final swB = Stopwatch()..start();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              locale: Locale('ar'),
              home: HomeScreen(autoAdvance: false),
            ),
          ),
        );
        swB.stop();
        steadyBuilds.add(swB.elapsedMicroseconds / 1000.0);

        final swF = Stopwatch()..start();
        await tester.pump();
        swF.stop();
        steadyFrames.add(swF.elapsedMicroseconds / 1000.0);
      }

      steadyBuilds.sort();
      steadyFrames.sort();

      final buildP50 = steadyBuilds[(steadyBuilds.length * 0.50).floor()];
      final buildP95 = steadyBuilds[(steadyBuilds.length * 0.95).floor()];

      final frameP50 = steadyFrames[(steadyFrames.length * 0.50).floor()];
      final frameP95 = steadyFrames[(steadyFrames.length * 0.95).floor()];

      // ignore: avoid_print
      print('''
================================================================================
HOMESCREEN WIDGET TREE SUB-COMPONENT PROFILE (ms)
--------------------------------------------------------------------------------
1. Isolated Sub-Widget Builds:
   ├── Scaffold / Harness Baseline:            ${msScaffold.toStringAsFixed(3)} ms
   ├── HeroQuotesCarousel:                     ${msCarousel.toStringAsFixed(3)} ms
   ├── HomeSearchAndFilterBar:                 ${msFilterBar.toStringAsFixed(3)} ms
   ├── ContinueReadingCard:                    ${msContinueReading.toStringAsFixed(3)} ms
   └── Single CompanionCard:                   ${msCompanionCard.toStringAsFixed(3)} ms

2. First HomeScreen Mount (Full Composite View):
   ├── Initial pumpWidget (Build + Layout):    ${msHomeMount.toStringAsFixed(3)} ms
   └── Initial pump (Post-build render frame): ${msPostBuildFrame.toStringAsFixed(3)} ms

3. Steady-State Distribution (20 Iterations):
   ├── Build (pumpWidget):
   │   ├── p50: ${buildP50.toStringAsFixed(3)} ms
   │   └── p95: ${buildP95.toStringAsFixed(3)} ms
   └── Render Frame (pump):
       ├── p50: ${frameP50.toStringAsFixed(3)} ms
       └── p95: ${frameP95.toStringAsFixed(3)} ms
================================================================================
''');

      container.dispose();
    });
  });
}
