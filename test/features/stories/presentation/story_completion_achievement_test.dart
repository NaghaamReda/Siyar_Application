import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_repository.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/bookmark_repository.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/presentation/story_detail_screen.dart';

class _FakeStoryRepository implements StoryRepository {
  final Map<String, Story> stories;
  _FakeStoryRepository(this.stories);

  @override
  Future<Story?> getStoryById(String id) async => stories[id];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProgressRepo implements ProgressRepository, BookmarkRepository {
  final Map<String, UserProgress> progressMap = {};

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async =>
      progressMap[storyId];

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async =>
      progressMap.values.toList();

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async =>
      progressMap.values.where((p) => p.isCompleted).toList();

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {
    progressMap[progress.storyId] = progress;
  }

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(progressMap[storyId]);

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(progressMap.values.toList());

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(progressMap.values.where((p) => p.isCompleted).toList());

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) =>
      Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAchRepo implements AchievementRepository {
  final List<UserAchievement> saved = [];

  @override
  Future<List<Achievement>> getSystemAchievements() async =>
      SystemAchievements.all;

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async => saved;

  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement,
  ) async {
    saved.add(achievement);
  }

  @override
  Stream<List<Achievement>> watchAchievements() =>
      Stream.value(SystemAchievements.all);

  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) =>
      Stream.value(saved);
}


void main() {
  group('StoryDetailScreen Completion & Achievement Integration Tests', () {
    const testUser = AppUser(
      uid: 'user-reader-1',
      email: 'reader@test.com',
      displayName: 'Sahaba Reader',
      isAnonymous: false,
      isAdmin: false,
    );

    const testStory = Story(
      id: 'abu-bakr',
      legacyId: 'abu-bakr',
      name: 'أبو بكر الصديق',
      normalizedName: 'ابو بكر الصديق',
      searchKeywords: ['ابو', 'بكر'],
      laqab: 'الصِّدِّيق',
      medallion: 'أ',
      teaser: 'أول الخلفاء الراشدين.',
      categoryIds: ['kholafa', 'muhajir'],
      summary: 'هو عبد الله بن أبي قحافة.',
      sections: [
        StorySection(title: 'إسلامه', body: 'كان أول من أسلم من الرجال.'),
      ],
      citations: [
        StoryCitation(
          rawText: 'سير أعلام النبلاء للذهبي',
          workTitle: 'سير أعلام النبلاء',
          author: 'الذهبي',
        ),
      ],
      sortOrder: 1,
      isPublished: true,
      version: 1,
      createdAt: null,
      updatedAt: null,
    );

    testWidgets(
      '1. Tapping completion button marks story complete, unlocks first_story, and celebrates',
      (tester) async {
        final storyRepo = _FakeStoryRepository({'abu-bakr': testStory});
        final progressRepo = _FakeProgressRepo();
        final achRepo = _FakeAchRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateChangesProvider.overrideWith(
                (ref) => Stream.value(testUser),
              ),
              storyRepositoryProvider.overrideWithValue(storyRepo),
              progressRepositoryProvider.overrideWithValue(progressRepo),
              achievementRepositoryProvider.overrideWithValue(achRepo),
              storyCategoryMappingProvider.overrideWithValue({
                'abu-bakr': ['kholafa', 'muhajir'],
              }),
            ],
            child: const MaterialApp(
              home: StoryDetailScreen(storyId: 'abu-bakr'),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Initially uncompleted: completion button is visible
        final completeBtn = find.byKey(const Key('complete_story_button'));
        expect(completeBtn, findsOneWidget);
        expect(find.text('إتمام قراءة السيرة'), findsOneWidget);

        // Tap completion button
        await tester.ensureVisible(completeBtn);
        await tester.pumpAndSettle();
        await tester.tap(completeBtn);
        await tester.pumpAndSettle();

        // 1. Progress repository updated with isCompleted = true
        final savedProgress = progressRepo.progressMap['abu-bakr'];
        expect(savedProgress, isNotNull);
        expect(savedProgress!.isCompleted, isTrue);

        // 2. UI switches to completed state
        expect(
          find.text('تمت قراءة سيرة هذا الصحابي الجليل بنجاح ۞'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('complete_story_button')), findsNothing);

        // 3. Achievement evaluation unlocked 'first_story'
        expect(
          achRepo.saved.any(
            (a) => a.achievementId == 'first_story' && a.isUnlocked,
          ),
          isTrue,
        );

        // 4. In-app celebration toast appears
        expect(find.text('مبارك! وسام جديد محقق ۞'), findsOneWidget);
        expect(find.text('الخطوة الأولى'), findsOneWidget);
      },
    );
  });
}
