import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/core/sync/sync_status.dart';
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
      stories.where((s) => s.isPublished).toList();

  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async => stories.where((s) => s.isPublished).map(_toSummary).toList();

  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async =>
      stories.where((s) => s.categoryIds.contains(categoryId)).toList();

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
  Stream<List<StorySummary>> watchPublishedStorySummaries() => Stream.value(
    stories.where((s) => s.isPublished).map(_toSummary).toList(),
  );
}

class MockCategoryRepository implements CategoryRepository {
  final List<Category> categories;

  MockCategoryRepository(this.categories);

  @override
  Future<List<Category>> getActiveCategories() async => categories;

  @override
  Future<Category?> getCategoryById(String id) async =>
      categories.where((c) => c.id == id).firstOrNull;

  @override
  Stream<List<Category>> watchActiveCategories() => Stream.value(categories);
}

class MockContentRepository implements OfflineFirstContentRepository {
  final List<Quote> quotes;

  MockContentRepository(this.quotes);

  @override
  Future<List<Quote>> getQuotes() async => quotes;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProgressAndBookmarkRepo
    implements ProgressRepository, BookmarkRepository {
  final List<UserBookmark> _bookmarks = [];
  bool wasBookmarkToggled = false;

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async => _bookmarks;

  @override
  Future<bool> isBookmarked(String uid, String storyId) async =>
      _bookmarks.any((b) => b.storyId == storyId);

  @override
  Future<void> removeBookmark(String uid, String storyId) async {
    _bookmarks.removeWhere((b) => b.storyId == storyId);
  }

  @override
  Future<bool> toggleBookmark(String uid, String storyId) async {
    wasBookmarkToggled = true;
    final idx = _bookmarks.indexWhere((b) => b.storyId == storyId);
    if (idx >= 0) {
      _bookmarks.removeAt(idx);
      return false;
    } else {
      _bookmarks.add(UserBookmark(storyId: storyId, createdAt: DateTime.now()));
      return true;
    }
  }

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) =>
      Stream.value(_bookmarks);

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
}

void main() {
  group('Phase 08: Home Screen Manuscript UI & Widget Interaction Tests', () {
    const citation = StoryCitation(rawText: 'المصدر التاريخي');
    const section = StorySection(title: 'إسلامه', body: 'المحتوى التاريخي.');

    final s1 = Story(
      id: 'abu-bakr',
      legacyId: 'abu-bakr',
      name: 'أبو بكرٍ الصِّدِّيق',
      normalizedName: 'ابو بكر الصديق',
      searchKeywords: const ['ابو', 'بكر', 'الصديق'],
      laqab: 'الصديق',
      medallion: 'أ',
      teaser: 'أول الخلفاء الراشدين وصاحب رسول الله في الغار.',
      categoryIds: const ['kholafa'],
      summary: 'مقدمة الصديق',
      sections: const [section],
      citations: const [citation],
      sortOrder: 1,
      isPublished: true,
      version: 1,
    );

    final catKholafa = Category(
      id: 'kholafa',
      nameAr: 'الخلفاء الراشدون',
      descriptionAr: 'الأربعة',
      sortOrder: 1,
      storyCount: 4,
    );

    const quote1 = Quote(
      id: 'quote-01',
      text: 'أَصْحَابِي كَالنُّجُومِ بِأَيِّهِمُ اقْتَدَيْتُمُ اهْتَدَيْتُمْ',
      source: 'رواه البيهقي في المدخل إلى السنن الكبرى',
      sortOrder: 1,
    );

    const testUser = AppUser(
      uid: 'uid-123',
      email: 'user@test.com',
      isAnonymous: false,
    );

    late MockStoryRepository storyRepo;
    late MockCategoryRepository categoryRepo;
    late MockContentRepository contentRepo;
    late MockProgressAndBookmarkRepo userRepo;

    setUp(() {
      storyRepo = MockStoryRepository([s1]);
      categoryRepo = MockCategoryRepository([catKholafa]);
      contentRepo = MockContentRepository([quote1]);
      userRepo = MockProgressAndBookmarkRepo();
    });

    Widget createTestApp({SyncStatus? syncStatus}) {
      return ProviderScope(
        overrides: [
          storyRepositoryProvider.overrideWithValue(storyRepo),
          categoryRepositoryProvider.overrideWithValue(categoryRepo),
          offlineFirstContentRepositoryProvider.overrideWithValue(contentRepo),
          progressRepositoryProvider.overrideWithValue(userRepo),
          authStateChangesProvider.overrideWith(
            (ref) => Stream.value(testUser),
          ),
          if (syncStatus != null)
            syncStatusProvider.overrideWith((ref) => Stream.value(syncStatus)),
        ],
        child: const MaterialApp(locale: Locale('ar'), home: HomeScreen()),
      );
    }

    testWidgets('1. Verbatim Quote carousel displays exact text and source', (
      tester,
    ) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Verify exact verbatim text without alteration
      expect(
        find.text(
          '« أَصْحَابِي كَالنُّجُومِ بِأَيِّهِمُ اقْتَدَيْتُمُ اهْتَدَيْتُمْ »',
        ),
        findsOneWidget,
      );
      expect(
        find.text('رواه البيهقي في المدخل إلى السنن الكبرى'),
        findsOneWidget,
      );
    });

    testWidgets(
      '2. CompanionCard displays medallion, name, laqab, teaser, and category badge',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(createTestApp());
        await tester.pumpAndSettle();

        expect(find.text('أ'), findsWidgets); // Medallion
        expect(find.text('أبو بكرٍ الصِّدِّيق'), findsOneWidget); // Name
        expect(find.text('الصديق'), findsOneWidget); // Laqab
        expect(
          find.text('أول الخلفاء الراشدين وصاحب رسول الله في الغار.'),
          findsOneWidget,
        ); // Teaser
        expect(
          find.text('الخلفاء الراشدون'),
          findsWidgets,
        ); // Category chip & badge
      },
    );

    testWidgets('3. Bookmark button triggers optimistic toggle mutation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      final bookmarkButton = find.byIcon(Icons.bookmark_border);
      expect(bookmarkButton, findsOneWidget);

      await tester.tap(bookmarkButton);
      await tester.pumpAndSettle();

      expect(userRepo.wasBookmarkToggled, isTrue);
    });

    testWidgets(
      '4. Empty search displays friendly manuscript message and reset action',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(createTestApp());
        await tester.pumpAndSettle();

        final searchField = find.byType(TextField);
        expect(searchField, findsOneWidget);

        await tester.enterText(searchField, 'غير موجود بتاتا');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(
          find.text('لم يتم العثور على نتائج تطابق «غير موجود بتاتا»'),
          findsOneWidget,
        );

        final resetButton = find.textContaining('عرض كل السير');
        expect(resetButton, findsOneWidget);

        await tester.ensureVisible(resetButton);
        await tester.tap(resetButton);
        await tester.pumpAndSettle();

        expect(find.text('أبو بكرٍ الصِّدِّيق'), findsOneWidget);
      },
    );

    testWidgets(
      '5. Sync status indicator renders subtle offline / syncing state',
      (tester) async {
        // Test offline error phase
        await tester.pumpWidget(
          createTestApp(syncStatus: const SyncStatus(phase: SyncPhase.error)),
        );
        await tester.pumpAndSettle();

        expect(find.text('محلي'), findsOneWidget);
        expect(find.byIcon(Icons.cloud_off), findsOneWidget);
      },
    );
  });
}
