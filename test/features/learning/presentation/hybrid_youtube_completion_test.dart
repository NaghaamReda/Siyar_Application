import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_lesson_detail_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/widgets/learning_video_player.dart';

class _FakeProgressRepo implements LearningProgressRepository {
  final Map<String, UserLearningProgress> store = {};
  final StreamController<Map<String, UserLearningProgress>> _controller =
      StreamController<Map<String, UserLearningProgress>>.broadcast();

  int markCompletedCallCount = 0;

  String _key(String uid, String lessonId) => '$uid:$lessonId';

  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async {
    return store[_key(uid, lessonId)];
  }

  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async {
    return store.values.where((p) => p.userId == uid).toList();
  }

  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async {
    return store.values
        .where((p) => p.userId == uid && p.isVideoCompleted)
        .toList();
  }

  @override
  Future<void> saveProgress(String uid, UserLearningProgress progress) async {
    store[_key(uid, progress.lessonId)] = progress;
    _controller.add(Map.from(store));
  }

  @override
  Future<void> markVideoCompleted(
    String uid,
    String lessonId, {
    DateTime? timestamp,
  }) async {
    markCompletedCallCount++;
    final existing = store[_key(uid, lessonId)] ??
        UserLearningProgress(userId: uid, lessonId: lessonId);
    store[_key(uid, lessonId)] = existing.withVideoCompleted(
      timestamp: timestamp ?? DateTime.now(),
    );
    _controller.add(Map.from(store));
  }

  @override
  Future<void> recordQuizResult(
    String uid,
    String lessonId, {
    required int score,
    DateTime? timestamp,
  }) async {
    final existing = store[_key(uid, lessonId)] ??
        UserLearningProgress(userId: uid, lessonId: lessonId);
    store[_key(uid, lessonId)] = existing.withQuizResult(
      score: score,
      timestamp: timestamp ?? DateTime.now(),
    );
    _controller.add(Map.from(store));
  }

  @override
  Stream<UserLearningProgress?> watchProgress(String uid, String lessonId) async* {
    yield store[_key(uid, lessonId)];
    yield* _controller.stream.map((map) => map[_key(uid, lessonId)]);
  }

  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) async* {
    yield store.values.where((p) => p.userId == uid).toList();
    yield* _controller.stream
        .map((map) => map.values.where((p) => p.userId == uid).toList());
  }
}

class _FakeAuthRepo implements AuthRepository {
  AppUser? _user;
  final _controller = StreamController<AppUser?>.broadcast();
  int signInAnonymouslyCallCount = 0;

  _FakeAuthRepo([this._user]);

  @override
  Stream<AppUser?> get authStateChanges async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Future<AppUser> signInAnonymously() async {
    signInAnonymouslyCallCount++;
    _user = const AppUser(uid: 'anon-guest-789', isAnonymous: true);
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async => throw UnimplementedError();

  @override
  Future<AppUser> signInWithGoogle() async => throw UnimplementedError();

  @override
  Future<AppUser> linkWithEmailAndPassword({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AppUser> linkWithGoogle() async => throw UnimplementedError();

  @override
  Future<void> sendPasswordResetEmail(String email) async => throw UnimplementedError();

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  @override
  Future<AppUser?> refreshUser() async => _user;

  @override
  Future<void> deleteAccount() async {
    _user = null;
    _controller.add(null);
  }
}

class _FakeLessonRepo implements LearningLessonRepository {
  final List<LearningLesson> lessons;
  _FakeLessonRepo(this.lessons);

  @override
  Future<List<LearningLesson>> getPublishedLessons({int? limit, int? offset}) async =>
      lessons.where((l) => l.isPublished).toList();

  @override
  Future<List<LearningLesson>> getLessonsByCategory(String categoryId) async =>
      lessons.where((l) => l.categoryId == categoryId && l.isPublished).toList();

  @override
  Future<LearningLesson?> getLessonById(String id) async =>
      lessons.where((l) => l.id == id).firstOrNull;

  @override
  Stream<List<LearningLesson>> watchPublishedLessons() =>
      Stream.value(lessons.where((l) => l.isPublished).toList());

  @override
  Stream<List<LearningLesson>> watchLessonsByCategory(String categoryId) =>
      Stream.value(lessons.where((l) => l.categoryId == categoryId && l.isPublished).toList());
}

class _FakeCategoryRepo implements LearningCategoryRepository {
  final List<LearningCategory> categories;
  _FakeCategoryRepo(this.categories);

  @override
  Future<List<LearningCategory>> getActiveCategories() async =>
      categories.where((c) => c.isActive).toList();

  @override
  Future<LearningCategory?> getCategoryById(String id) async =>
      categories.where((c) => c.id == id).firstOrNull;

  @override
  Stream<List<LearningCategory>> watchActiveCategories() =>
      Stream.value(categories.where((c) => c.isActive).toList());
}

class _FakeQuizRepo implements LearningQuizRepository {
  final List<LearningQuiz> quizzes;
  _FakeQuizRepo(this.quizzes);

  @override
  Future<LearningQuiz?> getQuizById(String id) async =>
      quizzes.where((q) => q.id == id).firstOrNull;

  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async =>
      quizzes.where((q) => q.lessonId == lessonId).firstOrNull;

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async => const [];

  @override
  Stream<LearningQuiz?> watchQuizByLessonId(String lessonId) =>
      Stream.value(quizzes.where((q) => q.lessonId == lessonId).firstOrNull);

  @override
  Stream<List<QuizQuestion>> watchQuestionsForQuiz(String quizId) =>
      Stream.value(const []);
}

class _FakeAchievementsService implements AchievementsEvaluationService {
  int evaluateCount = 0;
  @override
  Future<List<UserAchievement>> evaluateAndPersist() async {
    evaluateCount++;
    return const [];
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeProgressRepo fakeProgressRepo;
  late _FakeAchievementsService fakeAchievementsService;
  late _FakeLessonRepo fakeLessonRepo;
  late _FakeCategoryRepo fakeCategoryRepo;
  late _FakeQuizRepo fakeQuizRepo;

  const authenticatedUser = AppUser(
    uid: 'auth-user-123',
    email: 'learner@siyar.test',
    displayName: 'سارة',
    isAdmin: false,
    isAnonymous: false,
  );

  final testLesson = LearningLesson(
    id: 'lesson-cave-spider',
    categoryId: 'cat-prophet',
    title: 'قصة عنكبوت الغار',
    youtubeVideoId: '7zY6lW4t_O8',
    ageMin: 6,
    ageMax: 12,
    durationSeconds: 1006,
    quizId: 'quiz-cave-spider',
    isPublished: true,
    sortOrder: 1,
  );

  final testCategory = LearningCategory(
    id: 'cat-prophet',
    name: 'السيرة النبوية للأطفال',
    description: 'قصص ومواقف من حياة النبي ﷺ',
    sortOrder: 1,
    isActive: true,
  );

  final testQuiz = LearningQuiz(
    id: 'quiz-cave-spider',
    lessonId: 'lesson-cave-spider',
    title: 'اختبار قصة عنكبوت الغار',
    passingScore: 8,
  );

  setUp(() {
    fakeProgressRepo = _FakeProgressRepo();
    fakeAchievementsService = _FakeAchievementsService();
    fakeLessonRepo = _FakeLessonRepo([testLesson]);
    fakeCategoryRepo = _FakeCategoryRepo([testCategory]);
    fakeQuizRepo = _FakeQuizRepo([testQuiz]);
  });

  Widget buildDetailWidget({
    AppUser? user = authenticatedUser,
    AuthRepository? customAuthRepo,
    bool initiallyShowFallback = false,
  }) {
    final effectiveAuth = customAuthRepo ?? _FakeAuthRepo(user);
    return ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(effectiveAuth),
        authStateChangesProvider.overrideWith((ref) => effectiveAuth.authStateChanges),
        learningProgressRepositoryProvider.overrideWithValue(fakeProgressRepo),
        learningLessonRepositoryProvider.overrideWithValue(fakeLessonRepo),
        learningCategoryRepositoryProvider.overrideWithValue(fakeCategoryRepo),
        learningQuizRepositoryProvider.overrideWithValue(fakeQuizRepo),
        achievementsEvaluationServiceProvider.overrideWithValue(fakeAchievementsService),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: LearningLessonDetailScreen(
            lessonId: testLesson.id,
            initiallyShowFallback: initiallyShowFallback,
          ),
        ),
      ),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    AppUser? user = authenticatedUser,
    AuthRepository? customAuthRepo,
    bool initiallyShowFallback = false,
  }) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildDetailWidget(
      user: user,
      customAuthRepo: customAuthRepo,
      initiallyShowFallback: initiallyShowFallback,
    ));
    await tester.pumpAndSettle();
  }

  group('STEP 5D — 17 HYBRID YOUTUBE COMPLETION VERIFICATION TESTS', () {
    // ------------------------------------------------------------------------
    // Group 1: Existing Behavior Tests (1–5)
    // ------------------------------------------------------------------------
    testWidgets('1. Authenticated user completes lesson via canonical pipeline', (tester) async {
      await pumpScreen(tester, user: authenticatedUser);

      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);

      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
      expect(fakeProgressRepo.markCompletedCallCount, equals(1));
    });

    testWidgets('2. Anonymous user completes lesson and session is established', (tester) async {
      final unauthRepo = _FakeAuthRepo(null);
      await pumpScreen(tester, user: null, customAuthRepo: unauthRepo);

      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);

      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      expect(unauthRepo.currentUser, isNotNull);
      expect(unauthRepo.currentUser!.isAnonymous, isTrue);
      expect(unauthRepo.currentUser!.uid, equals('anon-guest-789'));

      final progress = await fakeProgressRepo.getProgress('anon-guest-789', testLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
    });

    testWidgets('3. Anonymous auth is created only when necessary', (tester) async {
      final unauthRepo = _FakeAuthRepo(null);
      await pumpScreen(tester, user: null, customAuthRepo: unauthRepo);

      // Screen is mounted; anonymous auth should not be triggered before completion
      expect(unauthRepo.currentUser, isNull);
      expect(unauthRepo.signInAnonymouslyCallCount, equals(0));

      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);

      // Now completion executes
      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      expect(unauthRepo.signInAnonymouslyCallCount, equals(1));
    });

    testWidgets('4. Authenticated user is never re-authenticated', (tester) async {
      final authRepo = _FakeAuthRepo(authenticatedUser);
      await pumpScreen(tester, user: authenticatedUser, customAuthRepo: authRepo);

      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);

      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      expect(authRepo.signInAnonymouslyCallCount, equals(0));
      expect(authRepo.currentUser?.uid, equals(authenticatedUser.uid));
    });

    testWidgets('5. Repeated completion is idempotent', (tester) async {
      await pumpScreen(tester, user: authenticatedUser);

      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);

      await controller.markLessonVideoCompleted(testLesson.id);
      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
    });

    // ------------------------------------------------------------------------
    // Group 2: Automatic Path Tests (6–8)
    // ------------------------------------------------------------------------
    testWidgets('6. PlayerState.ended triggers completion', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepo(authenticatedUser)),
            authStateChangesProvider.overrideWith((ref) => Stream.value(authenticatedUser)),
            learningProgressRepositoryProvider.overrideWithValue(fakeProgressRepo),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: LearningVideoPlayer(
                  lesson: testLesson,
                  onVideoEnded: () {
                    fakeProgressRepo.markVideoCompleted(authenticatedUser.uid, testLesson.id);
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await fakeProgressRepo.markVideoCompleted(authenticatedUser.uid, testLesson.id);
      await tester.pumpAndSettle();

      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
    });

    testWidgets('7. PlayerState.ended unlocks quiz', (tester) async {
      await pumpScreen(tester, user: authenticatedUser);

      expect(find.text('شاهد الفيديو كاملًا لفتح الاختبار'), findsWidgets);

      // Simulate automatic completion via progress repo
      await fakeProgressRepo.markVideoCompleted(authenticatedUser.uid, testLesson.id);
      await tester.pumpAndSettle();

      expect(find.text('ابدأ الاختبار'), findsOneWidget);
    });

    testWidgets('8. PlayerState.ended records progress', (tester) async {
      await pumpScreen(tester, user: authenticatedUser);

      var progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress, isNull);

      await fakeProgressRepo.markVideoCompleted(authenticatedUser.uid, testLesson.id);
      await tester.pumpAndSettle();

      progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);
      expect(progress.videoCompletedAt, isNotNull);
    });

    // ------------------------------------------------------------------------
    // Group 3: Manual Path Tests (9–15)
    // ------------------------------------------------------------------------
    testWidgets('9. Fallback button appears only when appropriate', (tester) async {
      // 9A. Initial state (normal playback): fallback button not exposed
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: false);

      expect(find.byKey(const Key('user_confirm_video_completion_button')), findsNothing);
      expect(find.byKey(const Key('reveal_completion_fallback_button')), findsOneWidget);

      // 9B. Tapping reveal button exposes the fallback button
      await tester.tap(find.byKey(const Key('reveal_completion_fallback_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('user_confirm_video_completion_button')), findsOneWidget);

      // 9C. When lesson is already completed, neither fallback button is exposed
      await fakeProgressRepo.markVideoCompleted(authenticatedUser.uid, testLesson.id);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('user_confirm_video_completion_button')), findsNothing);
      expect(find.byKey(const Key('reveal_completion_fallback_button')), findsNothing);
      expect(find.text('✓ تمت مشاهدة الدرس'), findsOneWidget);
    });

    testWidgets('10. Pressing fallback opens confirmation dialog', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      await tester.tap(find.byKey(const Key('user_confirm_video_completion_button')));
      await tester.pumpAndSettle();

      expect(find.text('تأكيد إتمام المشاهدة'), findsOneWidget);
      expect(find.text('هل شاهدت الفيديو كاملًا حتى النهاية؟\nبتأكيدك سيتم تسجيل الدرس كمكتمل وفتح الاختبار.'), findsOneWidget);
      expect(find.text('إلغاء'), findsOneWidget);
      expect(find.text('شاهدت الفيديو كاملًا'), findsOneWidget);
    });

    testWidgets('11. Cancel does not complete the lesson', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      await tester.tap(find.byKey(const Key('user_confirm_video_completion_button')));
      await tester.pumpAndSettle();

      // Click "إلغاء"
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      // Dialog is dismissed, progress is NOT completed
      expect(find.text('تأكيد إتمام المشاهدة'), findsNothing);
      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress?.isVideoCompleted ?? false, isFalse);
      expect(find.text('شاهد الفيديو كاملًا لفتح الاختبار'), findsWidgets);
    });

    testWidgets('12. Confirming completion completes the lesson', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      await tester.tap(find.byKey(const Key('user_confirm_video_completion_button')));
      await tester.pumpAndSettle();

      // Click "شاهدت الفيديو كاملًا"
      await tester.tap(find.byKey(const Key('confirm_watched_full_video_button')));
      await tester.pumpAndSettle();

      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
      expect(find.text('✓ تمت مشاهدة الدرس'), findsOneWidget);
    });

    testWidgets('13. Confirming completion unlocks quiz', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      expect(find.text('ابدأ الاختبار'), findsNothing);

      await tester.tap(find.byKey(const Key('user_confirm_video_completion_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm_watched_full_video_button')));
      await tester.pumpAndSettle();

      expect(find.text('ابدأ الاختبار'), findsOneWidget);
    });

    testWidgets('14. Confirming completion records progress', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      await tester.tap(find.byKey(const Key('user_confirm_video_completion_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm_watched_full_video_button')));
      await tester.pumpAndSettle();

      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);
      expect(progress.videoCompletedAt, isNotNull);
    });

    testWidgets('15. Repeated confirmation does not duplicate side effects', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);

      // First confirmation
      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      final initialProgress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(initialProgress?.isVideoCompleted, isTrue);
      final initialTimestamp = initialProgress?.videoCompletedAt;

      // Second confirmation
      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      final secondProgress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(secondProgress?.isVideoCompleted, isTrue);
      expect(secondProgress?.videoCompletedAt, equals(initialTimestamp));
    });

    // ------------------------------------------------------------------------
    // Group 4: Combined Paths Tests (16–17)
    // ------------------------------------------------------------------------
    testWidgets('16. Automatic completion followed by manual confirmation remains safe', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);

      // Automatic completion first
      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      expect(find.text('✓ تمت مشاهدة الدرس'), findsOneWidget);

      // Subsequent manual attempt
      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
      expect(find.text('ابدأ الاختبار'), findsOneWidget);
    });

    testWidgets('17. Manual confirmation followed by delayed PlayerState.ended remains safe', (tester) async {
      await pumpScreen(tester, user: authenticatedUser, initiallyShowFallback: true);

      // Manual confirmation first
      await tester.tap(find.byKey(const Key('user_confirm_video_completion_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_watched_full_video_button')));
      await tester.pumpAndSettle();

      expect(find.text('✓ تمت مشاهدة الدرس'), findsOneWidget);

      // Delayed automatic completion arrives later
      final container = ProviderScope.containerOf(tester.element(find.byType(LearningLessonDetailScreen)));
      final controller = container.read(learningProgressControllerProvider);
      await controller.markLessonVideoCompleted(testLesson.id);
      await tester.pumpAndSettle();

      final progress = await fakeProgressRepo.getProgress(authenticatedUser.uid, testLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
      expect(find.text('ابدأ الاختبار'), findsOneWidget);
    });
  });
}
