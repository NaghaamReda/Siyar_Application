import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/bookmark_repository.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';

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
  Future<List<Story>> getStoriesByCategory(String categoryId) async => store
      .values
      .where((s) => s.isPublished && s.categoryIds.contains(categoryId))
      .toList();

  @override
  Future<Story?> getStoryById(String idOrLegacy) async =>
      store[idOrLegacy] ??
      store.values.where((s) => s.legacyId == idOrLegacy).firstOrNull;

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

class MockProgressAndBookmarkRepository
    implements ProgressRepository, BookmarkRepository {
  final Map<String, Map<String, UserProgress>> _progressByUser = {};
  final Map<String, List<UserBookmark>> _bookmarksByUser = {};

  void seedProgress(String uid, UserProgress progress) {
    _progressByUser.putIfAbsent(uid, () => {})[progress.storyId] = progress;
  }

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async =>
      _progressByUser[uid]?[storyId];

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async =>
      _progressByUser[uid]?.values.toList() ?? [];

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async =>
      _progressByUser[uid]?.values.where((p) => p.isCompleted).toList() ?? [];

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {
    _progressByUser.putIfAbsent(uid, () => {})[progress.storyId] = progress;
  }

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(_progressByUser[uid]?[storyId]);

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(_progressByUser[uid]?.values.toList() ?? []);

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(
        _progressByUser[uid]?.values.where((p) => p.isCompleted).toList() ??
            [],
      );

  @override
  Future<bool> isBookmarked(String uid, String storyId) async =>
      _bookmarksByUser[uid]?.any((b) => b.storyId == storyId) ?? false;

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async =>
      _bookmarksByUser[uid] ?? [];

  @override
  Future<bool> toggleBookmark(String uid, String storyId) async {
    final list = _bookmarksByUser.putIfAbsent(uid, () => []);
    final idx = list.indexWhere((b) => b.storyId == storyId);
    if (idx >= 0) {
      list.removeAt(idx);
      return false;
    } else {
      list.add(UserBookmark(storyId: storyId, createdAt: DateTime.now()));
      return true;
    }
  }

  @override
  Future<void> removeBookmark(String uid, String storyId) async {
    _bookmarksByUser[uid]?.removeWhere((b) => b.storyId == storyId);
  }

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) =>
      Stream.value(_bookmarksByUser[uid] ?? []);
}

void main() {
  group('Phase 08: Continue Reading, Safe Null Timestamps, & UID Isolation', () {
    const citation = StoryCitation(rawText: 'المصدر');
    const section = StorySection(title: 'الباب', body: 'المحتوى');

    final storyActive1 = Story(
      id: 'abu-bakr',
      legacyId: 'abu-bakr',
      name: 'أبو بكرٍ الصِّدِّيق',
      normalizedName: 'ابو بكر الصديق',
      searchKeywords: const ['ابو', 'بكر'],
      medallion: 'أ',
      teaser: 'أول الخلفاء الراشدين.',
      categoryIds: const ['kholafa'],
      summary: '',
      sections: const [section],
      citations: const [citation],
      sortOrder: 1,
      isPublished: true,
      version: 1,
    );

    final storyActive2 = Story(
      id: 'umar',
      legacyId: 'umar',
      name: 'عُمَرُ بنُ الخطَّاب',
      normalizedName: 'عمر بن الخطاب',
      searchKeywords: const ['عمر'],
      medallion: 'ع',
      teaser: 'ثاني الخلفاء الراشدين.',
      categoryIds: const ['kholafa'],
      summary: '',
      sections: const [section],
      citations: const [citation],
      sortOrder: 2,
      isPublished: true,
      version: 1,
    );

    final storyUnpublished = Story(
      id: 'draft-story',
      legacyId: 'draft-story',
      name: 'مسودة قيد المراجعة',
      normalizedName: 'مسوده قيد المراجعه',
      searchKeywords: const ['مسوده'],
      medallion: 'م',
      teaser: 'غير منشورة.',
      categoryIds: const ['kholafa'],
      summary: '',
      sections: const [section],
      citations: const [citation],
      sortOrder: 99,
      isPublished: false, // NOT published
      version: 1,
    );

    late MockStoryRepository storyRepo;
    late MockProgressAndBookmarkRepository userRepo;

    setUp(() {
      storyRepo = MockStoryRepository({
        'abu-bakr': storyActive1,
        'umar': storyActive2,
        'draft-story': storyUnpublished,
      });
      userRepo = MockProgressAndBookmarkRepository();
    });

    test(
      '1. Handles nullable lastReadAt safely without throwing or mis-sorting',
      () async {
        const userA = AppUser(
          uid: 'user-a',
          email: 'userA@test.com',
          isAnonymous: false,
        );

        // Seed progress: abu-bakr has null lastReadAt, umar has non-null lastReadAt
        userRepo.seedProgress(
          'user-a',
          UserProgress(
            storyId: 'abu-bakr',
            isStarted: true,
            isCompleted: false,
            lastReadAt: null, // Null timestamp!
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );

        userRepo.seedProgress(
          'user-a',
          UserProgress(
            storyId: 'umar',
            isStarted: true,
            isCompleted: false,
            lastReadAt: DateTime.utc(2026, 2, 1), // Newer non-null timestamp
            updatedAt: DateTime.utc(2026, 2, 1),
          ),
        );

        final container = ProviderContainer(
          overrides: [
            authStateChangesProvider.overrideWithValue(AsyncData(userA)),
            storyRepositoryProvider.overrideWithValue(storyRepo),
            progressRepositoryProvider.overrideWithValue(userRepo),
          ],
        );
        addTearDown(container.dispose);

        final continueStory = await container.read(
          continueReadingStoryProvider.future,
        );
        expect(continueStory, isNotNull);
        // umar must sort ahead of abu-bakr because umar has valid non-null lastReadAt
        expect(continueStory!.id, 'umar');
      },
    );

    test('2. Uncompleted story marked isPublished == false is excluded from Continue Reading', () async {
      const userA = AppUser(
        uid: 'user-a',
        email: 'userA@test.com',
        isAnonymous: false,
      );

      // Seed progress for draft-story with recent timestamp
      userRepo.seedProgress(
        'user-a',
        UserProgress(
          storyId: 'draft-story',
          isStarted: true,
          isCompleted: false,
          lastReadAt: DateTime.utc(2026, 5, 1), // Most recent!
        ),
      );

      // Seed progress for published story abu-bakr with older timestamp
      userRepo.seedProgress(
        'user-a',
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: false,
          lastReadAt: DateTime.utc(2026, 1, 1),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          authStateChangesProvider.overrideWithValue(AsyncData(userA)),
          storyRepositoryProvider.overrideWithValue(storyRepo),
          progressRepositoryProvider.overrideWithValue(userRepo),
        ],
      );
      addTearDown(container.dispose);

      final continueStory = await container.read(
        continueReadingStoryProvider.future,
      );
      expect(continueStory, isNotNull);
      // Must NOT be draft-story despite newer timestamp; must fall back to published abu-bakr
      expect(continueStory!.id, 'abu-bakr');
    });

    test(
      '3. Strict UID isolation: User A progress never leaks to User B or Guest',
      () async {
        // Seed progress exclusively for user-A
        userRepo.seedProgress(
          'user-a',
          UserProgress(
            storyId: 'abu-bakr',
            isStarted: true,
            isCompleted: false,
            lastReadAt: DateTime.utc(2026, 1, 1),
          ),
        );

        // Active user is User B (has no progress)
        const userB = AppUser(
          uid: 'user-b',
          email: 'userB@test.com',
          isAnonymous: false,
        );

        final container = ProviderContainer(
          overrides: [
            authStateChangesProvider.overrideWithValue(const AsyncData(userB)),
            storyRepositoryProvider.overrideWithValue(storyRepo),
            progressRepositoryProvider.overrideWithValue(userRepo),
          ],
        );
        addTearDown(container.dispose);

        final continueStory = await container.read(
          continueReadingStoryProvider.future,
        );
        expect(continueStory, isNull);
      },
    );

    test(
      '4. Guest user has independent progress without leaking to other users',
      () async {
        // Guest with uid "guest-123"
        const guest = AppUser(uid: 'guest-123', isAnonymous: true);

        userRepo.seedProgress(
          'guest-123',
          UserProgress(
            storyId: 'umar',
            isStarted: true,
            isCompleted: false,
            lastReadAt: DateTime.utc(2026, 1, 1),
          ),
        );

        final container = ProviderContainer(
          overrides: [
            authStateChangesProvider.overrideWithValue(const AsyncData(guest)),
            storyRepositoryProvider.overrideWithValue(storyRepo),
            progressRepositoryProvider.overrideWithValue(userRepo),
          ],
        );
        addTearDown(container.dispose);

        final continueStory = await container.read(
          continueReadingStoryProvider.future,
        );
        expect(continueStory, isNotNull);
        expect(continueStory!.id, 'umar');
      },
    );
  });
}
