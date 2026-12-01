import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/bookmark_repository.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/offline_first_content_repository.dart';
import 'package:siyar_al_sahaba/features/content/presentation/timeline_screen.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_screen.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';

class _FakeStoryRepo implements StoryRepository {
  final List<Story> stories;
  _FakeStoryRepo(this.stories);

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async =>
      stories.where((s) => s.isPublished).toList();

  @override
  Future<List<StorySummary>> getPublishedStorySummaries({int? limit, int? offset}) async =>
      stories.where((s) => s.isPublished).map((s) => StorySummary(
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
      )).toList();

  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async =>
      stories.where((s) => s.categoryIds.contains(categoryId)).toList();

  @override
  Future<Story?> getStoryById(String idOrLegacy) async =>
      stories.where((s) => s.id == idOrLegacy).firstOrNull;

  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() =>
      Stream.value(stories.map((s) => StorySummary(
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
      )).toList());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoryRepo implements CategoryRepository {
  @override
  Future<List<Category>> getActiveCategories() async => [
    const Category(id: 'caliphs', nameAr: 'الخلفاء الراشدون', descriptionAr: 'الأربعة', sortOrder: 1, storyCount: 1),
  ];
  @override
  Future<Category?> getCategoryById(String id) async => null;
  @override
  Stream<List<Category>> watchActiveCategories() => Stream.value([]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProgressBookmarkRepo implements ProgressRepository, BookmarkRepository {
  final List<UserProgress> progress;
  _FakeProgressBookmarkRepo(this.progress);

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async =>
      progress.where((p) => p.storyId == storyId).firstOrNull;

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async => progress;

  @override
  Future<void> saveProgress(String uid, UserProgress userProgress) async {}

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(progress);

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(progress.where((p) => p.isCompleted).toList());

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async => [];

  @override
  Future<bool> isBookmarked(String uid, String storyId) async => false;

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) => Stream.value([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeContentRepo implements OfflineFirstContentRepository {
  final List<TimelineEvent> timelineEvents;
  _FakeContentRepo({required this.timelineEvents});

  @override
  Future<List<TimelineEvent>> getTimelineEvents() async => timelineEvents;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const citation = StoryCitation(rawText: 'المصدر');
  const section = StorySection(title: 'نسبه', body: 'محتوى السيرة');

  final testStory1 = Story(
    id: 'story-1',
    legacyId: '1',
    name: 'أبو بكر الصديق',
    normalizedName: 'ابو بكر الصديق',
    searchKeywords: const ['صديق', 'خليفة'],
    laqab: 'الصديق',
    medallion: 'ض',
    teaser: 'أول الخلفاء الراشدين',
    categoryIds: const ['caliphs'],
    summary: 'مقدمة',
    sortOrder: 1,
    isPublished: true,
    sections: const [section],
    citations: const [citation],
    version: 1,
  );

  final testStory2 = Story(
    id: 'story-2',
    legacyId: '2',
    name: 'عمر بن الخطاب',
    normalizedName: 'عمر بن الخطاب',
    searchKeywords: const ['فاروق', 'خليفة'],
    laqab: 'الفاروق',
    medallion: 'ف',
    teaser: 'ثاني الخلفاء الراشدين',
    categoryIds: const ['caliphs'],
    summary: 'مقدمة',
    sortOrder: 2,
    isPublished: true,
    sections: const [section],
    citations: const [citation],
    version: 1,
  );

  final testStory3 = Story(
    id: 'story-3',
    legacyId: '3',
    name: 'عثمان بن عفان',
    normalizedName: 'عثمان بن عفان',
    searchKeywords: const ['ذو النورين', 'خليفة'],
    laqab: 'ذو النورين',
    medallion: 'ن',
    teaser: 'ثالث الخلفاء الراشدين',
    categoryIds: const ['caliphs'],
    summary: 'مقدمة',
    sortOrder: 3,
    isPublished: true,
    sections: const [section],
    citations: const [citation],
    version: 1,
  );

  group('STEP 17B — UX Refinement & Separation Invariants', () {
    testWidgets('Home screen does NOT contain the 4 redundant navigation cards', (tester) async {
      final storyRepo = _FakeStoryRepo([testStory1]);
      final catRepo = _FakeCategoryRepo();
      final progRepo = _FakeProgressBookmarkRepo([]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storyRepositoryProvider.overrideWithValue(storyRepo),
            categoryRepositoryProvider.overrideWithValue(catRepo),
            progressRepositoryProvider.overrideWithValue(progRepo),
            authStateChangesProvider.overrideWith(
              (ref) => Stream.value(const AppUser(uid: 'user-1', email: 'test@example.com', isAnonymous: false)),
            ),
            homeQuotesProvider.overrideWith((ref) => Future.value([
              const Quote(id: 'q1', text: 'حاسبوا أنفسكم قبل أن تحاسبوا', source: 'الزهد', sortOrder: 1),
            ])),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Redundant navigation cards MUST NOT be present on Home
      expect(find.text('القصص والسير'), findsNothing);
      expect(find.text('التصنيفات الستة'), findsNothing);
      expect(find.text('استكشاف الأبواب'), findsNothing);
      expect(find.text('المفضلة والمحفوظات'), findsNothing);

      // Home MUST NOT contain Reading History or Continue Reading
      expect(find.text('مواصلة القراءة'), findsNothing);
      expect(find.text('سجل القراءة'), findsNothing);

      // Core Home content remains intact
      expect(find.text('أبو بكر الصديق'), findsOneWidget);
    });

    test('Continue Reading sorting and exclusion invariants in home_providers', () async {
      final sampleProgress = [
        UserProgress(
          storyId: 'story-1',
          isStarted: true,
          isCompleted: false,
          lastReadAt: DateTime(2026, 10, 10, 12, 0),
          updatedAt: DateTime(2026, 10, 10, 12, 0),
        ),
        UserProgress(
          storyId: 'story-2',
          isStarted: true,
          isCompleted: false,
          lastReadAt: DateTime(2026, 10, 13, 15, 0), // Most recent!
          updatedAt: DateTime(2026, 10, 13, 15, 0),
        ),
        UserProgress(
          storyId: 'story-3',
          isStarted: true,
          isCompleted: true, // Completed story!
          completedAt: DateTime(2026, 10, 14, 10, 0),
          updatedAt: DateTime(2026, 10, 14, 10, 0),
        ),
      ];

      final storyRepo = _FakeStoryRepo([testStory1, testStory2, testStory3]);

      final container = ProviderContainer(
        overrides: [
          storyRepositoryProvider.overrideWithValue(storyRepo),
          progressRepositoryProvider.overrideWithValue(_FakeProgressBookmarkRepo(sampleProgress)),
          userProgressStreamProvider.overrideWith((ref) => Stream.value(sampleProgress)),
          authStateChangesProvider.overrideWithValue(
            const AsyncData(AppUser(uid: 'user-1', email: 'test@example.com', isAnonymous: false)),
          ),
        ],
      );

      // Listen to initialize stream
      container.listen(userProgressStreamProvider, (_, _) {});
      // Allow async microtasks to settle
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // userUnfinishedProgressListProvider must contain ONLY uncompleted stories, sorted newest first
      final unfinished = container.read(userUnfinishedProgressListProvider);
      expect(unfinished.length, equals(2));
      expect(unfinished[0].storyId, equals('story-2')); // Most recent activity
      expect(unfinished[1].storyId, equals('story-1'));

      // Completed story (story-3) MUST NOT appear in unfinished
      expect(unfinished.any((p) => p.storyId == 'story-3'), isFalse);

      // continueReadingStoryProvider must return story-2
      final continueReadingStory = await container.read(continueReadingStoryProvider.future);
      expect(continueReadingStory, isNotNull);
      expect(continueReadingStory!.id, equals('story-2'));

      // unfinishedStoriesProvider must return both uncompleted stories in order
      final allUnfinishedStories = await container.read(unfinishedStoriesProvider.future);
      expect(allUnfinishedStories.length, equals(2));
      expect(allUnfinishedStories[0].id, equals('story-2'));
      expect(allUnfinishedStories[1].id, equals('story-1'));

      container.dispose();
    });

    testWidgets('TimelineScreen renders spine, milestone nodes, and all events', (tester) async {
      final fakeEvents = [
        const TimelineEvent(
          id: 'event-01',
          yearCE: 610,
          badge: '٦١٠م',
          datetimeTag: '0610',
          title: 'نزول الوحي',
          description: 'بدء النبوة في غار حراء ونزول أول آيات الذكر الحكيم.',
          sortOrder: 1,
        ),
        const TimelineEvent(
          id: 'event-02',
          yearCE: 622,
          yearAH: 1,
          badge: '١هـ / ٦٢٢م',
          datetimeTag: '0622',
          title: 'الهجرة النبوية المباركة',
          description: 'هجرة المصطفى ﷺ إلى المدينة المنورة وتأسيس الدولة الإسلامية.',
          sortOrder: 2,
        ),
      ];

      final contentRepo = _FakeContentRepo(timelineEvents: fakeEvents);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            offlineFirstContentRepositoryProvider.overrideWithValue(contentRepo),
          ],
          child: const MaterialApp(
            home: TimelineScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header summary is present
      expect(find.text('معالم العصر النبوي والخلافة الراشدة'), findsOneWidget);

      // Events and badges are rendered
      expect(find.text('نزول الوحي'), findsOneWidget);
      expect(find.text('٦١٠م'), findsOneWidget);
      expect(find.text('الهجرة النبوية المباركة'), findsOneWidget);
      expect(find.text('١هـ / ٦٢٢م'), findsOneWidget);

      // Milestone numbers (Arabic numerals)
      expect(find.text('١'), findsWidgets);
      expect(find.text('٢'), findsWidgets);

      // Tap milestone to toggle selection
      await tester.tap(find.text('الهجرة النبوية المباركة'));
      await tester.pumpAndSettle();

      expect(find.text('المحطة المحددة حالياً'), findsOneWidget);
    });

    test('Classical palette tokens adhere to contrast and identity requirements', () {
      // Primary classical accents
      expect(AppColors.rust.toARGB32(), equals(0xFF96442E));
      expect(AppColors.deepUmber.toARGB32(), equals(0xFF2E2012));
      expect(AppColors.gold.toARGB32(), equals(0xFFB08A3E));

      // Calculate relative luminance of deep umber and parchment
      final deepUmberLum = AppColors.deepUmber.computeLuminance();
      final parchmentLum = AppColors.parchment.computeLuminance();

      // WCAG contrast ratio: (L1 + 0.05) / (L2 + 0.05)
      final contrastRatio = (parchmentLum + 0.05) / (deepUmberLum + 0.05);
      expect(contrastRatio, greaterThan(7.0)); // Passes WCAG AAA (minimum 7:1)
    });
  });
}
