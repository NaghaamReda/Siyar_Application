import 'dart:async';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';
import 'package:siyar_al_sahaba/core/theme/app_theme.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_condition.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/firestore/category_dto.dart';
import 'package:siyar_al_sahaba/features/categories/data/firestore/firestore_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/data/offline_first_category_repository.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/isar_user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/firestore/firestore_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/progress/data/offline_first_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/firestore_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/offline_first_story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Isar isar;
  late FakeFirebaseFirestore fakeFirestore;
  late LocalStoryRepository localStoryRepo;
  late LocalCategoryRepository localCategoryRepo;
  late LocalUserDataRepository localUserDataRepo;
  late FirestoreStoryRepository firestoreStoryRepo;
  late FirestoreCategoryRepository firestoreCategoryRepo;
  late FirestoreUserDataRepository firestoreUserDataRepo;
  late OfflineFirstStoryRepository offlineStoryRepo;
  late OfflineFirstCategoryRepository offlineCategoryRepo;
  late OfflineFirstUserDataRepository offlineUserDataRepo;

  const testUid = 'test_user_qa_final';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('siyar_final_sync_test_');
    isar = await Isar.open(
      [
        IsarStorySchema,
        IsarCategorySchema,
        IsarTimelineEventSchema,
        IsarReferenceWorkSchema,
        IsarWisdomArticleSchema,
        IsarQuoteSchema,
        IsarUserProgressSchema,
        IsarUserBookmarkSchema,
        IsarSyncQueueItemSchema,
        IsarSyncMetadataSchema,
        IsarAchievementSchema,
        IsarUserAchievementSchema,
        IsarUserLearningProgressSchema,
      ],
      directory: tempDir.path,
      name: 'siyar_final_sync_db_${DateTime.now().microsecondsSinceEpoch}',
    );

    fakeFirestore = FakeFirebaseFirestore();
    localStoryRepo = LocalStoryRepository(isar);
    localCategoryRepo = LocalCategoryRepository(isar);
    localUserDataRepo = LocalUserDataRepository(isar);

    firestoreStoryRepo = FirestoreStoryRepository(firestore: fakeFirestore);
    firestoreCategoryRepo = FirestoreCategoryRepository(firestore: fakeFirestore);
    firestoreUserDataRepo = FirestoreUserDataRepository(firestore: fakeFirestore);

    offlineStoryRepo = OfflineFirstStoryRepository(
      localRepo: localStoryRepo,
      remoteRepo: firestoreStoryRepo,
    );
    offlineCategoryRepo = OfflineFirstCategoryRepository(
      localRepo: localCategoryRepo,
      remoteRepo: firestoreCategoryRepo,
    );
    offlineUserDataRepo = OfflineFirstUserDataRepository(
      localRepo: localUserDataRepo,
      remoteRepo: firestoreUserDataRepo,
    );
  });

  tearDown(() async {
    offlineStoryRepo.dispose();
    offlineCategoryRepo.dispose();
    offlineUserDataRepo.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (isar.isOpen) {
      await isar.close(deleteFromDisk: true);
    }
    if (tempDir.existsSync()) {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    }
  });

  Story createSampleStory({
    required String id,
    required String name,
    required int sortOrder,
    bool isPublished = true,
  }) {
    return Story(
      id: id,
      legacyId: id,
      name: name,
      normalizedName: name,
      searchKeywords: [name],
      medallion: name.isNotEmpty ? name.substring(0, 1) : 'أ',
      teaser: name,
      categoryIds: const ['cat_kholafa'],
      summary: 'موجز $name',
      sections: const [],
      citations: const [],
      sortOrder: sortOrder,
      isPublished: isPublished,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  Category createSampleCategory({
    required String id,
    required String nameAr,
    required int sortOrder,
    bool isActive = true,
  }) {
    return Category(
      id: id,
      nameAr: nameAr,
      descriptionAr: 'وصف $nameAr',
      sortOrder: sortOrder,
      storyCount: 1,
      isActive: isActive,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  Achievement createSampleAchievement({
    required String id,
    required String titleAr,
    required int sortOrder,
    bool isActive = true,
  }) {
    return Achievement(
      id: id,
      titleAr: titleAr,
      descriptionAr: 'وصف وسام $titleAr',
      badgeIcon: 'badge_sample',
      targetValue: 5,
      sortOrder: sortOrder,
      isActive: isActive,
      condition: AchievementCondition.fromLegacy(
        id: id,
        group: Achievement.groupGeneral,
        targetValue: 5,
      ),
    );
  }

  group('Story Synchronization & Atomic Reconciliation', () {
    test('Remote story creation populates local Isar through snapshot listener', () async {
      final storyA = createSampleStory(id: 'abu_bakr', name: 'أبو بكر الصديق', sortOrder: 1);
      await fakeFirestore.collection('stories').doc(storyA.id).set(StoryDto.toMap(storyA));

      final firstEmission = await offlineStoryRepo
          .watchPublishedStories()
          .firstWhere((list) => list.any((s) => s.id == 'abu_bakr'));

      expect(firstEmission.any((s) => s.id == 'abu_bakr'), isTrue);
      expect(firstEmission.firstWhere((s) => s.id == 'abu_bakr').name, equals('أبو بكر الصديق'));

      final isarLocal = await isar.isarStorys.filter().canonicalIdEqualTo('abu_bakr').findFirst();
      expect(isarLocal, isNotNull);
      expect(isarLocal!.isPublished, isTrue);
    });

    test('Remote disabling of a story reconciles local Isar and hides it immediately', () async {
      final storyA = createSampleStory(id: 'story_a', name: 'القصة أ', sortOrder: 1);
      final storyB = createSampleStory(id: 'story_b', name: 'القصة ب', sortOrder: 2);
      final storyC = createSampleStory(id: 'story_c', name: 'القصة ج', sortOrder: 3);

      await fakeFirestore.collection('stories').doc(storyA.id).set(StoryDto.toMap(storyA));
      await fakeFirestore.collection('stories').doc(storyB.id).set(StoryDto.toMap(storyB));
      await fakeFirestore.collection('stories').doc(storyC.id).set(StoryDto.toMap(storyC));

      await offlineStoryRepo.watchPublishedStories().firstWhere((list) => list.length == 3);

      // Verify all 3 in Isar
      expect((await isar.isarStorys.where().findAll()).length, equals(3));

      // Admin disables story B in Firestore
      await fakeFirestore.collection('stories').doc(storyB.id).update({'isPublished': false});

      // Stream must emit updated list containing only A and C
      final updatedEmission = await offlineStoryRepo.watchPublishedStories().firstWhere((list) => list.length == 2);
      final ids = updatedEmission.map((s) => s.id).toList();
      expect(ids, containsAll(['story_a', 'story_c']));
      expect(ids, isNot(contains('story_b')));

      // In Isar, story_b is now marked isPublished = false
      final isarB = await isar.isarStorys.filter().canonicalIdEqualTo('story_b').findFirst();
      expect(isarB, isNotNull);
      expect(isarB!.isPublished, isFalse);
    });

    test('Remote deletion of a story reconciles local Isar and removes it from published view', () async {
      final storyA = createSampleStory(id: 'story_x', name: 'القصة س', sortOrder: 1);
      final storyB = createSampleStory(id: 'story_y', name: 'القصة ص', sortOrder: 2);

      await fakeFirestore.collection('stories').doc(storyA.id).set(StoryDto.toMap(storyA));
      await fakeFirestore.collection('stories').doc(storyB.id).set(StoryDto.toMap(storyB));

      await offlineStoryRepo.watchPublishedStories().firstWhere((list) => list.length == 2);

      // Admin permanently deletes story_y in Firestore
      await fakeFirestore.collection('stories').doc(storyB.id).delete();

      final updatedEmission = await offlineStoryRepo.watchPublishedStories().firstWhere((list) => list.length == 1);
      expect(updatedEmission.first.id, equals('story_x'));

      // In Isar, story_y is unpublished
      final isarY = await isar.isarStorys.filter().canonicalIdEqualTo('story_y').findFirst();
      expect(isarY!.isPublished, isFalse);
    });

    test('Empty remote result is safely ignored to preserve local offline cache', () async {
      final storyA = createSampleStory(id: 'story_lone', name: 'وحيد', sortOrder: 1);
      await fakeFirestore.collection('stories').doc(storyA.id).set(StoryDto.toMap(storyA));

      await offlineStoryRepo.watchPublishedStories().firstWhere((list) => list.isNotEmpty);

      // Admin unpublishes the only story, so remote query emits empty []
      await fakeFirestore.collection('stories').doc(storyA.id).update({'isPublished': false});

      // Local offline cache is safely preserved against total wipeout on empty snapshot
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final isarStory = await isar.isarStorys.filter().canonicalIdEqualTo('story_lone').findFirst();
      expect(isarStory, isNotNull);
      expect(isarStory!.isPublished, isTrue);
    });

    test('Rapid consecutive remote snapshots process sequentially without Isar writeTxn collisions', () async {
      final completer = Completer<List<Story>>();
      final stream = offlineStoryRepo.watchPublishedStories();
      final sub = stream.listen((list) {
        if (list.length == 5 && !completer.isCompleted) {
          completer.complete(list);
        }
      });
      addTearDown(sub.cancel);

      // Fire 5 rapid mutations in Firestore
      for (var i = 1; i <= 5; i++) {
        final s = createSampleStory(id: 'rapid_$i', name: 'سريع $i', sortOrder: i);
        await fakeFirestore.collection('stories').doc(s.id).set(StoryDto.toMap(s));
      }

      final result = await completer.future.timeout(const Duration(seconds: 5));
      expect(result.length, equals(5));
    });
  });

  group('Category Synchronization & Atomic Reconciliation', () {
    test('Remote category creation appears in watchActiveCategories', () async {
      final cat = createSampleCategory(id: 'cat_ansar', nameAr: 'الأنصار', sortOrder: 2);
      await fakeFirestore.collection('categories').doc(cat.id).set(CategoryDto.toMap(cat));

      final emission = await offlineCategoryRepo
          .watchActiveCategories()
          .firstWhere((list) => list.any((c) => c.id == 'cat_ansar'));

      expect(emission.any((c) => c.id == 'cat_ansar'), isTrue);
      expect(emission.firstWhere((c) => c.id == 'cat_ansar').nameAr, equals('الأنصار'));
    });

    test('Remote deactivation of category reconciles local Isar and removes it from active stream', () async {
      final catA = createSampleCategory(id: 'cat_a', nameAr: 'تصنيف أ', sortOrder: 1);
      final catB = createSampleCategory(id: 'cat_b', nameAr: 'تصنيف ب', sortOrder: 2);

      await fakeFirestore.collection('categories').doc(catA.id).set(CategoryDto.toMap(catA));
      await fakeFirestore.collection('categories').doc(catB.id).set(CategoryDto.toMap(catB));

      await offlineCategoryRepo.watchActiveCategories().firstWhere((list) => list.length == 2);

      // Deactivate cat_b
      await fakeFirestore.collection('categories').doc(catB.id).update({'isActive': false});

      final updatedEmission = await offlineCategoryRepo.watchActiveCategories().firstWhere((list) => list.length == 1);
      expect(updatedEmission.first.id, equals('cat_a'));

      final isarCatB = await isar.isarCategorys.filter().categoryIdEqualTo('cat_b').findFirst();
      expect(isarCatB!.isActive, isFalse);
    });
  });

  group('Achievement Visibility & Inactive State', () {
    test('IsarAchievement stores isActive and mapper faithfully preserves it', () async {
      final activeAchievement = createSampleAchievement(
        id: 'ach_active',
        titleAr: 'وسام نشط',
        sortOrder: 1,
        isActive: true,
      );
      final inactiveAchievement = createSampleAchievement(
        id: 'ach_inactive',
        titleAr: 'وسام معطل',
        sortOrder: 2,
        isActive: false,
      );

      final isarActive = IsarAchievementMapper.toIsar(activeAchievement);
      final isarInactive = IsarAchievementMapper.toIsar(inactiveAchievement);

      expect(isarActive.isActive, isTrue);
      expect(isarInactive.isActive, isFalse);

      final domainActive = IsarAchievementMapper.toDomain(isarActive);
      final domainInactive = IsarAchievementMapper.toDomain(isarInactive);

      expect(domainActive.isActive, isTrue);
      expect(domainInactive.isActive, isFalse);
    });

    test('Disabled achievement is hidden from normal user catalog unless unlocked', () async {
      final activeAch = createSampleAchievement(
        id: 'ach_visible',
        titleAr: 'وسام ظاهر',
        sortOrder: 1,
        isActive: true,
      );
      final disabledAch = createSampleAchievement(
        id: 'ach_hidden',
        titleAr: 'وسام مخفي',
        sortOrder: 2,
        isActive: false,
      );

      // Save both into local repository
      await localUserDataRepo.saveSystemAchievements([activeAch, disabledAch]);

      // Verify Isar persistence of isActive
      final localList = await localUserDataRepo.watchAchievements().first;
      expect(localList.firstWhere((a) => a.id == 'ach_visible').isActive, isTrue);
      expect(localList.firstWhere((a) => a.id == 'ach_hidden').isActive, isFalse);

      // Set up a provider container
      final container = ProviderContainer(
        overrides: [
          achievementsCatalogProvider.overrideWithValue([activeAch, disabledAch]),
          userAchievementsStreamProvider.overrideWith((ref) => Stream.value(const [])),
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

      // Overview provider should filter catalog
      final overviewAsync = container.read(achievementsOverviewProvider);
      final items = overviewAsync.asData?.value ?? [];

      final displayedIds = items.map((i) => i.achievement.id).toList();
      expect(displayedIds, contains('ach_visible'));
      expect(displayedIds, isNot(contains('ach_hidden')));
    });

    test('Step 19 preservation: legitimately unlocked inactive achievement remains visible', () async {
      final disabledAch = createSampleAchievement(
        id: 'ach_unlocked_legacy',
        titleAr: 'وسام قديم مكتسب',
        sortOrder: 3,
        isActive: false, // Disabled by admin!
      );

      await localUserDataRepo.saveSystemAchievements([disabledAch]);

      // User has unlocked this achievement
      final unlockedUa = UserAchievement(
        achievementId: 'ach_unlocked_legacy',
        isUnlocked: true,
        progressValue: 5,
        targetValue: 5,
        unlockedAt: DateTime.now().toUtc(),
      );
      await localUserDataRepo.saveUserAchievement(testUid, unlockedUa);

      final container = ProviderContainer(
        overrides: [
          achievementsCatalogProvider.overrideWithValue([disabledAch]),
          userAchievementsStreamProvider.overrideWith((ref) => Stream.value([unlockedUa])),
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

      final overviewAsync = container.read(achievementsOverviewProvider);
      final items = overviewAsync.asData?.value ?? [];

      final displayedIds = items.map((i) => i.achievement.id).toList();
      expect(displayedIds, contains('ach_unlocked_legacy'));
      final unlockedItem = items.firstWhere((i) => i.achievement.id == 'ach_unlocked_legacy');
      expect(unlockedItem.isUnlocked, isTrue);
    });
  });

  group('Dark Theme Semantic Tokens & Contrast', () {
    testWidgets('Dark theme tokens provide high-contrast text and icons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (context) {
              final textPrimary = context.textPrimary;
              final textSecondary = context.textSecondary;
              final primaryAccent = context.primaryAccent;
              final goldColor = context.goldColor;

              expect(context.isDark, isTrue);
              expect(textPrimary, equals(AppColors.darkIvory));
              expect(textSecondary, equals(AppColors.darkSand));
              expect(primaryAccent, equals(AppColors.darkGold));
              expect(goldColor, equals(AppColors.darkGold));

              // Verify luminance contrast ratio exceeds WCAG AAA (7.0:1) on darkMidnightNavy
              final bgLuminance = AppColors.darkMidnightNavy.computeLuminance();
              final textLuminance = textPrimary.computeLuminance();
              final contrastRatio = (textLuminance + 0.05) / (bgLuminance + 0.05);

              expect(contrastRatio, greaterThan(7.0));

              return Container(
                color: context.canvasColor,
                child: Text(
                  'النشاط والمحفوظات',
                  style: TextStyle(color: textPrimary),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('النشاط والمحفوظات'), findsOneWidget);
    });
  });
}
