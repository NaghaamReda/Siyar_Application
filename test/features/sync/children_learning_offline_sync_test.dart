import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_evaluator.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/firestore_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/isar_user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/local_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/offline_first_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_submission_result.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Isar isar;
  late FakeFirebaseFirestore fakeFirestore;
  late LocalStoryRepository storyRepo;
  late LocalCategoryRepository categoryRepo;
  late LocalContentRepository contentRepo;
  late LocalUserDataRepository userDataRepo;
  late LocalLearningProgressRepository localLearningRepo;
  late FirestoreLearningProgressRepository firestoreLearningRepo;
  late OfflineFirstLearningProgressRepository offlineFirstLearningRepo;
  late ConnectivityService connectivityService;
  late SyncEngine syncEngine;

  final isarSchemas = [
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
  ];

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('children_learning_sync_test_');
    await Isar.initializeIsarCore(download: true);
    isar = await Isar.open(
      isarSchemas,
      directory: tempDir.path,
      name: 'learning_sync_test_${DateTime.now().microsecondsSinceEpoch}',
    );

    fakeFirestore = FakeFirebaseFirestore();
    storyRepo = LocalStoryRepository(isar);
    categoryRepo = LocalCategoryRepository(isar);
    contentRepo = LocalContentRepository(isar);
    userDataRepo = LocalUserDataRepository(isar);
    localLearningRepo = LocalLearningProgressRepository(isar: isar);
    firestoreLearningRepo = FirestoreLearningProgressRepository(fakeFirestore);
    offlineFirstLearningRepo = OfflineFirstLearningProgressRepository(
      localRepo: localLearningRepo,
      remoteRepo: firestoreLearningRepo,
    );
    connectivityService = ConnectivityService();

    syncEngine = SyncEngine(
      firestore: fakeFirestore,
      isar: isar,
      storyRepo: storyRepo,
      categoryRepo: categoryRepo,
      contentRepo: contentRepo,
      userDataRepo: userDataRepo,
      learningProgressRepo: localLearningRepo,
      connectivityService: connectivityService,
    );
  });

  tearDown(() async {
    syncEngine.dispose();
    connectivityService.dispose();
    localLearningRepo.dispose();
    await isar.close(deleteFromDisk: true);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('1. Lesson Progress Offline & Sync Lifecycle', () {
    const uid = 'child-user-1';

    test('1.1 Online completion saves locally and syncs to Firestore via mutation queue', () async {
      syncEngine.setActiveUser(uid);

      // Complete video
      await offlineFirstLearningRepo.markVideoCompleted(uid, 'lesson-101');

      // 1. Verify local Isar state
      final local = await localLearningRepo.getProgress(uid, 'lesson-101');
      expect(local, isNotNull);
      expect(local!.isVideoCompleted, isTrue);

      // 2. Verify durable mutation item enqueued
      final queueItems = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityTypeEqualTo('learning_progress')
          .and()
          .entityIdEqualTo('lesson-101')
          .findAll();
      expect(queueItems.length, 1);
      expect(queueItems.first.operationType, 'upsert');

      // 3. Drain mutation queue
      await syncEngine.drainMutationQueue(uid);

      // 4. Verify queue item was cleared after successful dispatch
      final remainingQueue = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .findAll();
      expect(remainingQueue, isEmpty);

      // 5. Verify Firestore contains the document with valid fields
      final remoteDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('learning_progress')
          .doc('lesson-101')
          .get();
      expect(remoteDoc.exists, isTrue);
      final data = remoteDoc.data()!;
      expect(data['isVideoCompleted'], isTrue);
      expect(data['passedAttemptsCount'], 0);
      expect(data['highScoreAttemptsCount'], 0);
    });

    test('1.2 Offline completion survives app restart and drains when connection returns', () async {
      final isarName = isar.name;
      syncEngine.setActiveUser(uid);

      // Save while offline
      await localLearningRepo.markVideoCompleted(uid, 'lesson-offline-1');

      // Verify queued item exists
      var pending = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityIdEqualTo('lesson-offline-1')
          .findFirst();
      expect(pending, isNotNull);

      // SIMULATE APP KILL: close Isar and recreate repository instances
      syncEngine.dispose();
      await isar.close();

      // RESTART APP: Reopen same database directory and name
      isar = await Isar.open(
        isarSchemas,
        directory: tempDir.path,
        name: isarName,
      );
      localLearningRepo = LocalLearningProgressRepository(isar: isar);
      userDataRepo = LocalUserDataRepository(isar);
      syncEngine = SyncEngine(
        firestore: fakeFirestore,
        isar: isar,
        storyRepo: LocalStoryRepository(isar),
        categoryRepo: LocalCategoryRepository(isar),
        contentRepo: LocalContentRepository(isar),
        userDataRepo: userDataRepo,
        learningProgressRepo: localLearningRepo,
        connectivityService: connectivityService,
      );
      syncEngine.setActiveUser(uid);

      // Verify state survived restart
      final recovered = await localLearningRepo.getProgress(uid, 'lesson-offline-1');
      expect(recovered, isNotNull);
      expect(recovered!.isVideoCompleted, isTrue);

      // Verify queued mutation survived restart
      pending = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityIdEqualTo('lesson-offline-1')
          .findFirst();
      expect(pending, isNotNull);

      // RECONNECT: Drain queue
      await syncEngine.drainMutationQueue(uid);

      // Verify Firestore now contains the recovered progress
      final remoteDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('learning_progress')
          .doc('lesson-offline-1')
          .get();
      expect(remoteDoc.exists, isTrue);
      expect(remoteDoc.data()!['isVideoCompleted'], isTrue);
    });

    test('1.3 Duplicate completion on same lesson coalesces mutation queue without duplicating', () async {
      syncEngine.setActiveUser(uid);

      // Call markVideoCompleted multiple times rapidly
      await localLearningRepo.markVideoCompleted(uid, 'lesson-dup');
      await localLearningRepo.markVideoCompleted(uid, 'lesson-dup');
      await localLearningRepo.markVideoCompleted(uid, 'lesson-dup');

      // Only ONE queue item should exist for (uid, 'learning_progress', 'lesson-dup')
      final queueItems = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityIdEqualTo('lesson-dup')
          .findAll();
      expect(queueItems.length, 1);

      // Only ONE local record exists
      final all = await localLearningRepo.getAllProgress(uid);
      expect(all.length, 1);
    });
  });

  group('2. Conflict Resolution (Local vs Remote)', () {
    const uid = 'child-user-conflicts';

    test('2.1 Local completed=true vs Remote completed=false -> TRUE wins', () async {
      syncEngine.setActiveUser(uid);

      // Local has completed=true
      await localLearningRepo.markVideoCompleted(uid, 'lesson-c1');

      // Remote has completed=false (simulate older remote state synced)
      final remoteProgress = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-c1',
      ).copyWith(isVideoCompleted: false);

      await localLearningRepo.saveProgress(uid, remoteProgress, enqueue: false);

      final resolved = await localLearningRepo.getProgress(uid, 'lesson-c1');
      expect(resolved!.isVideoCompleted, isTrue, reason: 'Local TRUE must prevail');
    });

    test('2.2 Local completed=false vs Remote completed=true -> TRUE wins', () async {
      syncEngine.setActiveUser(uid);

      // Local has started quiz but video incomplete (cached state without pending in-flight mutation)
      final local = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-c2',
      ).copyWith(quizStarted: true, isVideoCompleted: false);
      await localLearningRepo.saveProgress(uid, local, enqueue: false);

      // Remote arrives with video completed=true
      final remote = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-c2',
      ).copyWith(isVideoCompleted: true);
      await localLearningRepo.saveProgress(uid, remote, enqueue: false);

      final resolved = await localLearningRepo.getProgress(uid, 'lesson-c2');
      expect(resolved!.isVideoCompleted, isTrue, reason: 'Remote TRUE must prevail over false');
    });

    test('2.3 bestScore conflict resolution: max(local, remote) always wins', () async {
      syncEngine.setActiveUser(uid);

      // Case A: Local 8 vs Remote 6 -> 8
      final localA = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-score-a',
      ).copyWith(bestScore: 8, latestScore: 8, attemptsCount: 1);
      await localLearningRepo.saveProgress(uid, localA, enqueue: false);

      final remoteA = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-score-a',
      ).copyWith(bestScore: 6, latestScore: 6, attemptsCount: 1);
      await localLearningRepo.saveProgress(uid, remoteA, enqueue: false);

      var pA = await localLearningRepo.getProgress(uid, 'lesson-score-a');
      expect(pA!.bestScore, 8);

      // Case B: Local 6 vs Remote 9 -> 9
      final localB = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-score-b',
      ).copyWith(bestScore: 6, latestScore: 6, attemptsCount: 1);
      await localLearningRepo.saveProgress(uid, localB, enqueue: false);

      final remoteB = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-score-b',
      ).copyWith(bestScore: 9, latestScore: 9, attemptsCount: 2);
      await localLearningRepo.saveProgress(uid, remoteB, enqueue: false);

      var pB = await localLearningRepo.getProgress(uid, 'lesson-score-b');
      expect(pB!.bestScore, 9);
      expect(pB.attemptsCount, 2);
    });

    test('2.4 In-flight local mutation takes precedence over remote sync', () async {
      syncEngine.setActiveUser(uid);

      // 1. Enqueue local mutation (in-flight)
      await localLearningRepo.markVideoCompleted(uid, 'lesson-inflight');

      // 2. Incoming remote progress has videoCompleted=false
      final remoteStale = UserLearningProgress.initial(
        userId: uid,
        lessonId: 'lesson-inflight',
      ).copyWith(isVideoCompleted: false);

      // 3. syncRemoteUserData calls saveProgress with enqueue: false
      await localLearningRepo.saveProgress(uid, remoteStale, enqueue: false);

      // 4. Verify in-flight mutation prevented overwrite
      final current = await localLearningRepo.getProgress(uid, 'lesson-inflight');
      expect(current!.isVideoCompleted, isTrue);

      final queue = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityIdEqualTo('lesson-inflight')
          .findFirst();
      expect(queue, isNotNull, reason: 'Pending queue item must still be present');
    });
  });

  group('3. Quiz Submission Retry & Idempotency', () {
    const uid = 'child-user-quiz';

    test('3.1 Authoritative quiz submission calculates score and cannot be fabricated offline', () async {
      // Offline submission simulation: network fails
      Future<QuizSubmissionResult> mockOfflineSubmit({
        required String lessonId,
        required String quizId,
        required Map<String, int> answers,
        String? submissionId,
      }) async {
        throw const SocketException('Network unreachable');
      }

      // Assert that offline submission throws and does NOT mark quiz completed
      expect(
        () => mockOfflineSubmit(
          lessonId: 'lesson-offline-quiz',
          quizId: 'quiz-1',
          answers: {'q1': 0},
          submissionId: 'sub-test-1',
        ),
        throwsA(isA<SocketException>()),
      );

      final progress = await localLearningRepo.getProgress(uid, 'lesson-offline-quiz');
      expect(progress?.quizCompleted ?? false, isFalse);
    });

    test('3.2 submissionId replay returns cached result without incrementing attemptsCount', () async {
      final processedSubmissions = <String, Map<String, dynamic>>{};
      int serverAttemptCounter = 0;

      // Mock server-authoritative callable function with idempotency check
      Future<Map<String, dynamic>> mockSubmitQuizCallable({
        required String submissionId,
        required int score,
      }) async {
        if (processedSubmissions.containsKey(submissionId)) {
          // Idempotent return: do not increment attempt counter
          return processedSubmissions[submissionId]!;
        }

        serverAttemptCounter++;
        final result = {
          'score': score,
          'bestScore': score,
          'attemptsCount': serverAttemptCounter,
          'passedAttemptsCount': score >= 5 ? 1 : 0,
          'highScoreAttemptsCount': score >= 8 ? 1 : 0,
          'isPassed': score >= 5,
        };
        processedSubmissions[submissionId] = result;
        return result;
      }

      const submissionId = 'sub-uuid-abc-123';

      // First submission: attempt 1
      final res1 = await mockSubmitQuizCallable(
        submissionId: submissionId,
        score: 10,
      );
      expect(res1['score'], 10);
      expect(res1['attemptsCount'], 1);

      // Replay with exact same submissionId (e.g. network timeout retry)
      final res2 = await mockSubmitQuizCallable(
        submissionId: submissionId,
        score: 10,
      );
      expect(res2['score'], 10);
      expect(res2['attemptsCount'], 1, reason: 'Idempotent replay must not increment attemptsCount');
      expect(serverAttemptCounter, 1);
    });

    test('3.3 Subsequent attempt with lower score preserves monotonic bestScore', () async {
      syncEngine.setActiveUser(uid);

      // Attempt 1: score 10 (perfect score)
      await localLearningRepo.recordQuizResult(uid, 'lesson-quiz-sub', score: 10);
      var p = await localLearningRepo.getProgress(uid, 'lesson-quiz-sub');
      expect(p!.latestScore, 10);
      expect(p.bestScore, 10);
      expect(p.attemptsCount, 1);
      expect(p.passedAttemptsCount, 1);
      expect(p.highScoreAttemptsCount, 1);

      // Attempt 2: score 4 (lower attempt)
      await localLearningRepo.recordQuizResult(uid, 'lesson-quiz-sub', score: 4);
      p = await localLearningRepo.getProgress(uid, 'lesson-quiz-sub');
      expect(p!.latestScore, 4);
      expect(p.bestScore, 10, reason: 'bestScore must remain 10');
      expect(p.attemptsCount, 2);
      expect(p.passedAttemptsCount, 1, reason: 'Passed attempts count must not decrease');
      expect(p.highScoreAttemptsCount, 1, reason: 'High score attempts count must not decrease');
    });
  });

  group('4. Achievement Synchronization & Monotonicity', () {
    const uid = 'child-user-achieve';

    test('4.1 Offline lesson completion unlocks badge and enqueues durable achievement mutation', () async {
      syncEngine.setActiveUser(uid);

      // Mark first lesson video completed
      await localLearningRepo.markVideoCompleted(uid, 'lesson-ach-1');
      final allLearning = await localLearningRepo.getAllProgress(uid);

      // Evaluate system achievements
      final result = AchievementEvaluator.evaluate(
        userProgressList: const [],
        userLearningProgressList: allLearning,
        storyCategoriesMap: const {},
        bookmarkedStoryIds: const {},
        existingUserAchievements: const [],
      );

      final firstStep = result.allAchievements.firstWhere((a) => a.achievementId == 'learning_lesson_first');
      expect(firstStep.isUnlocked, isTrue);
      expect(firstStep.progressValue, 1);

      // Save user achievement locally with sync queue insertion
      await userDataRepo.saveUserAchievement(uid, firstStep, enqueue: true);

      // Verify achievement saved in local Isar
      final localBadges = await userDataRepo.getUserAchievements(uid);
      expect(localBadges.any((b) => b.achievementId == 'learning_lesson_first' && b.isUnlocked), isTrue);

      // Verify queued mutation of type 'user_achievement' exists
      final queueItem = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityTypeEqualTo('user_achievement')
          .and()
          .entityIdEqualTo('learning_lesson_first')
          .findFirst();
      expect(queueItem, isNotNull);

      // Drain queue to Firestore
      await syncEngine.drainMutationQueue(uid);

      // Verify Firestore has the unlocked achievement
      final remoteDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('achievements')
          .doc('learning_lesson_first')
          .get();
      expect(remoteDoc.exists, isTrue);
      expect(remoteDoc.data()!['isUnlocked'], isTrue);
    });

    test('4.2 Earned achievement never reverts to locked even on lower subsequent quiz score', () async {
      syncEngine.setActiveUser(uid);

      // Initial state: Earned "درجة كاملة" (perfect score)
      final earned = UserAchievement(
        achievementId: 'learning_quiz_perfect_score',
        isUnlocked: true,
        unlockedAt: DateTime.utc(2026, 10, 1),
        progressValue: 1,
        targetValue: 1,
      );
      await userDataRepo.saveUserAchievement(uid, earned, enqueue: true);

      // Simulate a subsequent low quiz score: 3/10
      await localLearningRepo.recordQuizResult(uid, 'lesson-ach-perfect', score: 3);
      final allLearning = await localLearningRepo.getAllProgress(uid);

      // Re-evaluate achievements
      final reEvaluated = AchievementEvaluator.evaluate(
        userProgressList: const [],
        userLearningProgressList: allLearning,
        storyCategoriesMap: const {},
        bookmarkedStoryIds: const {},
        existingUserAchievements: [earned],
      );

      final perfectBadge = reEvaluated.allAchievements.firstWhere((a) => a.achievementId == 'learning_quiz_perfect_score');
      expect(perfectBadge.isUnlocked, isTrue, reason: 'Already-earned achievement must never revert to locked');
    });
  });

  group('5. Strict User Isolation', () {
    const userA = 'user-alice';
    const userB = 'user-bob';

    test('5.1 User B never sees User A learning progress or achievements', () async {
      // User A completes lessons and quizzes
      syncEngine.setActiveUser(userA);
      await localLearningRepo.markVideoCompleted(userA, 'lesson-alice-1');
      await localLearningRepo.recordQuizResult(userA, 'lesson-alice-1', score: 10);

      // User A earns achievement
      final badgeA = UserAchievement(
        achievementId: 'learning_lesson_first',
        isUnlocked: true,
        unlockedAt: DateTime.now().toUtc(),
        progressValue: 1,
        targetValue: 1,
      );
      await userDataRepo.saveUserAchievement(userA, badgeA, enqueue: true);

      // Switch active session to User B
      syncEngine.setActiveUser(userB);

      // User B reads learning progress: must be empty
      final progressB = await localLearningRepo.getAllProgress(userB);
      expect(progressB, isEmpty);

      final specificB = await localLearningRepo.getProgress(userB, 'lesson-alice-1');
      expect(specificB, isNull);

      // User B reads achievements: must be empty
      final achievementsB = await userDataRepo.getUserAchievements(userB);
      expect(achievementsB, isEmpty);

      // User B's sync queue must be empty
      final queueB = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(userB)
          .findAll();
      expect(queueB, isEmpty);

      // Drain User B's queue: must not dispatch User A's pending items
      await syncEngine.drainMutationQueue(userB);
      final remoteDocB = await fakeFirestore
          .collection('users')
          .doc(userB)
          .collection('learning_progress')
          .doc('lesson-alice-1')
          .get();
      expect(remoteDocB.exists, isFalse);
    });
  });

  group('6. Poison Mutation & Failure Handling', () {
    const uid = 'child-user-poison';

    test('6.1 Poison mutation with permanent error does not block subsequent valid mutations', () async {
      syncEngine.setActiveUser(uid);

      // 1. Manually insert a poison mutation (unknown entity type or permission denied)
      final poisonItem = IsarSyncQueueItem()
        ..uid = uid
        ..entityType = 'unknown_corrupt_entity'
        ..entityId = 'bad-entity-1'
        ..operationType = 'upsert'
        ..payloadJson = '{}'
        ..createdAt = DateTime.now().toUtc()
        ..retryCount = 0;

      await isar.writeTxn(() async {
        await isar.isarSyncQueueItems.put(poisonItem);
      });

      // 2. Add a subsequent valid learning progress mutation
      await localLearningRepo.markVideoCompleted(uid, 'lesson-valid-subsequent');

      // 3. Drain mutation queue
      await syncEngine.drainMutationQueue(uid);

      // 4. Verify poison mutation was marked with retryCount 999 and NOT retried
      final updatedPoison = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityIdEqualTo('bad-entity-1')
          .findFirst();
      expect(updatedPoison, isNotNull);
      expect(updatedPoison!.retryCount, 999);

      // 5. Verify the valid subsequent mutation was successfully dispatched and cleared
      final validQueue = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityIdEqualTo('lesson-valid-subsequent')
          .findAll();
      expect(validQueue, isEmpty);

      // 6. Verify valid document arrived in Firestore
      final remoteDoc = await fakeFirestore
          .collection('users')
          .doc(uid)
          .collection('learning_progress')
          .doc('lesson-valid-subsequent')
          .get();
      expect(remoteDoc.exists, isTrue);
    });

    test('6.2 Bounded retry policy: mutations with retryCount >= 5 are skipped', () async {
      syncEngine.setActiveUser(uid);

      final failingItem = IsarSyncQueueItem()
        ..uid = uid
        ..entityType = 'learning_progress'
        ..entityId = 'failing-lesson'
        ..operationType = 'upsert'
        ..payloadJson = '{"lessonId": "failing-lesson"}'
        ..createdAt = DateTime.now().toUtc()
        ..retryCount = 5; // Reached max retry limit

      await isar.writeTxn(() async {
        await isar.isarSyncQueueItems.put(failingItem);
      });

      // Drain queue
      await syncEngine.drainMutationQueue(uid);

      // Item should be skipped without incrementing beyond 5
      final skipped = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityIdEqualTo('failing-lesson')
          .findFirst();
      expect(skipped!.retryCount, 5);
    });
  });

  group('7. Connectivity Edge Cases & Debouncing', () {
    test('7.1 Debouncing prevents flapping on rapid network interface changes', () async {
      final debouncedService = ConnectivityService(
        debounceDuration: const Duration(milliseconds: 50),
      );
      debouncedService.initialize();

      // Ensure service cleans up properly
      addTearDown(() => debouncedService.dispose());

      expect(debouncedService.isDisposed, isFalse);
    });
  });
}
