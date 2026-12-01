import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class _FakeRegressionProgressRepo implements ProgressRepository {
  final _controller = StreamController<List<UserProgress>>.broadcast();
  final List<UserProgress> list = [];

  void emit() => _controller.add(List.unmodifiable(list));

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async => List.unmodifiable(list);

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async =>
      list.where((p) => p.isCompleted).toList();

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async {
    final idx = list.indexWhere((p) => p.storyId == storyId);
    return idx >= 0 ? list[idx] : null;
  }

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {
    final idx = list.indexWhere((p) => p.storyId == progress.storyId);
    if (idx >= 0) {
      list[idx] = progress;
    } else {
      list.add(progress);
    }
    emit();
  }

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) {
    return _controller.stream.map((l) {
      final idx = l.indexWhere((p) => p.storyId == storyId);
      return idx >= 0 ? l[idx] : null;
    });
  }

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) => _controller.stream;

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      _controller.stream.map((l) => l.where((p) => p.isCompleted).toList());

  void dispose() => _controller.close();
}

class _FakeRegressionAchRepo implements AchievementRepository {
  final List<UserAchievement> saved = [];

  @override
  Future<List<Achievement>> getSystemAchievements() async => SystemAchievements.all;

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async => saved;

  @override
  Future<void> saveUserAchievement(String uid, UserAchievement achievement) async {
    final idx = saved.indexWhere((a) => a.achievementId == achievement.achievementId);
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
  group('Final QA Regression: Achievement Real-Time Incremental Progress (0 -> 1 -> 2 -> 5)', () {
    const testUser = AppUser(
      uid: 'u_ach_qa',
      email: 'ach_qa@siyar.org',
      displayName: 'Achievement QA',
      isAnonymous: false,
      isAdmin: false,
    );

    late _FakeRegressionProgressRepo progressRepo;
    late _FakeRegressionAchRepo achRepo;
    late ProviderContainer container;

    setUp(() {
      progressRepo = _FakeRegressionProgressRepo();
      achRepo = _FakeRegressionAchRepo();

      container = ProviderContainer(
        overrides: [
          authStateChangesProvider.overrideWithValue(const AsyncData(testUser)),
          progressRepositoryProvider.overrideWithValue(progressRepo),
          achievementRepositoryProvider.overrideWithValue(achRepo),
          storyCategoryMappingProvider.overrideWithValue({
            'story-1': ['kholafa'],
            'story-2': ['kholafa'],
            'story-3': ['kholafa'],
            'story-4': ['kholafa'],
            'story-5': ['kholafa'],
          }),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      progressRepo.dispose();
    });

    test('Incremental progress updates immediately from 0 to 1 to 2 up to 5 without refresh', () async {
      final sub = container.listen(
        achievementsOverviewProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(sub.close);

      progressRepo.emit();
      await pumpEventQueue();

      // Helper to find 'stories_5' achievement in reactive overview provider
      AchievementItemUiModel getFiveStoriesItem() {
        final overviewAsync = container.read(achievementsOverviewProvider);
        return overviewAsync.asData!.value.firstWhere(
          (item) => item.achievement.id == 'stories_5',
        );
      }

      // Step 0: 0 completed -> 0/5, locked
      expect(getFiveStoriesItem().userAchievement.progressValue, 0);
      expect(getFiveStoriesItem().userAchievement.isUnlocked, isFalse);

      // Step 1: 1 completed -> 1/5, locked
      await progressRepo.saveProgress(
        'u_ach_qa',
        UserProgress(storyId: 'story-1', isCompleted: true, completedAt: DateTime.now()),
      );
      await pumpEventQueue();
      expect(getFiveStoriesItem().userAchievement.progressValue, 1);
      expect(getFiveStoriesItem().userAchievement.isUnlocked, isFalse);

      // Step 2: 2 completed -> 2/5, locked
      await progressRepo.saveProgress(
        'u_ach_qa',
        UserProgress(storyId: 'story-2', isCompleted: true, completedAt: DateTime.now()),
      );
      await pumpEventQueue();
      expect(getFiveStoriesItem().userAchievement.progressValue, 2);
      expect(getFiveStoriesItem().userAchievement.isUnlocked, isFalse);

      // Step 3: 3 completed -> 3/5, locked
      await progressRepo.saveProgress(
        'u_ach_qa',
        UserProgress(storyId: 'story-3', isCompleted: true, completedAt: DateTime.now()),
      );
      await pumpEventQueue();
      expect(getFiveStoriesItem().userAchievement.progressValue, 3);
      expect(getFiveStoriesItem().userAchievement.isUnlocked, isFalse);

      // Step 4: 4 completed -> 4/5, locked
      await progressRepo.saveProgress(
        'u_ach_qa',
        UserProgress(storyId: 'story-4', isCompleted: true, completedAt: DateTime.now()),
      );
      await pumpEventQueue();
      expect(getFiveStoriesItem().userAchievement.progressValue, 4);
      expect(getFiveStoriesItem().userAchievement.isUnlocked, isFalse);

      // Step 5: 5 completed -> 5/5, UNLOCKED!
      await progressRepo.saveProgress(
        'u_ach_qa',
        UserProgress(storyId: 'story-5', isCompleted: true, completedAt: DateTime.now()),
      );
      await pumpEventQueue();
      expect(getFiveStoriesItem().userAchievement.progressValue, 5);
      expect(getFiveStoriesItem().userAchievement.isUnlocked, isTrue);
    });
  });
}
