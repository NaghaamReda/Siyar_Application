import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

class _FakeRegressionStoryRepo implements StoryRepository {
  final Map<String, Story> _stories = {};

  _FakeRegressionStoryRepo(List<Story> stories) {
    for (final s in stories) {
      _stories[s.id] = s;
    }
  }

  Future<List<Story>> getStories() async => _stories.values.toList();

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async =>
      _stories.values.where((s) => s.isPublished).toList();

  @override
  Future<Story?> getStoryById(String id) async => _stories[id];

  Future<Story?> getStoryByLegacyId(String legacyId) async =>
      _stories.values.firstWhere((s) => s.legacyId == legacyId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeReactiveProgressRepo implements ProgressRepository {
  final _controller = StreamController<List<UserProgress>>.broadcast();
  final List<UserProgress> _progressList = [];

  _FakeReactiveProgressRepo(List<UserProgress> initial) {
    _progressList.addAll(initial);
  }

  void emit() {
    _controller.add(List.unmodifiable(_progressList));
  }

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async =>
      List.unmodifiable(_progressList);

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async =>
      _progressList.where((p) => p.isCompleted).toList();

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async {
    final idx = _progressList.indexWhere((p) => p.storyId == storyId);
    return idx >= 0 ? _progressList[idx] : null;
  }

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {
    final idx = _progressList.indexWhere((p) => p.storyId == progress.storyId);
    if (idx >= 0) {
      final existing = _progressList[idx];
      // Monotonic completion invariant
      final shouldBeCompleted = existing.isCompleted || progress.isCompleted;
      final completedAt = existing.completedAt ?? progress.completedAt;
      _progressList[idx] = progress.copyWith(
        isCompleted: shouldBeCompleted,
        completedAt: completedAt,
      );
    } else {
      _progressList.add(progress);
    }
    emit();
  }

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) {
    return _controller.stream.map((list) {
      final idx = list.indexWhere((p) => p.storyId == storyId);
      return idx >= 0 ? list[idx] : null;
    });
  }

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) {
    return _controller.stream;
  }

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) {
    return _controller.stream.map(
      (list) => list.where((p) => p.isCompleted).toList(),
    );
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  group('Final QA Regression: Reading Completion, Continue Reading, and Reading History', () {
    const testUser = AppUser(
      uid: 'user_qa_1',
      email: 'qa@siyar.org',
      displayName: 'QA Reader',
      isAnonymous: false,
      isAdmin: false,
    );

    final storyA = Story(
      id: 'abu-bakr',
      legacyId: 'abu-bakr',
      name: 'أبو بكر الصديق',
      normalizedName: 'ابو بكر الصديق',
      searchKeywords: const ['ابو بكر'],
      laqab: 'الصديق',
      medallion: 'ب',
      teaser: 'أول الخلفاء الراشدين',
      categoryIds: const ['kholafa'],
      summary: 'سيرة الصديق رضي الله عنه',
      sections: const [StorySection(title: 'المقدمة', body: 'المحتوى')],
      citations: const [StoryCitation(rawText: 'المصدر')],
      sortOrder: 1,
      isPublished: true,
      version: 1,
    );

    final storyB = Story(
      id: 'umar-ibn-al-khattab',
      legacyId: 'umar',
      name: 'عمر بن الخطاب',
      normalizedName: 'عمر بن الخطاب',
      searchKeywords: const ['عمر'],
      laqab: 'الفاروق',
      medallion: 'ع',
      teaser: 'ثاني الخلفاء الراشدين',
      categoryIds: const ['kholafa'],
      summary: 'سيرة الفاروق رضي الله عنه',
      sections: const [StorySection(title: 'المقدمة', body: 'المحتوى')],
      citations: const [StoryCitation(rawText: 'المصدر')],
      sortOrder: 2,
      isPublished: true,
      version: 1,
    );

    late _FakeReactiveProgressRepo fakeRepo;
    late _FakeRegressionStoryRepo fakeStoryRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = _FakeReactiveProgressRepo([
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: false,
          scrollPercent: 0.35,
          lastReadAt: DateTime.now().subtract(const Duration(minutes: 5)),
          updatedAt: DateTime.now().subtract(const Duration(minutes: 5)),
        ),
      ]);
      fakeStoryRepo = _FakeRegressionStoryRepo([storyA, storyB]);

      container = ProviderContainer(
        overrides: [
          authStateChangesProvider.overrideWithValue(const AsyncData(testUser)),
          progressRepositoryProvider.overrideWithValue(fakeRepo),
          storyRepositoryProvider.overrideWithValue(fakeStoryRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      fakeRepo.dispose();
    });

    test('1. Initial state: Story A appears in Continue Reading, 0 completed', () async {
      final sub = container.listen(
        userProgressStreamProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(sub.close);

      fakeRepo.emit();
      await pumpEventQueue();

      final continueStoryAsync = await container.read(continueReadingStoryProvider.future);
      final completedIds = container.read(userCompletedStoryIdsProvider);
      final completedStoriesAsync = await container.read(completedStoriesProvider.future);

      expect(continueStoryAsync, isNotNull);
      expect(continueStoryAsync?.id, 'abu-bakr');
      expect(completedIds.contains('abu-bakr'), isFalse);
      expect(completedStoriesAsync, isEmpty);
    });

    test('2. Completing Story A immediately drops it from Continue Reading and adds to Reading History without refresh', () async {
      final sub = container.listen(
        userProgressStreamProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(sub.close);

      fakeRepo.emit();
      await pumpEventQueue();

      // Verify before completion
      final before = await container.read(continueReadingStoryProvider.future);
      expect(before?.id, 'abu-bakr');

      // Complete Story A
      await fakeRepo.saveProgress(
        'user_qa_1',
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: true,
          scrollPercent: 1.0,
          completedAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      container.invalidate(continueReadingStoryProvider);
      container.invalidate(completedStoriesProvider);
      await pumpEventQueue();

      // Verify immediate reactive propagation
      final continueStoryAfter = await container.read(continueReadingStoryProvider.future);
      final completedIdsAfter = container.read(userCompletedStoryIdsProvider);
      final completedStoriesAfter = await container.read(completedStoriesProvider.future);

      // 1. Must disappear from Continue Reading immediately
      expect(continueStoryAfter, isNull);

      // 2. Must be marked completed
      expect(completedIdsAfter.contains('abu-bakr'), isTrue);

      // 3. Must appear in Reading History immediately
      expect(completedStoriesAfter.length, 1);
      expect(completedStoriesAfter.first.id, 'abu-bakr');
    });

    test('3. Monotonicity: Completing Story A then scrolling back does not revert completed state', () async {
      final sub = container.listen(
        userProgressStreamProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(sub.close);

      // Mark completed
      await fakeRepo.saveProgress(
        'user_qa_1',
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: true,
          completedAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      await pumpEventQueue();
      expect(container.read(userCompletedStoryIdsProvider).contains('abu-bakr'), isTrue);

      // Subsequent update with isCompleted: false should NOT downgrade
      await fakeRepo.saveProgress(
        'user_qa_1',
        UserProgress(
          storyId: 'abu-bakr',
          isStarted: true,
          isCompleted: false,
          scrollPercent: 0.1,
          updatedAt: DateTime.now(),
        ),
      );
      await pumpEventQueue();
      final existing = await fakeRepo.getProgress('user_qa_1', 'abu-bakr');
      expect(existing?.isCompleted, isTrue);
      expect(container.read(userCompletedStoryIdsProvider).contains('abu-bakr'), isTrue);
    });
  });
}
