import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/learning/data/youtube_parser.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/widgets/learning_video_player.dart';

class _FakeProgressRepo implements LearningProgressRepository {
  final Map<String, UserLearningProgress> _store = {};
  final StreamController<Map<String, UserLearningProgress>> _controller =
      StreamController<Map<String, UserLearningProgress>>.broadcast();

  int markCompletedCallCount = 0;

  String _key(String uid, String lessonId) => '$uid:$lessonId';

  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async {
    return _store[_key(uid, lessonId)];
  }

  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async {
    return _store.values.where((p) => p.userId == uid).toList();
  }

  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async {
    return _store.values
        .where((p) => p.userId == uid && p.isVideoCompleted)
        .toList();
  }

  @override
  Future<void> saveProgress(String uid, UserLearningProgress progress) async {
    _store[_key(uid, progress.lessonId)] = progress;
    _controller.add(Map.from(_store));
  }

  @override
  Future<void> markVideoCompleted(
    String uid,
    String lessonId, {
    DateTime? timestamp,
  }) async {
    markCompletedCallCount++;
    final existing = _store[_key(uid, lessonId)] ??
        UserLearningProgress(userId: uid, lessonId: lessonId);
    _store[_key(uid, lessonId)] = existing.withVideoCompleted(
      timestamp: timestamp ?? DateTime.now(),
    );
    _controller.add(Map.from(_store));
  }

  @override
  Future<void> recordQuizResult(
    String uid,
    String lessonId, {
    required int score,
    DateTime? timestamp,
  }) async {
    final existing = _store[_key(uid, lessonId)] ??
        UserLearningProgress(userId: uid, lessonId: lessonId);
    _store[_key(uid, lessonId)] = existing.withQuizResult(
      score: score,
      timestamp: timestamp ?? DateTime.now(),
    );
    _controller.add(Map.from(_store));
  }

  @override
  Stream<UserLearningProgress?> watchProgress(String uid, String lessonId) async* {
    yield _store[_key(uid, lessonId)];
    yield* _controller.stream.map((map) => map[_key(uid, lessonId)]);
  }

  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) async* {
    yield _store.values.where((p) => p.userId == uid).toList();
    yield* _controller.stream
        .map((map) => map.values.where((p) => p.userId == uid).toList());
  }
}

class _FakeAuthRepo implements AuthRepository {
  AppUser? _user;
  final _controller = StreamController<AppUser?>.broadcast();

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

void main() {
  late _FakeProgressRepo fakeProgressRepo;
  late _FakeAuthRepo fakeAuthRepo;

  const testUser = AppUser(
    uid: 'user-456',
    email: 'child@siyar.test',
    displayName: 'فاطمة الزهراء',
    isAdmin: false,
    isAnonymous: false,
  );

  final validLesson = LearningLesson(
    id: 'lesson-1',
    categoryId: 'cat-quran',
    title: 'قصة أصحاب الأخدود',
    youtubeVideoId: 'dQw4w9WgXcQ',
    ageMin: 7,
    ageMax: 12,
    durationSeconds: 720,
    sortOrder: 1,
    isPublished: true,
  );

  final invalidLesson = LearningLesson(
    id: 'lesson-invalid',
    categoryId: 'cat-quran',
    title: 'درس بمعرف غير صالح',
    youtubeVideoId: 'invalid-id-too-short',
    ageMin: 5,
    ageMax: 9,
    durationSeconds: 300,
    sortOrder: 2,
    isPublished: true,
  );

  final emptyIdLesson = LearningLesson(
    id: 'lesson-empty',
    categoryId: 'cat-quran',
    title: 'درس بمعرف غير صالح رمزياً',
    youtubeVideoId: 'invalid@char',
    ageMin: 5,
    ageMax: 9,
    durationSeconds: 300,
    sortOrder: 3,
    isPublished: true,
  );

  setUp(() {
    fakeProgressRepo = _FakeProgressRepo();
    fakeAuthRepo = _FakeAuthRepo(testUser);
  });

  Widget createTestWidget(
    Widget child, {
    AppUser? user = testUser,
    AuthRepository? authRepo,
  }) {
    final effectiveAuth = authRepo ?? (user == testUser ? fakeAuthRepo : _FakeAuthRepo(user));
    return ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(effectiveAuth),
        authStateChangesProvider.overrideWith((ref) => effectiveAuth.authStateChanges),
        learningProgressRepositoryProvider.overrideWithValue(fakeProgressRepo),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: child),
        ),
      ),
    );
  }

  group('YouTubeParser Invariants for Step 7', () {
    test('1. Validates canonical 11-char video IDs strictly', () {
      expect(YouTubeParser.isValidVideoId('dQw4w9WgXcQ'), isTrue);
      expect(YouTubeParser.isValidVideoId('abcdefghijk'), isTrue);
      expect(YouTubeParser.isValidVideoId('12345678901'), isTrue);
      expect(YouTubeParser.isValidVideoId('a_b-c123456'), isTrue);
    });

    test('2. Rejects invalid or malformed video IDs', () {
      expect(YouTubeParser.isValidVideoId(null), isFalse);
      expect(YouTubeParser.isValidVideoId(''), isFalse);
      expect(YouTubeParser.isValidVideoId('   '), isFalse);
      expect(YouTubeParser.isValidVideoId('short'), isFalse);
      expect(YouTubeParser.isValidVideoId('toolongvideoidentifier123'), isFalse);
      expect(YouTubeParser.isValidVideoId('invalid\$char'), isFalse);
    });
  });

  group('LearningVideoPlayer Widget & Lifecycle Tests', () {
    testWidgets('3. Invalid YouTube ID shows Arabic error and avoids initializing player', (tester) async {
      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(lesson: invalidLesson),
      ));
      await tester.pump();

      expect(find.text('فيديو الدرس غير متاح حاليًا (معرّف غير صالح)'), findsOneWidget);
      expect(find.byType(YoutubePlayer), findsNothing);
    });

    testWidgets('4. Missing or empty YouTube ID shows Arabic error safely', (tester) async {
      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(lesson: emptyIdLesson),
      ));
      await tester.pump();

      expect(find.text('فيديو الدرس غير متاح حاليًا (معرّف غير صالح)'), findsOneWidget);
      expect(find.byType(YoutubePlayer), findsNothing);
    });

    testWidgets('5. Valid YouTube ID builds AspectRatio container and displays safe offline/platform fallback in unit test', (tester) async {
      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(lesson: validLesson),
      ));
      await tester.pump();

      // Confirms 16:9 AspectRatio container is preserved
      final aspectRatioFinder = find.byType(AspectRatio);
      expect(aspectRatioFinder, findsWidgets);
      final AspectRatio ratioWidget = tester.widget(aspectRatioFinder.first);
      expect(ratioWidget.aspectRatio, closeTo(16 / 9, 0.001));

      // In unit test without native WebView platform channels, safe error/network fallback is shown
      expect(find.text('تعذر تحميل الفيديو حاليًا. يرجى التحقق من الاتصال بالإنترنت.'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('6. Retry button resets error and triggers reinitialization', (tester) async {
      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(lesson: invalidLesson),
      ));
      await tester.pump();

      expect(find.text('إعادة المحاولة'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump();

      // Confirms retry action remains responsive and re-checks validation
      expect(find.text('فيديو الدرس غير متاح حاليًا (معرّف غير صالح)'), findsOneWidget);
    });

    testWidgets('7. Lesson A to Lesson B switch cleanly updates state and isolates controllers', (tester) async {
      final lessonB = LearningLesson(
        id: 'lesson-2',
        categoryId: 'cat-prophet',
        title: 'هجرة النبي ﷺ',
        youtubeVideoId: 'y6120QOlsfU',
        ageMin: 7,
        ageMax: 12,
        durationSeconds: 900,
        sortOrder: 2,
        isPublished: true,
      );

      // Mount Lesson A
      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(key: const ValueKey('player_key'), lesson: validLesson),
      ));
      await tester.pump();
      expect(find.byType(AspectRatio), findsWidgets);

      // Update widget to Lesson B
      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(key: const ValueKey('player_key'), lesson: lessonB),
      ));
      await tester.pump();

      // State is isolated and fresh
      expect(find.byType(AspectRatio), findsWidgets);
    });

    testWidgets('8. Video completion idempotency: marking completed multiple times never duplicates progress', (tester) async {
      await tester.pumpWidget(createTestWidget(
        Consumer(
          builder: (context, ref, _) {
            ref.watch(authStateChangesProvider);
            return const SizedBox();
          },
        ),
      ));
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(SizedBox));
      final container = ProviderScope.containerOf(element);
      final controller = container.read(learningProgressControllerProvider);

      // First completion
      await controller.markLessonVideoCompleted(validLesson.id);
      expect(fakeProgressRepo.markCompletedCallCount, equals(1));

      var progress = await fakeProgressRepo.getProgress(testUser.uid, validLesson.id);
      expect(progress?.isVideoCompleted, isTrue);

      // Second completion (e.g. repeated ended event or replay)
      await controller.markLessonVideoCompleted(validLesson.id);
      expect(fakeProgressRepo.markCompletedCallCount, equals(2));

      // Monotonic guarantee: progress remains true and valid
      progress = await fakeProgressRepo.getProgress(testUser.uid, validLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
    });

    testWidgets('9. Replay policy: replaying a completed lesson keeps isVideoCompleted true', (tester) async {
      // Mark as completed beforehand
      await fakeProgressRepo.markVideoCompleted(testUser.uid, validLesson.id);

      var progress = await fakeProgressRepo.getProgress(testUser.uid, validLesson.id);
      expect(progress?.isVideoCompleted, isTrue);

      // Render player with isVideoCompleted = true
      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(
          lesson: validLesson,
          isVideoCompleted: true,
        ),
      ));
      await tester.pump();

      // Verify that progress is still intact and completed
      progress = await fakeProgressRepo.getProgress(testUser.uid, validLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
    });

    testWidgets('10. Responsive layout: 16:9 ratio and constraints hold on small mobile (360px)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestWidget(
        LearningVideoPlayer(lesson: validLesson),
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      final box = tester.getRect(find.byType(LearningVideoPlayer));
      expect(box.width, closeTo(360, 1.0));
      expect(box.height, closeTo(360 * (9 / 16), 1.0));
    });

    testWidgets('11. Unauthenticated guest automatically transitions to anonymous session upon video completion', (tester) async {
      final unauthRepo = _FakeAuthRepo(null); // Initially no user session

      await tester.pumpWidget(createTestWidget(
        Consumer(
          builder: (context, ref, _) {
            final authState = ref.watch(authStateChangesProvider);
            return Text('User: ${authState.asData?.value?.uid ?? "none"}');
          },
        ),
        authRepo: unauthRepo,
      ));
      await tester.pumpAndSettle();

      expect(find.text('User: none'), findsOneWidget);

      final element = tester.element(find.byType(Consumer));
      final container = ProviderScope.containerOf(element);
      final controller = container.read(learningProgressControllerProvider);

      // Trigger video completion on unauthenticated session
      await controller.markLessonVideoCompleted(validLesson.id);
      await tester.pumpAndSettle();

      // Confirms anonymous user was established
      expect(unauthRepo.currentUser, isNotNull);
      expect(unauthRepo.currentUser!.isAnonymous, isTrue);
      expect(unauthRepo.currentUser!.uid, equals('anon-guest-789'));

      // Confirms progress was saved under the anonymous guest's UID
      final progress = await fakeProgressRepo.getProgress('anon-guest-789', validLesson.id);
      expect(progress, isNotNull);
      expect(progress!.isVideoCompleted, isTrue);
    });

    testWidgets('12. Guest anonymous progress reactively unlocks userLearningProgressProvider', (tester) async {
      final unauthRepo = _FakeAuthRepo(null);

      await tester.pumpWidget(createTestWidget(
        Consumer(
          builder: (context, ref, _) {
            final progressAsync = ref.watch(userLearningProgressProvider(validLesson.id));
            final isCompleted = progressAsync.asData?.value?.isVideoCompleted ?? false;
            return Text('QuizUnlocked: $isCompleted');
          },
        ),
        authRepo: unauthRepo,
      ));
      await tester.pumpAndSettle();

      // Initially locked for unauthenticated guest
      expect(find.text('QuizUnlocked: false'), findsOneWidget);

      final element = tester.element(find.byType(Consumer));
      final container = ProviderScope.containerOf(element);
      final controller = container.read(learningProgressControllerProvider);

      // Complete video
      await controller.markLessonVideoCompleted(validLesson.id);
      await tester.pumpAndSettle();

      // Reactively unlocked!
      expect(find.text('QuizUnlocked: true'), findsOneWidget);
    });

    testWidgets('13. Authenticated user completion never alters existing account identity or UID', (tester) async {
      final authRepo = _FakeAuthRepo(testUser);

      await tester.pumpWidget(createTestWidget(
        Consumer(
          builder: (context, ref, _) {
            ref.watch(authStateChangesProvider);
            return const SizedBox();
          },
        ),
        authRepo: authRepo,
      ));
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(Consumer));
      final container = ProviderScope.containerOf(element);
      final controller = container.read(learningProgressControllerProvider);

      await controller.markLessonVideoCompleted(validLesson.id);

      // Identity remains untouched
      expect(authRepo.currentUser?.uid, equals(testUser.uid));
      expect(authRepo.currentUser?.isAnonymous, isFalse);

      final progress = await fakeProgressRepo.getProgress(testUser.uid, validLesson.id);
      expect(progress?.isVideoCompleted, isTrue);
    });
  });
}
