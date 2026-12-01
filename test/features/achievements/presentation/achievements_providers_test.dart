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
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';

class _FakeProgressRepository implements ProgressRepository {
  final List<UserProgress> progressList;
  _FakeProgressRepository(this.progressList);

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async => progressList;

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async =>
      progressList.where((p) => p.isCompleted).toList();

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async =>
      progressList.cast<UserProgress?>().firstWhere(
        (p) => p?.storyId == storyId,
        orElse: () => null,
      );

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {}

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(null);

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(progressList);

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(progressList.where((p) => p.isCompleted).toList());
}

class _FakeAchievementRepository implements AchievementRepository {
  final List<UserAchievement> saved = [];

  @override
  Future<List<Achievement>> getSystemAchievements() async =>
      SystemAchievements.all;

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async =>
      List.unmodifiable(saved);

  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement,
  ) async {
    final idx = saved.indexWhere(
      (a) => a.achievementId == achievement.achievementId,
    );
    if (idx >= 0) {
      saved[idx] = achievement;
    } else {
      saved.add(achievement);
    }
  }

  @override
  Stream<List<Achievement>> watchAchievements() =>
      Stream.value(SystemAchievements.all);

  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) =>
      Stream.value(saved);
}

void main() {
  group('AchievementsProviders & EvaluationService Tests', () {
    const testUser = AppUser(
      uid: 'user-777',
      email: 'test@example.com',
      displayName: 'Test User',
      isAnonymous: false,
      isAdmin: false,
    );

    test('1. Catalog provider exposes all system achievements', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final catalog = container.read(achievementsCatalogProvider);
      expect(catalog.length, 21);
      expect(catalog.where((a) => a.group == Achievement.groupGeneral).length, 14);
      expect(catalog.where((a) => a.group == Achievement.groupLearning).length, 7);
      expect(catalog.first.id, 'first_story');
    });

    test(
      '2. evaluateAndPersist saves only newly unlocked achievements',
      () async {
        final fakeAchRepo = _FakeAchievementRepository();
        final fakeProgressRepo = _FakeProgressRepository([
          UserProgress(storyId: 'abu-bakr', isCompleted: true),
        ]);

        final container = ProviderContainer(
          overrides: [
            authStateChangesProvider.overrideWithValue(
              const AsyncData(testUser),
            ),
            progressRepositoryProvider.overrideWithValue(fakeProgressRepo),
            achievementRepositoryProvider.overrideWithValue(fakeAchRepo),
            storyCategoryMappingProvider.overrideWithValue({
              'abu-bakr': ['kholafa', 'muhajir'],
            }),
          ],
        );
        addTearDown(container.dispose);

        final service = container.read(achievementsEvaluationServiceProvider);

        // First run: 'first_story' must be newly unlocked
        final newlyUnlocked1 = await service.evaluateAndPersist();
        expect(newlyUnlocked1.length, 1);
        expect(newlyUnlocked1.first.achievementId, 'first_story');
        expect(fakeAchRepo.saved.length, 1);
        expect(fakeAchRepo.saved.first.achievementId, 'first_story');

        // Second run: No new progress -> 0 newly unlocked, no duplicate save
        final newlyUnlocked2 = await service.evaluateAndPersist();
        expect(newlyUnlocked2, isEmpty);
        expect(fakeAchRepo.saved.length, 1);
      },
    );

    test(
      '3. Overview provider maps catalog with user state correctly',
      () async {
        final unlockedList = [
          UserAchievement(
            achievementId: 'first_story',
            isUnlocked: true,
            unlockedAt: DateTime.utc(2026, 9, 20),
            progressValue: 1,
            targetValue: 1,
          ),
        ];

        final container = ProviderContainer(
          overrides: [
            userAchievementsStreamProvider.overrideWith(
              (ref) => Stream.value(unlockedList),
            ),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(
          achievementsOverviewProvider,
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(sub.close);

        await pumpEventQueue();

        final itemsAsync = container.read(achievementsOverviewProvider);
        final items = itemsAsync.asData?.value ?? [];
        expect(items.length, 21);

        final firstStoryItem = items.firstWhere(
          (i) => i.achievement.id == 'first_story',
        );
        expect(firstStoryItem.isUnlocked, isTrue);
        expect(firstStoryItem.progressFraction, 1.0);

        final stories5Item = items.firstWhere(
          (i) => i.achievement.id == 'stories_5',
        );
        expect(stories5Item.isUnlocked, isFalse);
        expect(stories5Item.progressFraction, 0.0);

        final unlockedCount = container.read(unlockedAchievementsCountProvider);
        expect(unlockedCount, 1);
      },
    );
  });
}
