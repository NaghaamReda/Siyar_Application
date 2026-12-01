import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/router/app_router.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/core/utils/canonical_id_resolver.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/bookmark_repository.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/offline_first_content_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

class MockStoryRepository implements StoryRepository {
  final Map<String, Story> store;

  MockStoryRepository(this.store);

  StorySummary _toSummary(Story s) => StorySummary(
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
  );

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async =>
      store.values.where((s) => s.isPublished).toList();

  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async => store.values.where((s) => s.isPublished).map(_toSummary).toList();

  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async =>
      store.values.where((s) => s.categoryIds.contains(categoryId)).toList();

  @override
  Future<Story?> getStoryById(String idOrLegacy) async {
    final canonical = CanonicalIdResolver.toCanonicalId(idOrLegacy);
    return store[canonical] ??
        store.values.where((s) => s.legacyId == idOrLegacy).firstOrNull;
  }

  @override
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  }) async => const [];

  @override
  Stream<List<Story>> watchPublishedStories() =>
      Stream.value(store.values.where((s) => s.isPublished).toList());

  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() => Stream.value(
    store.values.where((s) => s.isPublished).map(_toSummary).toList(),
  );
}

class MockCategoryRepository implements CategoryRepository {
  @override
  Future<List<Category>> getActiveCategories() async => [
    const Category(
      id: 'kholafa',
      nameAr: 'الخلفاء الراشدون',
      descriptionAr: 'الأربعة',
      sortOrder: 1,
      storyCount: 4,
    ),
  ];

  @override
  Future<Category?> getCategoryById(String id) async => null;

  @override
  Stream<List<Category>> watchActiveCategories() => Stream.value([
    const Category(
      id: 'kholafa',
      nameAr: 'الخلفاء الراشدون',
      descriptionAr: 'الأربعة',
      sortOrder: 1,
      storyCount: 4,
    ),
  ]);
}

class MockContentRepository implements OfflineFirstContentRepository {
  @override
  Future<List<Quote>> getQuotes() async => [
    const Quote(
      id: 'quote-01',
      text: 'أصحابي كالنجوم بأيهم اقتديتم اهتديتم',
      source: 'رواه البيهقي',
      sortOrder: 1,
    ),
  ];

  @override
  Future<List<TimelineEvent>> getTimelineEvents() async => [
    const TimelineEvent(
      id: 'event-01',
      yearCE: 610,
      badge: '٦١٠م',
      datetimeTag: '0610',
      title: 'نزول الوحي',
      description: 'بدء البعثة النبوية بمكة المكرمة في غار حراء.',
      sortOrder: 1,
    ),
  ];

  @override
  Future<List<WisdomArticle>> getWisdomArticles() async => [
    const WisdomArticle(
      id: 'wisdom-01',
      numberBadge: '١',
      title: 'الثبات على المبدأ',
      body: 'الصبر واليقين في مواجهة الشدائد والابتلاء.',
      sortOrder: 1,
    ),
  ];

  @override
  Future<List<ReferenceWork>> getReferenceWorks() async => [
    const ReferenceWork(
      id: 'ref-01',
      title: 'السيرة النبوية',
      author: 'ابن هشام',
      deathYear: 'ت ٢١٨هـ',
      deathYearAH: 218,
      sortOrder: 1,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProgressAndBookmarkRepo
    implements ProgressRepository, BookmarkRepository {
  @override
  Future<List<UserProgress>> getAllProgress(String uid) async => [];
  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async => [];
  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async => null;
  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {}
  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(null);
  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value([]);
  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value([]);

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async => [];
  @override
  Future<bool> isBookmarked(String uid, String storyId) async => false;
  @override
  Future<void> removeBookmark(String uid, String storyId) async {}
  @override
  Future<bool> toggleBookmark(String uid, String storyId) async => true;
  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) => Stream.value([]);
}

void main() {
  group('Phase 08: GoRouter, Canonical ID Resolution, & Deep Linking', () {
    const section = StorySection(
      title: 'البطولة',
      body: 'قصة الشجاعة في اليمامة.',
    );
    const citation = StoryCitation(rawText: '«سير أعلام النبلاء» للذهبي.');

    final buraaStory = Story(
      id: 'bura-a',
      legacyId: "bura'a",
      name: 'البراء بن مالك',
      normalizedName: 'البراء بن مالك',
      searchKeywords: const ['البراء', 'مالك'],
      laqab: 'فارس اليمامة',
      medallion: 'ب',
      teaser: 'فارس المغاوير وصاحب حديقة الموت.',
      categoryIds: const ['qadah', 'ansar'],
      summary: 'مقدمة البراء',
      sections: const [section],
      citations: const [citation],
      sortOrder: 41,
      isPublished: true,
      version: 1,
    );

    late MockStoryRepository storyRepo;

    setUp(() {
      storyRepo = MockStoryRepository({'bura-a': buraaStory});
    });

    Widget createTestApp({String initialLocation = '/'}) {
      return ProviderScope(
        overrides: [
          storyRepositoryProvider.overrideWithValue(storyRepo),
          categoryRepositoryProvider.overrideWithValue(
            MockCategoryRepository(),
          ),
          offlineFirstContentRepositoryProvider.overrideWithValue(
            MockContentRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(
            MockProgressAndBookmarkRepo(),
          ),
          authStateChangesProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(uid: 'test-user', isAnonymous: true),
            ),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            final router = ref.watch(appRouterProvider);
            router.go(initialLocation);

            return MaterialApp.router(
              routerConfig: router,
              locale: const Locale('ar'),
            );
          },
        ),
      );
    }

    testWidgets('1. Canonical route /story/bura-a loads companion details', (
      tester,
    ) async {
      await tester.pumpWidget(createTestApp(initialLocation: '/story/bura-a'));
      await tester.pumpAndSettle();

      expect(find.text('البراء بن مالك'), findsWidgets);
      expect(find.text('فارس اليمامة'), findsOneWidget);
      expect(find.text('قصة الشجاعة في اليمامة.'), findsOneWidget);
    });

    testWidgets(
      '2. Legacy alias /story/bura\'a resolves cleanly to canonical bura-a',
      (tester) async {
        await tester.pumpWidget(
          createTestApp(initialLocation: "/story/bura'a"),
        );
        await tester.pumpAndSettle();

        expect(find.text('البراء بن مالك'), findsWidgets);
        expect(find.text('فارس اليمامة'), findsOneWidget);
      },
    );

    testWidgets(
      '3. URL-encoded legacy route /story/bura%27a decodes and resolves cleanly',
      (tester) async {
        await tester.pumpWidget(
          createTestApp(initialLocation: '/story/bura%27a'),
        );
        await tester.pumpAndSettle();

        expect(find.text('البراء بن مالك'), findsWidgets);
        expect(find.text('فارس اليمامة'), findsOneWidget);
      },
    );

    testWidgets('4. Dedicated discovery route /timeline loads milestones', (
      tester,
    ) async {
      await tester.pumpWidget(createTestApp(initialLocation: '/timeline'));
      await tester.pumpAndSettle();

      expect(find.text('المسيرة التاريخية'), findsOneWidget);
      expect(find.text('نزول الوحي'), findsOneWidget);
      expect(find.text('٦١٠م'), findsOneWidget);
    });

    testWidgets('5. Dedicated discovery route /wisdom loads wisdom articles', (
      tester,
    ) async {
      await tester.pumpWidget(createTestApp(initialLocation: '/wisdom'));
      await tester.pumpAndSettle();

      expect(find.text('وقفات وعبر'), findsOneWidget);
      expect(find.text('الثبات على المبدأ'), findsOneWidget);
    });

    testWidgets(
      '6. Dedicated discovery route /references loads reference bibliography',
      (tester) async {
        await tester.pumpWidget(createTestApp(initialLocation: '/references'));
        await tester.pumpAndSettle();

        expect(find.text('المراجع المعتمدة'), findsOneWidget);
        expect(find.text('السيرة النبوية'), findsOneWidget);
        expect(find.text('المؤلف: ابن هشام'), findsOneWidget);
      },
    );
  });
}
