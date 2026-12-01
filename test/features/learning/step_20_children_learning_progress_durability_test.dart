import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';

import 'package:siyar_al_sahaba/core/database/isar/isar_sync_metadata.dart';
import 'package:siyar_al_sahaba/core/database/isar/isar_sync_queue_item.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';
import 'package:siyar_al_sahaba/core/sync/sync_engine.dart';
import 'package:siyar_al_sahaba/features/achievements/data/isar/isar_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_evaluator.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/isar/isar_user_bookmark.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/isar_category.dart';
import 'package:siyar_al_sahaba/features/categories/data/isar/local_category_repository.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/isar_content_models.dart';
import 'package:siyar_al_sahaba/features/content/data/isar/local_content_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/firestore_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/isar_user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/local_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/data/offline_first_learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_submission_result.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/controllers/quiz_session_controller.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/isar_user_progress.dart';
import 'package:siyar_al_sahaba/features/progress/data/isar/local_user_data_repository.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/isar_story.dart';
import 'package:siyar_al_sahaba/features/stories/data/isar/local_story_repository.dart';

class _MockAuthRepo implements AuthRepository {
  AppUser? _current;
  final Stream<AppUser?> _authStream;

  _MockAuthRepo({AppUser? initialUser, Stream<AppUser?>? stream})
      : _current = initialUser,
        _authStream = stream ?? Stream.value(initialUser);

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> get authStateChanges => _authStream;

  @override
  Future<AppUser> signInAnonymously() async {
    _current = AppUser(
      uid: _current?.uid ?? 'anon_user_123',
      email: null,
      displayName: 'زائر',
      isAnonymous: true,
      createdAt: DateTime.now(),
    );
    return _current!;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({required String email, required String password}) async =>
      throw UnimplementedError();

  @override
  Future<AppUser> signUpWithEmailAndPassword({required String email, required String password, String? displayName}) async =>
      throw UnimplementedError();

  @override
  Future<AppUser> signInWithGoogle() async => throw UnimplementedError();

  @override
  Future<AppUser> linkWithEmailAndPassword({required String email, required String password}) async =>
      throw UnimplementedError();

  @override
  Future<AppUser> linkWithGoogle() async => throw UnimplementedError();

  @override
  Future<void> sendPasswordResetEmail(String email) async => throw UnimplementedError();

  @override
  Future<void> signOut() async {
    _current = null;
  }

  @override
  Future<AppUser?> refreshUser() async => _current;

  @override
  Future<void> deleteAccount() async {
    _current = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Isar isar;
  late String dbName;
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

  final sampleQuestions = [
    QuizQuestion(
      id: 'q1',
      quizId: 'quiz_1',
      questionText: 'ما أول معركة في الإسلام؟',
      choices: ['بدر', 'أحد', 'الخندق', 'مؤتة'],
      explanation: 'غزوة بدر الكبرى كانت أول معركة فاصلة.',
    ),
  ];

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('step20_durability_test_');
    dbName = 'step20_db_${DateTime.now().microsecondsSinceEpoch}';
    await Isar.initializeIsarCore(download: true);
    isar = await Isar.open(
      isarSchemas,
      directory: tempDir.path,
      name: dbName,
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
    if (isar.isOpen) {
      await isar.close(deleteFromDisk: true);
    }
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {
        // On Windows, background file handles from closed Isar DB may take a moment to release
      }
    }
  });

  group('STEP 20 — 13 REGRESSION TESTS: Durable Children Learning Progress & Quiz Gate', () {
    // TEST 1: Complete lesson -> local persistence -> read again -> completed == true
    test('TEST 1: Complete lesson -> local persistence -> read again -> completed == true', () async {
      const uid = 'user_test_1';
      const lessonId = 'lesson_101';

      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      final progress = await offlineFirstLearningRepo.getProgress(uid, lessonId);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);
      expect(progress.videoCompletedAt, isNotNull);

      // Verify direct Isar record
      final isarRecord = await isar.isarUserLearningProgress
          .filter()
          .uidEqualTo(uid)
          .and()
          .lessonIdEqualTo(lessonId)
          .findFirst();
      expect(isarRecord, isNotNull);
      expect(isarRecord!.isVideoCompleted, isTrue);
    });

    // TEST 2: Complete lesson -> simulate app restart -> hydrate state -> completed == true
    test('TEST 2: Complete lesson -> simulate app restart -> hydrate state -> completed == true', () async {
      const uid = 'user_test_2';
      const lessonId = 'lesson_102';

      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      // Simulate app restart: close Isar and reopen from same directory
      await isar.close();

      final restoredIsar = await Isar.open(
        isarSchemas,
        directory: tempDir.path,
        name: dbName,
      );
      isar = restoredIsar;

      final restoredLocalRepo = LocalLearningProgressRepository(isar: restoredIsar);
      final restoredRepo = OfflineFirstLearningProgressRepository(
        localRepo: restoredLocalRepo,
        remoteRepo: firestoreLearningRepo,
      );

      final progress = await restoredRepo.getProgress(uid, lessonId);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);
      restoredLocalRepo.dispose();
    });

    // TEST 3: Complete lesson -> quiz becomes available
    test('TEST 3: Complete lesson -> quiz becomes available', () async {
      const uid = 'user_test_3';
      const lessonId = 'lesson_103';

      final user = AppUser(uid: uid, isAnonymous: false);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_MockAuthRepo(initialUser: user)),
          learningProgressRepositoryProvider.overrideWithValue(offlineFirstLearningRepo),
        ],
      );
      addTearDown(container.dispose);

      // Initially no progress -> not completed
      var progress = await offlineFirstLearningRepo.getProgress(uid, lessonId);
      expect(progress?.isVideoCompleted != true, isTrue);

      // Complete lesson via controller
      await container.read(learningProgressControllerProvider).markLessonVideoCompleted(lessonId);

      // Re-read progress
      progress = await offlineFirstLearningRepo.getProgress(uid, lessonId);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);
    });

    // TEST 4: Complete lesson -> submit quiz -> submission is accepted
    test('TEST 4: Complete lesson -> submit quiz -> submission is accepted', () async {
      const uid = 'user_test_4';
      const lessonId = 'lesson_104';
      const quizId = 'quiz_104';

      final user = AppUser(uid: uid, isAnonymous: false);
      bool handlerCalled = false;

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_MockAuthRepo(initialUser: user)),
          learningProgressRepositoryProvider.overrideWithValue(offlineFirstLearningRepo),
          quizSubmissionHandlerProvider.overrideWithValue(({
            required String quizId,
            required String lessonId,
            required Map<String, int> answers,
            String? submissionId,
          }) async {
            handlerCalled = true;
            return const QuizSubmissionResult(
              score: 10,
              totalQuestions: 1,
              percentage: 100,
              isPassed: true,
              bestScore: 10,
              attemptsCount: 1,
              results: [],
            );
          }),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(quizSessionProvider, (prev, next) {});
      addTearDown(sub.close);

      // Mark lesson video completed
      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      final notifier = container.read(quizSessionProvider.notifier);
      notifier.startQuiz();
      notifier.selectAnswer('q1', 0); // answer question

      final success = await notifier.submitQuiz(
        lessonId: lessonId,
        quizId: quizId,
        questions: sampleQuestions,
      );

      expect(success, isTrue);
      expect(handlerCalled, isTrue);
      expect(container.read(quizSessionProvider).errorMessage, isNull);
      expect(container.read(quizSessionProvider).isCompleted, isTrue);
    });

    // TEST 5: Incomplete lesson -> quiz submission is rejected
    test('TEST 5: Incomplete lesson -> quiz submission is rejected', () async {
      const uid = 'user_test_5';
      const lessonId = 'lesson_105';
      const quizId = 'quiz_105';

      final user = AppUser(uid: uid, isAnonymous: false);
      bool handlerCalled = false;

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_MockAuthRepo(initialUser: user)),
          learningProgressRepositoryProvider.overrideWithValue(offlineFirstLearningRepo),
          quizSubmissionHandlerProvider.overrideWithValue(({
            required String quizId,
            required String lessonId,
            required Map<String, int> answers,
            String? submissionId,
          }) async {
            handlerCalled = true;
            return const QuizSubmissionResult(
              score: 0,
              totalQuestions: 1,
              percentage: 0,
              isPassed: false,
              bestScore: 0,
              attemptsCount: 0,
              results: [],
            );
          }),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(quizSessionProvider, (prev, next) {});
      addTearDown(sub.close);

      // DO NOT complete the lesson video!
      final notifier = container.read(quizSessionProvider.notifier);
      notifier.startQuiz();
      notifier.selectAnswer('q1', 0);

      final success = await notifier.submitQuiz(
        lessonId: lessonId,
        quizId: quizId,
        questions: sampleQuestions,
      );

      expect(success, isFalse);
      expect(handlerCalled, isFalse); // Cloud Function must not even be called
      expect(
        container.read(quizSessionProvider).errorMessage,
        equals('يجب إكمال مشاهدة الدرس أولاً قبل تقديم الاختبار.'),
      );
    });

    // TEST 6: Complete lesson -> restart -> quiz submission remains allowed
    test('TEST 6: Complete lesson -> restart -> quiz submission remains allowed', () async {
      const uid = 'user_test_6';
      const lessonId = 'lesson_106';
      const quizId = 'quiz_106';

      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      // Simulate restart
      await isar.close();
      final restoredIsar = await Isar.open(
        isarSchemas,
        directory: tempDir.path,
        name: dbName,
      );
      isar = restoredIsar;

      final restoredLocalRepo = LocalLearningProgressRepository(isar: restoredIsar);
      final restoredRepo = OfflineFirstLearningProgressRepository(
        localRepo: restoredLocalRepo,
        remoteRepo: firestoreLearningRepo,
      );

      final user = AppUser(uid: uid, isAnonymous: false);
      bool handlerCalled = false;

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_MockAuthRepo(initialUser: user)),
          learningProgressRepositoryProvider.overrideWithValue(restoredRepo),
          quizSubmissionHandlerProvider.overrideWithValue(({
            required String quizId,
            required String lessonId,
            required Map<String, int> answers,
            String? submissionId,
          }) async {
            handlerCalled = true;
            return const QuizSubmissionResult(
              score: 10,
              totalQuestions: 1,
              percentage: 100,
              isPassed: true,
              bestScore: 10,
              attemptsCount: 1,
              results: [],
            );
          }),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(restoredLocalRepo.dispose);
      final sub = container.listen(quizSessionProvider, (prev, next) {});
      addTearDown(sub.close);

      final notifier = container.read(quizSessionProvider.notifier);
      notifier.startQuiz();
      notifier.selectAnswer('q1', 0);

      final success = await notifier.submitQuiz(
        lessonId: lessonId,
        quizId: quizId,
        questions: sampleQuestions,
      );

      expect(success, isTrue);
      expect(handlerCalled, isTrue);
      expect(container.read(quizSessionProvider).errorMessage, isNull);
    });

    // TEST 7: Complete lesson -> achievement progress updates
    test('TEST 7: Complete lesson -> achievement progress updates', () async {
      const uid = 'user_test_7';
      const lessonId = 'lesson_107';

      // Initially 0 lessons
      var allProgress = await offlineFirstLearningRepo.getAllProgress(uid);
      var evalResult = AchievementEvaluator.evaluate(
        userProgressList: [],
        userLearningProgressList: allProgress,
        storyCategoriesMap: {},
        bookmarkedStoryIds: {},
        existingUserAchievements: [],
        catalog: SystemAchievements.all,
      );

      final firstLessonAchBefore = evalResult.allAchievements
          .firstWhere((a) => a.achievementId == 'learning_lesson_first');
      expect(firstLessonAchBefore.progressValue, equals(0));

      // Complete 1 lesson
      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      allProgress = await offlineFirstLearningRepo.getAllProgress(uid);
      evalResult = AchievementEvaluator.evaluate(
        userProgressList: [],
        userLearningProgressList: allProgress,
        storyCategoriesMap: {},
        bookmarkedStoryIds: {},
        existingUserAchievements: [],
        catalog: SystemAchievements.all,
      );

      final firstLessonAchAfter = evalResult.allAchievements
          .firstWhere((a) => a.achievementId == 'learning_lesson_first');
      expect(firstLessonAchAfter.progressValue, equals(1));
      expect(firstLessonAchAfter.isUnlocked, isTrue);

      final lessons3Ach = evalResult.allAchievements
          .firstWhere((a) => a.achievementId == 'learning_lessons_3');
      expect(lessons3Ach.progressValue, equals(1));
    });

    // TEST 8: Complete lesson -> restart -> achievement progress remains unchanged and correct
    test('TEST 8: Complete lesson -> restart -> achievement progress remains unchanged and correct', () async {
      const uid = 'user_test_8';
      const lessonId = 'lesson_108';

      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      // Simulate app restart
      await isar.close();
      final restoredIsar = await Isar.open(
        isarSchemas,
        directory: tempDir.path,
        name: dbName,
      );
      isar = restoredIsar;

      final restoredLocalRepo = LocalLearningProgressRepository(isar: restoredIsar);
      final restoredRepo = OfflineFirstLearningProgressRepository(
        localRepo: restoredLocalRepo,
        remoteRepo: firestoreLearningRepo,
      );

      final allProgress = await restoredRepo.getAllProgress(uid);
      final evalResult = AchievementEvaluator.evaluate(
        userProgressList: [],
        userLearningProgressList: allProgress,
        storyCategoriesMap: {},
        bookmarkedStoryIds: {},
        existingUserAchievements: [],
        catalog: SystemAchievements.all,
      );

      final lessons3Ach = evalResult.allAchievements
          .firstWhere((a) => a.achievementId == 'learning_lessons_3');
      expect(lessons3Ach.progressValue, equals(1)); // Still 1/3, not 0/3!
      restoredLocalRepo.dispose();
    });

    // TEST 9: Complete same lesson multiple times -> no duplicate completion -> no double achievement progress
    test('TEST 9: Complete same lesson multiple times -> no duplicate completion -> no double achievement progress', () async {
      const uid = 'user_test_9';
      const lessonId = 'lesson_109';

      // Complete 3 times
      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);
      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);
      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      final allProgress = await offlineFirstLearningRepo.getAllProgress(uid);
      expect(allProgress.length, equals(1)); // Only 1 record

      final evalResult = AchievementEvaluator.evaluate(
        userProgressList: [],
        userLearningProgressList: allProgress,
        storyCategoriesMap: {},
        bookmarkedStoryIds: {},
        existingUserAchievements: [],
        catalog: SystemAchievements.all,
      );

      final lessons3Ach = evalResult.allAchievements
          .firstWhere((a) => a.achievementId == 'learning_lessons_3');
      expect(lessons3Ach.progressValue, equals(1)); // Exactly 1, NOT 3!
    });

    // TEST 10: Offline completion -> local state persists -> sync queue contains mutation -> simulated restart retains completion
    test('TEST 10: Offline completion -> local state persists -> sync queue contains mutation -> simulated restart retains completion', () async {
      const uid = 'user_test_10';
      const lessonId = 'lesson_110';

      // Save locally only (enqueue: true)
      final prog = UserLearningProgress(
        userId: uid,
        lessonId: lessonId,
        isVideoCompleted: true,
        videoCompletedAt: DateTime.now().toUtc(),
      );
      await localLearningRepo.saveProgress(uid, prog, enqueue: true);

      // Verify queue item exists
      final queueItems = await isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityTypeEqualTo('learning_progress')
          .and()
          .entityIdEqualTo(lessonId)
          .findAll();
      expect(queueItems.length, equals(1));

      // Simulate app restart
      await isar.close();
      final restoredIsar = await Isar.open(
        isarSchemas,
        directory: tempDir.path,
        name: dbName,
      );
      isar = restoredIsar;

      final restoredLocalRepo = LocalLearningProgressRepository(isar: restoredIsar);
      final restoredProg = await restoredLocalRepo.getProgress(uid, lessonId);
      expect(restoredProg, isNotNull);
      expect(restoredProg!.isVideoCompleted, isTrue);

      final restoredQueue = await restoredIsar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityTypeEqualTo('learning_progress')
          .and()
          .entityIdEqualTo(lessonId)
          .findAll();
      expect(restoredQueue.length, equals(1));
      restoredLocalRepo.dispose();
    });

    // TEST 11: Anonymous user completion survives restart/session restoration
    test('TEST 11: Anonymous user completion survives restart/session restoration', () async {
      const anonUid = 'anon_user_step20';
      const lessonId = 'lesson_111';

      final anonUser = AppUser(
        uid: anonUid,
        displayName: 'زائر',
        isAnonymous: true,
      );
      final mockAuth = _MockAuthRepo(initialUser: anonUser);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          learningProgressRepositoryProvider.overrideWithValue(offlineFirstLearningRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(learningProgressControllerProvider).markLessonVideoCompleted(lessonId);

      // Verify completion under anonUid
      final progress = await offlineFirstLearningRepo.getProgress(anonUid, lessonId);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);

      // Simulate app restart with same anonymous session restored
      await isar.close();
      final restoredIsar = await Isar.open(
        isarSchemas,
        directory: tempDir.path,
        name: dbName,
      );
      isar = restoredIsar;

      final restoredLocalRepo = LocalLearningProgressRepository(isar: restoredIsar);
      final restoredRepo = OfflineFirstLearningProgressRepository(
        localRepo: restoredLocalRepo,
        remoteRepo: firestoreLearningRepo,
      );

      final restoredProgress = await restoredRepo.getProgress(anonUid, lessonId);
      expect(restoredProgress, isNotNull);
      expect(restoredProgress!.isVideoCompleted, isTrue);
      restoredLocalRepo.dispose();
    });

    // TEST 12: Authenticated user completion survives restart
    test('TEST 12: Authenticated user completion survives restart', () async {
      const authUid = 'auth_user_step20';
      const lessonId = 'lesson_112';

      final authUser = AppUser(
        uid: authUid,
        email: 'child@example.com',
        displayName: 'أحمد',
        isAnonymous: false,
      );
      final mockAuth = _MockAuthRepo(initialUser: authUser);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          learningProgressRepositoryProvider.overrideWithValue(offlineFirstLearningRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(learningProgressControllerProvider).markLessonVideoCompleted(lessonId);

      final progress = await offlineFirstLearningRepo.getProgress(authUid, lessonId);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);

      // Simulate app restart
      await isar.close();
      final restoredIsar = await Isar.open(
        isarSchemas,
        directory: tempDir.path,
        name: dbName,
      );
      isar = restoredIsar;

      final restoredLocalRepo = LocalLearningProgressRepository(isar: restoredIsar);
      final restoredRepo = OfflineFirstLearningProgressRepository(
        localRepo: restoredLocalRepo,
        remoteRepo: firestoreLearningRepo,
      );

      final restoredProgress = await restoredRepo.getProgress(authUid, lessonId);
      expect(restoredProgress, isNotNull);
      expect(restoredProgress!.isVideoCompleted, isTrue);
      restoredLocalRepo.dispose();
    });

    // TEST 13: Stale quiz provider state -> submission re-resolves canonical completion -> valid completed lesson is accepted
    test('TEST 13: Stale quiz provider state -> submission re-resolves canonical completion -> valid completed lesson is accepted', () async {
      const uid = 'user_test_13';
      const lessonId = 'lesson_113';
      const quizId = 'quiz_113';

      final user = AppUser(uid: uid, isAnonymous: false);
      bool handlerCalled = false;

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_MockAuthRepo(initialUser: user)),
          learningProgressRepositoryProvider.overrideWithValue(offlineFirstLearningRepo),
          quizSubmissionHandlerProvider.overrideWithValue(({
            required String quizId,
            required String lessonId,
            required Map<String, int> answers,
            String? submissionId,
          }) async {
            handlerCalled = true;
            return const QuizSubmissionResult(
              score: 10,
              totalQuestions: 1,
              percentage: 100,
              isPassed: true,
              bestScore: 10,
              attemptsCount: 1,
              results: [],
            );
          }),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(quizSessionProvider, (prev, next) {});
      addTearDown(sub.close);

      // Quiz session starts BEFORE video completion is recorded in memory
      final notifier = container.read(quizSessionProvider.notifier);
      notifier.startQuiz();
      notifier.selectAnswer('q1', 0);

      // Now video completion happens concurrently or slightly after
      await offlineFirstLearningRepo.markVideoCompleted(uid, lessonId);

      // When submitQuiz is triggered, it re-resolves canonical completion from repository
      final success = await notifier.submitQuiz(
        lessonId: lessonId,
        quizId: quizId,
        questions: sampleQuestions,
      );

      expect(success, isTrue);
      expect(handlerCalled, isTrue);
      expect(container.read(quizSessionProvider).errorMessage, isNull);
    });
  });
}
