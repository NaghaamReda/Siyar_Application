import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_condition.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_repository.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_providers.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';

class _FakeAchievementSyncRepository implements AchievementRepository {
  List<Achievement> currentCatalog;
  final StreamController<List<Achievement>> _achievementsController =
      StreamController<List<Achievement>>.broadcast();

  _FakeAchievementSyncRepository(this.currentCatalog);

  @override
  Future<List<Achievement>> getSystemAchievements() async => currentCatalog;

  @override
  Stream<List<Achievement>> watchAchievements() {
    return _achievementsController.stream;
  }

  void emit(List<Achievement> achievements) {
    currentCatalog = achievements;
    _achievementsController.add(achievements);
  }

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async => const [];

  @override
  Future<void> saveUserAchievement(String uid, UserAchievement achievement) async {}

  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) =>
      Stream.value(const []);

  void dispose() {
    _achievementsController.close();
  }
}

class _EmptyProgressRepo implements ProgressRepository {
  const _EmptyProgressRepo();

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async => const [];

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async => const [];

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async => null;

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {}

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(null);

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(const []);

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(const []);
}

void main() {
  group('STEP 19 — User-Facing Achievement Firestore Sync Tests', () {
    const customAchievement1 = Achievement(
      id: 'acheivements_test',
      titleAr: 'اختبار الإنجازات',
      descriptionAr: 'قراءة 150 سيرة من سير الصحابة',
      badgeIcon: 'medal_gold',
      targetValue: 150,
      sortOrder: 100,
      group: Achievement.groupGeneral,
      condition: AchievementCondition(
        domain: AchievementCondition.domainGeneral,
        metric: AchievementCondition.metricCompletedStories,
        op: AchievementCondition.opGte,
        targetValue: 150,
      ),
      isSystem: false,
      isActive: true,
    );

    const customAchievement2 = Achievement(
      id: 'custom_ansar_master',
      titleAr: 'سيد الأنصار',
      descriptionAr: 'قراءة 20 سيرة من الأنصار',
      badgeIcon: 'star_crescent',
      targetValue: 20,
      sortOrder: 101,
      group: Achievement.groupGeneral,
      condition: AchievementCondition(
        domain: AchievementCondition.domainGeneral,
        metric: AchievementCondition.metricCategoryCompletion,
        op: AchievementCondition.opGte,
        targetValue: 20,
        filter: 'ansar',
      ),
      isSystem: false,
      isActive: true,
    );

    const inactiveCustomAchievement = Achievement(
      id: 'inactive_custom',
      titleAr: 'إنجاز معطل',
      descriptionAr: 'إنجاز مخصص غير مفعل',
      badgeIcon: 'lock',
      targetValue: 5,
      sortOrder: 102,
      group: Achievement.groupGeneral,
      condition: AchievementCondition(
        domain: AchievementCondition.domainGeneral,
        metric: AchievementCondition.metricCompletedStories,
        op: AchievementCondition.opGte,
        targetValue: 5,
      ),
      isSystem: false,
      isActive: false,
    );

    test('1. Baseline canonical catalog contains exactly 21 achievements', () {
      final repo = _FakeAchievementSyncRepository(SystemAchievements.all);
      addTearDown(repo.dispose);

      final container = ProviderContainer(
        overrides: [
          achievementRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final catalog = container.read(achievementsCatalogProvider);
      expect(catalog.length, 21);
      expect(catalog.every((a) => a.isSystem), isTrue);
    });

    test('2. 21 canonical + 1 custom Firestore achievement -> catalog contains 22', () async {
      final repo = _FakeAchievementSyncRepository(SystemAchievements.all);
      addTearDown(repo.dispose);

      final container = ProviderContainer(
        overrides: [
          achievementRepositoryProvider.overrideWithValue(repo),
          progressRepositoryProvider.overrideWithValue(const _EmptyProgressRepo()),
        ],
      );
      addTearDown(container.dispose);

      // Listen to keep streams alive
      final subCatalog = container.listen(achievementsCatalogProvider, (_, _) {});
      addTearDown(subCatalog.close);
      final subOverview = container.listen(achievementsOverviewProvider, (_, _) {});
      addTearDown(subOverview.close);

      // Initially fallback to canonical
      expect(container.read(achievementsCatalogProvider).length, 21);

      // Stream emits 21 + 1 custom
      final mergedList = [...SystemAchievements.all, customAchievement1];
      repo.emit(mergedList);
      await pumpEventQueue();

      final updatedCatalog = container.read(achievementsCatalogProvider);
      expect(updatedCatalog.length, 22);
      expect(updatedCatalog.any((a) => a.id == 'acheivements_test'), isTrue);

      final overview = container.read(achievementsOverviewProvider);
      expect(overview.asData?.value.length, 22);
    });

    test('3. 21 canonical + 2 custom -> catalog contains 23', () async {
      final repo = _FakeAchievementSyncRepository(SystemAchievements.all);
      addTearDown(repo.dispose);

      final container = ProviderContainer(
        overrides: [
          achievementRepositoryProvider.overrideWithValue(repo),
          progressRepositoryProvider.overrideWithValue(const _EmptyProgressRepo()),
        ],
      );
      addTearDown(container.dispose);

      final subCatalog = container.listen(achievementsCatalogProvider, (_, _) {});
      addTearDown(subCatalog.close);
      final subOverview = container.listen(achievementsOverviewProvider, (_, _) {});
      addTearDown(subOverview.close);

      final mergedList = [
        ...SystemAchievements.all,
        customAchievement1,
        customAchievement2,
      ];
      repo.emit(mergedList);
      await pumpEventQueue();

      final updatedCatalog = container.read(achievementsCatalogProvider);
      expect(updatedCatalog.length, 23);
      expect(updatedCatalog.any((a) => a.id == 'custom_ansar_master'), isTrue);

      final overview = container.read(achievementsOverviewProvider);
      expect(overview.asData?.value.length, 23);
    });

    test('4. Custom achievement displays with its Firestore condition', () async {
      final repo = _FakeAchievementSyncRepository([
        ...SystemAchievements.all,
        customAchievement1,
      ]);
      addTearDown(repo.dispose);

      final container = ProviderContainer(
        overrides: [
          achievementRepositoryProvider.overrideWithValue(repo),
          progressRepositoryProvider.overrideWithValue(const _EmptyProgressRepo()),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(achievementsCatalogProvider, (_, _) {});
      addTearDown(sub.close);

      repo.emit([...SystemAchievements.all, customAchievement1]);
      await pumpEventQueue();

      final catalog = container.read(achievementsCatalogProvider);
      final custom = catalog.firstWhere((a) => a.id == 'acheivements_test');
      expect(custom.targetValue, 150);
      expect(custom.effectiveCondition.metric, AchievementCondition.metricCompletedStories);
      expect(custom.effectiveCondition.op, AchievementCondition.opGte);
      expect(custom.effectiveCondition.targetValue, 150);
    });

    test('5. Merging does not create duplicate canonical achievements', () async {
      // Suppose Firestore has a record for canonical 'first_story' with custom sort order
      const updatedFirstStory = Achievement(
        id: 'first_story',
        titleAr: 'فاتحة القراءة المحدثة',
        descriptionAr: 'قراءة أول سيرة كاملة',
        badgeIcon: 'scroll',
        targetValue: 1,
        sortOrder: 1,
        isSystem: true,
        isActive: true,
      );

      final map = <String, Achievement>{
        for (final a in SystemAchievements.all) a.id: a,
      };
      // Merge Firestore document over canonical
      map[updatedFirstStory.id] = updatedFirstStory;
      final merged = map.values.toList();

      expect(merged.length, 21); // Still 21 unique IDs
      expect(merged.where((a) => a.id == 'first_story').length, 1);
      expect(merged.firstWhere((a) => a.id == 'first_story').titleAr, 'فاتحة القراءة المحدثة');
    });

    test('6. Inactive custom achievement is not displayed unless already unlocked', () async {
      final repo = _FakeAchievementSyncRepository([
        ...SystemAchievements.all,
        inactiveCustomAchievement,
      ]);
      addTearDown(repo.dispose);

      final container = ProviderContainer(
        overrides: [
          achievementRepositoryProvider.overrideWithValue(repo),
          progressRepositoryProvider.overrideWithValue(const _EmptyProgressRepo()),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(achievementsOverviewProvider, (_, _) {});
      addTearDown(sub.close);

      repo.emit([...SystemAchievements.all, inactiveCustomAchievement]);
      await pumpEventQueue();

      final overview = container.read(achievementsOverviewProvider);
      final items = overview.asData?.value ?? [];

      // Inactive achievement should be excluded from UI models since user has not unlocked it
      expect(items.any((i) => i.achievement.id == 'inactive_custom'), isFalse);
      expect(items.length, 21);
    });

    test('7. Missing Firestore achievement collection falls back to SystemAchievements.all', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Default container with no stream data immediately returns SystemAchievements.all
      final catalog = container.read(achievementsCatalogProvider);
      expect(catalog.length, 21);
      expect(catalog, equals(SystemAchievements.all));
    });

    test('8. Reactive stream update immediately reflects newly added achievements', () async {
      final repo = _FakeAchievementSyncRepository(SystemAchievements.all);
      addTearDown(repo.dispose);

      final container = ProviderContainer(
        overrides: [
          achievementRepositoryProvider.overrideWithValue(repo),
          progressRepositoryProvider.overrideWithValue(const _EmptyProgressRepo()),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(achievementsOverviewProvider, (_, _) {});
      addTearDown(sub.close);

      // 1. Initial state: 21 items
      expect(container.read(achievementsCatalogProvider).length, 21);

      // 2. First update: +1 custom
      repo.emit([...SystemAchievements.all, customAchievement1]);
      await pumpEventQueue();
      expect(container.read(achievementsOverviewProvider).asData?.value.length, 22);

      // 3. Second update: +2 custom
      repo.emit([...SystemAchievements.all, customAchievement1, customAchievement2]);
      await pumpEventQueue();
      expect(container.read(achievementsOverviewProvider).asData?.value.length, 23);
    });
  });
}
