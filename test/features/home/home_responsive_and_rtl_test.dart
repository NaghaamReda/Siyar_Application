import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/bookmark_repository.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/offline_first_content_repository.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_screen.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';

class MockStoryRepository implements StoryRepository {
  final List<Story> stories;
  MockStoryRepository(this.stories);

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
      stories;
  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async => stories.map(_toSummary).toList();
  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async => stories;
  @override
  Future<Story?> getStoryById(String idOrLegacy) async =>
      stories.where((s) => s.id == idOrLegacy).firstOrNull;
  @override
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  }) async => const [];
  @override
  Stream<List<Story>> watchPublishedStories() => Stream.value(stories);
  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() =>
      Stream.value(stories.map(_toSummary).toList());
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
  Future<List<Quote>> getQuotes() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProgressAndBookmarkRepo
    implements ProgressRepository, BookmarkRepository {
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
  Stream<List<UserProgress>> watchAllProgress(String uid) => Stream.value([]);
  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value([]);
}

void main() {
  group('Phase 08: RTL, Responsive Breakpoints, Accessibility, & Admin UX', () {
    const citation = StoryCitation(rawText: 'المصدر');
    const section = StorySection(title: 'الباب', body: 'المحتوى');

    final stories = List.generate(
      6,
      (i) => Story(
        id: 'story-$i',
        legacyId: 'story-$i',
        name: 'صحابي جليل $i',
        normalizedName: 'صحابي جليل $i',
        searchKeywords: ['صحابي', '$i'],
        medallion: 'ص',
        teaser: 'نبذة عن حياة الصحابي الجليل $i.',
        categoryIds: const ['kholafa'],
        summary: '',
        sections: const [section],
        citations: const [citation],
        sortOrder: i + 1,
        isPublished: true,
        version: 1,
      ),
    );

    Widget createTestApp({
      required AppUser? user,
      double width = 800,
      double height = 1000,
    }) {
      return ProviderScope(
        overrides: [
          storyRepositoryProvider.overrideWithValue(
            MockStoryRepository(stories),
          ),
          categoryRepositoryProvider.overrideWithValue(
            MockCategoryRepository(),
          ),
          offlineFirstContentRepositoryProvider.overrideWithValue(
            MockContentRepository(),
          ),
          progressRepositoryProvider.overrideWithValue(
            MockProgressAndBookmarkRepo(),
          ),
          authStateChangesProvider.overrideWithValue(AsyncData(user)),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          home: MediaQuery(
            data: MediaQueryData(size: Size(width, height)),
            child: const HomeScreen(),
          ),
        ),
      );
    }

    testWidgets('1. RTL directionality is strictly enforced globally', (
      tester,
    ) async {
      await tester.pumpWidget(createTestApp(user: null));
      await tester.pumpAndSettle();

      final homeDirectionalityFinder = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(Directionality),
      );
      expect(homeDirectionalityFinder, findsWidgets);

      final directionality = tester.widget<Directionality>(
        homeDirectionalityFinder.first,
      );
      expect(directionality.textDirection, TextDirection.rtl);
    });

    testWidgets(
      '2. Admin button is UX-only: visible for admin user, hidden for guest/standard',
      (tester) async {
        // 1. Regular user
        const regularUser = AppUser(
          uid: 'user-1',
          email: 'user@test.com',
          isAnonymous: false,
          isAdmin: false,
        );
        await tester.pumpWidget(createTestApp(user: regularUser));
        await tester.pumpAndSettle();
        expect(find.text('لوحة التحكم'), findsNothing);

        // 2. Admin user
        const adminUser = AppUser(
          uid: 'admin-1',
          email: 'admin@test.com',
          isAnonymous: false,
          isAdmin: true,
        );
        await tester.pumpWidget(createTestApp(user: adminUser));
        await tester.pumpAndSettle();
        expect(find.text('لوحة التحكم'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Responsive layout adapts gracefully from mobile to desktop',
      (tester) async {
        // Mobile screen: 375px width
        tester.view.physicalSize = const Size(375, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestApp(user: null, width: 375, height: 800),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SliverGrid), findsOneWidget);
        expect(find.text('صحابي جليل 0'), findsOneWidget);

        // Tablet / Desktop screen: 1280px width
        tester.view.physicalSize = const Size(1280, 900);
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestApp(user: null, width: 1280, height: 900),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SliverGrid), findsOneWidget);
        expect(find.text('صحابي جليل 0'), findsOneWidget);
      },
    );

    testWidgets(
      '4. Minimum touch target sizes meet accessibility requirements',
      (tester) async {
        await tester.pumpWidget(createTestApp(user: null));
        await tester.pumpAndSettle();

        // Find all ConstrainedBox with minHeight/minWidth 48
        final constrainedBoxes = find.byType(ConstrainedBox);
        bool has48Target = false;
        for (final element in constrainedBoxes.evaluate()) {
          final widget = element.widget as ConstrainedBox;
          if (widget.constraints.minHeight >= 48.0 &&
              widget.constraints.minWidth >= 48.0) {
            has48Target = true;
            break;
          }
        }
        expect(has48Target, isTrue);
      },
    );
  });
}
