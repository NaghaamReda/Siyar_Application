import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_repository.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_screen.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/login_screen.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/register_screen.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/bookmark_repository.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/offline_first_content_repository.dart';
import 'package:siyar_al_sahaba/features/content/presentation/references_screen.dart';
import 'package:siyar_al_sahaba/features/content/presentation/timeline_screen.dart';
import 'package:siyar_al_sahaba/features/content/presentation/wisdom_screen.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_screen.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';
import 'package:siyar_al_sahaba/features/stories/presentation/story_detail_screen.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

// --- Fakes & Mocks ---

class _FakeStoryRepo implements StoryRepository {
  final List<Story> stories;
  _FakeStoryRepo(this.stories);

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async =>
      stories;
  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async => stories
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
  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async => stories;
  @override
  Future<Story?> getStoryById(String idOrLegacy) async => stories
      .where((s) => s.id == idOrLegacy || s.legacyId == idOrLegacy)
      .firstOrNull;
  @override
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  }) async => const [];
  @override
  Stream<List<Story>> watchPublishedStories() => Stream.value(stories);
  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() => Stream.value(
    stories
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
        .toList(),
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoryRepo implements CategoryRepository {
  final List<Category> cats = [
    const Category(
      id: 'kholafa',
      nameAr: 'الخلفاء الراشدون',
      descriptionAr: 'وصف',
      sortOrder: 1,
      storyCount: 4,
    ),
    const Category(
      id: 'ashara',
      nameAr: 'العشرة المبشرون',
      descriptionAr: 'وصف',
      sortOrder: 2,
      storyCount: 10,
    ),
  ];
  @override
  Future<List<Category>> getActiveCategories() async => cats;
  @override
  Future<Category?> getCategoryById(String id) async => null;
  @override
  Stream<List<Category>> watchActiveCategories() => Stream.value(cats);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeContentRepo implements OfflineFirstContentRepository {
  @override
  Future<List<Quote>> getQuotes() async => const [];
  @override
  Future<List<TimelineEvent>> getTimelineEvents() async => const [];
  @override
  Future<List<ReferenceWork>> getReferenceWorks() async => const [];
  @override
  Future<List<WisdomArticle>> getWisdomArticles() async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProgressRepo implements ProgressRepository, BookmarkRepository {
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
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAchievementRepo implements AchievementRepository {
  @override
  Future<List<Achievement>> getSystemAchievements() async =>
      SystemAchievements.all;
  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async =>
      const [];
  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement,
  ) async {}
  @override
  Stream<List<Achievement>> watchAchievements() =>
      Stream.value(SystemAchievements.all);
  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) =>
      Stream.value(const []);
}

class _FakeAuthRepo implements AuthRepository {
  @override
  AppUser? get currentUser => null;
  @override
  Stream<AppUser?> get authStateChanges => Stream.value(null);
  @override
  Future<AppUser> signInAnonymously() async =>
      const AppUser(uid: 'anon', isAnonymous: true);
  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async => AppUser(uid: 'user', email: email, isAnonymous: false);
  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async => AppUser(
    uid: 'user',
    email: email,
    displayName: displayName,
    isAnonymous: false,
  );
  @override
  Future<void> signOut() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Phase 13.4 Responsive Layout Hardening Across All Viewport Widths', () {
    const viewports = <double>[
      320.0, // Small mobile
      360.0, // Standard mobile
      390.0, // Modern iPhone
      412.0, // Modern Android / Pixel / Galaxy
      480.0, // Large mobile / Phablet
      768.0, // Tablet portrait
      1024.0, // Tablet landscape / Small desktop
      1280.0, // Standard desktop
      1440.0, // Wide desktop
    ];

    const sampleStory = Story(
      id: 'abu-bakr',
      legacyId: 'abu-bakr',
      name: 'أبو بكر الصديق',
      normalizedName: 'ابو بكر الصديق',
      searchKeywords: ['ابو', 'بكر', 'الصديق'],
      laqab: 'الصديق والعتيق',
      medallion: 'أ',
      teaser:
          'خليفة رسول الله صلى الله عليه وسلم وأول الخلفاء الراشدين الأبرار.',
      categoryIds: ['kholafa'],
      summary: 'مقدمة ونسب موجز في فضائل أبي بكر الصديق رضي الله عنه.',
      sections: [
        StorySection(
          title: 'النشأة والإسلام',
          body: 'كان أبو بكر رضي الله عنه أسبق الناس إيماناً بالرسالة الخاتمة.',
        ),
      ],
      citations: [StoryCitation(rawText: 'البداية والنهاية - ابن كثير')],
      sortOrder: 1,
      isPublished: true,
      version: 1,
    );

    const testUser = AppUser(
      uid: 'user-001',
      email: 'reader@example.com',
      displayName: 'القارئ الكريم',
      isAnonymous: false,
      isAdmin: true,
    );

    final stories = [sampleStory];

    Widget buildTestHarness(Widget child, double width, {double height = 900}) {
      return ProviderScope(
        overrides: [
          storyRepositoryProvider.overrideWithValue(_FakeStoryRepo(stories)),
          categoryRepositoryProvider.overrideWithValue(_FakeCategoryRepo()),
          offlineFirstContentRepositoryProvider.overrideWithValue(
            _FakeContentRepo(),
          ),
          progressRepositoryProvider.overrideWithValue(_FakeProgressRepo()),
          achievementRepositoryProvider.overrideWithValue(
            _FakeAchievementRepo(),
          ),
          authStateChangesProvider.overrideWithValue(const AsyncData(testUser)),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepo()),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: MediaQueryData(size: Size(width, height)),
              child: child,
            ),
          ),
        ),
      );
    }

    for (final width in viewports) {
      testWidgets('HomeScreen renders without overflow at ${width}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestHarness(const HomeScreen(), width));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(HomeScreen), findsOneWidget);
      });

      testWidgets('StoryDetailScreen renders without overflow at ${width}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildTestHarness(const StoryDetailScreen(storyId: 'abu-bakr'), width),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('أبو بكر الصديق'), findsWidgets);
      });

      testWidgets(
        'LoginScreen and RegisterScreen render without overflow at ${width}px',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestHarness(const LoginScreen(), width));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            buildTestHarness(const RegisterScreen(), width),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'Content screens (Timeline, Wisdom, References) render without overflow at ${width}px',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            buildTestHarness(const TimelineScreen(), width),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            buildTestHarness(const WisdomScreen(), width),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            buildTestHarness(const ReferencesScreen(), width),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('AchievementsScreen renders without overflow at ${width}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildTestHarness(const AchievementsScreen(), width),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
