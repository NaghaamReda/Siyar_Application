import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_submission_result.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/controllers/quiz_session_controller.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_quiz_screen.dart';

class _FakeLessonRepo implements LearningLessonRepository {
  List<LearningLesson> lessons;

  _FakeLessonRepo({required this.lessons});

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

class _FakeQuizRepo implements LearningQuizRepository {
  List<LearningQuiz> quizzes;
  Map<String, List<QuizQuestion>> questionsMap;

  _FakeQuizRepo({
    required this.quizzes,
    required this.questionsMap,
  });

  @override
  Future<LearningQuiz?> getQuizById(String id) async =>
      quizzes.where((q) => q.id == id).firstOrNull;

  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async =>
      quizzes.where((q) => q.lessonId == lessonId).firstOrNull;

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async =>
      questionsMap[quizId] ?? const [];

  @override
  Stream<LearningQuiz?> watchQuizByLessonId(String lessonId) =>
      Stream.value(quizzes.where((q) => q.lessonId == lessonId).firstOrNull);

  @override
  Stream<List<QuizQuestion>> watchQuestionsForQuiz(String quizId) =>
      Stream.value(questionsMap[quizId] ?? const []);
}

class _FakeProgressRepo implements LearningProgressRepository {
  final Map<String, UserLearningProgress> _store = {};
  final StreamController<void> _changeCtrl = StreamController<void>.broadcast();

  _FakeProgressRepo([List<UserLearningProgress>? initial]) {
    if (initial != null) {
      for (final p in initial) {
        _store['${p.userId}_${p.lessonId}'] = p;
      }
    }
  }

  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async =>
      _store['${uid}_$lessonId'];

  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async =>
      _store.values.where((p) => p.userId == uid).toList();

  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async =>
      _store.values.where((p) => p.userId == uid && p.isFullyCompleted).toList();

  @override
  Future<void> saveProgress(String uid, UserLearningProgress progress) async {
    _store['${uid}_${progress.lessonId}'] = progress;
    _changeCtrl.add(null);
  }

  @override
  Future<void> markVideoCompleted(
    String uid,
    String lessonId, {
    DateTime? timestamp,
  }) async {
    final existing = await getProgress(uid, lessonId) ??
        UserLearningProgress.initial(userId: uid, lessonId: lessonId);
    await saveProgress(uid, existing.withVideoCompleted(timestamp: timestamp));
  }

  @override
  Future<void> recordQuizResult(
    String uid,
    String lessonId, {
    required int score,
    DateTime? timestamp,
  }) async {
    final existing = await getProgress(uid, lessonId) ??
        UserLearningProgress.initial(userId: uid, lessonId: lessonId);
    await saveProgress(uid, existing.withQuizResult(score: score, timestamp: timestamp));
  }

  @override
  Stream<UserLearningProgress?> watchProgress(String uid, String lessonId) async* {
    yield _store['${uid}_$lessonId'];
    yield* _changeCtrl.stream.map((_) => _store['${uid}_$lessonId']);
  }

  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) async* {
    yield _store.values.where((p) => p.userId == uid).toList();
    yield* _changeCtrl.stream.map(
      (_) => _store.values.where((p) => p.userId == uid).toList(),
    );
  }
}

List<QuizQuestion> _generate10Questions(String quizId) {
  return List.generate(10, (i) {
    return QuizQuestion(
      id: 'q_${i + 1}',
      quizId: quizId,
      questionText: 'السؤال رقم ${i + 1} حول أحداث الدرس؟',
      choices: [
        'الخيار الأول للسؤال ${i + 1}',
        'الخيار الثاني للسؤال ${i + 1}',
        'الخيار الثالث للسؤال ${i + 1}',
        'الخيار الرابع للسؤال ${i + 1}',
      ],
      correctChoiceIndex: 0, // In public quiz this is ignored by client
      sortOrder: i + 1,
    );
  });
}

void main() {
  const testUid = 'child_user_123';
  const testUser = AppUser(
    uid: testUid,
    email: 'child@siyar.local',
    displayName: 'الطفل البطل',
    isAnonymous: false,
  );

  final testLesson = LearningLesson(
    id: 'lesson_1',
    title: 'قصة أصحاب الفيل',
    categoryId: 'cat_1',
    ageMin: 5,
    ageMax: 10,
    youtubeVideoId: 'dQw4w9WgXcQ',
    youtubeUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
    sortOrder: 1,
    isPublished: true,
    quizId: 'quiz_1',
  );

  final testQuiz = LearningQuiz(
    id: 'quiz_1',
    lessonId: 'lesson_1',
    title: 'اختبار قصة أصحاب الفيل',
    passingScore: 7,
  );

  Widget createTestWidget({
    required Widget child,
    required _FakeLessonRepo lessonRepo,
    required _FakeQuizRepo quizRepo,
    required _FakeProgressRepo progressRepo,
    QuizSubmissionHandler? submissionHandler,
    AppUser? user = testUser,
  }) {
    return ProviderScope(
      overrides: [
        authStateChangesProvider.overrideWith((ref) => Stream.value(user)),
        learningLessonRepositoryProvider.overrideWithValue(lessonRepo),
        learningQuizRepositoryProvider.overrideWithValue(quizRepo),
        learningProgressRepositoryProvider.overrideWithValue(progressRepo),
        if (submissionHandler != null)
          quizSubmissionHandlerProvider.overrideWithValue(submissionHandler),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      ),
    );
  }

  group('QUIZ ACCESS CONTROL TESTS', () {
    testWidgets('Incomplete video locks the quiz and shows friendly message',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': _generate10Questions('quiz_1')},
      );
      // Video not completed
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: false,
        ),
      ]);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('هذا الاختبار مقفل'), findsOneWidget);
      expect(find.text('شاهد الفيديو كاملًا لفتح الاختبار'), findsOneWidget);
      expect(find.text('العودة لمشاهدة الدرس'), findsOneWidget);
      expect(find.text('ابدأ الاختبار'), findsNothing);
    });

    testWidgets('Completed video unlocks quiz and displays intro screen',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': _generate10Questions('quiz_1')},
      );
      // Video completed
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: true,
        ),
      ]);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('هذا الاختبار مقفل'), findsNothing);
      expect(find.text('اختبار قصة أصحاب الفيل'), findsOneWidget);
      expect(find.text('أجب عن 10 أسئلة حول الدرس.'), findsOneWidget);
      expect(find.text('اختر إجابة واحدة لكل سؤال.'), findsOneWidget);
      expect(find.text('ابدأ الاختبار'), findsOneWidget);
    });

    testWidgets('Invalid lesson ID shows error card', (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: []);
      final quizRepo = _FakeQuizRepo(quizzes: [], questionsMap: {});
      final progressRepo = _FakeProgressRepo([]);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'non_existent'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الدرس المطلوب غير موجود.'), findsOneWidget);
      expect(find.text('العودة للدروس'), findsOneWidget);
    });

    testWidgets('Quiz with wrong question count shows malformed error',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      // Only 5 questions instead of required 10
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {
          'quiz_1': _generate10Questions('quiz_1').sublist(0, 5),
        },
      );
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: true,
        ),
      ]);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('هذا الاختبار غير متاح حاليًا.'), findsOneWidget);
      expect(find.text('العودة للدرس'), findsOneWidget);
    });
  });

  group('QUIZ SESSION & NAVIGATION TESTS', () {
    testWidgets(
        'Full flow: Start quiz, deterministic order, select answer, change answer, next/previous',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final questions = _generate10Questions('quiz_1');
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': questions},
      );
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: true,
        ),
      ]);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Click Start Quiz
      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      // 2. Question 1 renders
      expect(find.text('السؤال 1 من 10'), findsOneWidget);
      expect(find.text('السؤال رقم 1 حول أحداث الدرس؟'), findsOneWidget);
      expect(find.text('الخيار الأول للسؤال 1'), findsOneWidget);
      expect(find.text('الخيار الثاني للسؤال 1'), findsOneWidget);

      // Next button should be disabled without answer
      final nextButtonFinder = find.widgetWithText(ElevatedButton, 'التالي');
      expect(tester.widget<ElevatedButton>(nextButtonFinder).enabled, isFalse);

      // 3. Select Choice 1 (أ)
      await tester.tap(find.text('الخيار الأول للسؤال 1'));
      await tester.pumpAndSettle();

      // Now Next button should be enabled
      expect(tester.widget<ElevatedButton>(nextButtonFinder).enabled, isTrue);

      // 4. Change answer to Choice 2 (ب)
      await tester.tap(find.text('الخيار الثاني للسؤال 1'));
      await tester.pumpAndSettle();

      // Next is still enabled
      expect(tester.widget<ElevatedButton>(nextButtonFinder).enabled, isTrue);

      // 5. Navigate to Next question (Question 2)
      await tester.tap(nextButtonFinder);
      await tester.pumpAndSettle();

      expect(find.text('السؤال 2 من 10'), findsOneWidget);
      expect(find.text('السؤال رقم 2 حول أحداث الدرس؟'), findsOneWidget);

      // Previous button should now be visible
      expect(find.text('السابق'), findsOneWidget);

      // 6. Navigate back with Previous button
      await tester.tap(find.text('السابق'));
      await tester.pumpAndSettle();

      expect(find.text('السؤال 1 من 10'), findsOneWidget);
      // Selected answer should still be Choice 2
      expect(find.text('الخيار الثاني للسؤال 1'), findsOneWidget);
    });

    testWidgets('Exit confirmation dialog shows when answers are in progress',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': _generate10Questions('quiz_1')},
      );
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: true,
        ),
      ]);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Start quiz and select answer
      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الخيار الأول للسؤال 1'));
      await tester.pumpAndSettle();

      // Tap back button
      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();

      // Confirmation dialog should be displayed
      expect(find.text('هل تريد الخروج من الاختبار؟'), findsOneWidget);
      expect(find.text('سيتم فقدان إجاباتك الحالية.'), findsOneWidget);
      expect(find.text('متابعة الاختبار'), findsOneWidget);
      expect(find.text('الخروج'), findsOneWidget);

      // Tap continue
      await tester.tap(find.text('متابعة الاختبار'));
      await tester.pumpAndSettle();

      // Dialog dismissed, still on Question 1
      expect(find.text('هل تريد الخروج من الاختبار؟'), findsNothing);
      expect(find.text('السؤال 1 من 10'), findsOneWidget);
    });
  });

  group('SUBMISSION & AUTHORITATIVE SCORING TESTS', () {
    testWidgets('Authoritative submission calculates score and updates result view',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': _generate10Questions('quiz_1')},
      );
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: true,
        ),
      ]);

      // Server mock scoring
      late Map<String, int> capturedAnswers;
      Future<QuizSubmissionResult> submissionHandler({
        required String quizId,
        required String lessonId,
        required Map<String, int> answers,
        String? submissionId,
      }) async {
        capturedAnswers = answers;
        return const QuizSubmissionResult(
          score: 10,
          totalQuestions: 10,
          percentage: 100,
          isPassed: true,
          bestScore: 10,
          attemptsCount: 1,
        );
      }

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
          submissionHandler: submissionHandler,
        ),
      );
      await tester.pumpAndSettle();

      // Start quiz
      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      // Answer all 10 questions
      for (int i = 1; i <= 10; i++) {
        await tester.tap(find.text('الخيار الأول للسؤال $i'));
        await tester.pumpAndSettle();

        if (i < 10) {
          await tester.tap(find.widgetWithText(ElevatedButton, 'التالي'));
          await tester.pumpAndSettle();
        }
      }

      // Final question shows "إنهاء الاختبار"
      final finishButtonFinder = find.widgetWithText(ElevatedButton, 'إنهاء الاختبار');
      expect(finishButtonFinder, findsOneWidget);

      // Submit
      await tester.tap(finishButtonFinder);
      await tester.pumpAndSettle();

      // Verify answers payload was delivered without client computing score
      expect(capturedAnswers.length, 10);

      // Result screen rendered (both current score and best score show 10 / 10)
      expect(find.text('نتيجة الاختبار'), findsOneWidget);
      expect(find.text('10 / 10'), findsNWidgets(2));
      expect(find.text('النسبة المئوية: 100%'), findsOneWidget);
      expect(find.text('ممتاز جدًا! 🌟'), findsOneWidget);
      expect(find.text('أعلى نتيجة'), findsOneWidget);
      expect(find.text('عدد المحاولات'), findsOneWidget);
      expect(find.text('إعادة الاختبار'), findsOneWidget);
      expect(find.text('العودة للدرس'), findsOneWidget);

      // Verify progress repository was updated reactively
      final updatedProgress = await progressRepo.getProgress(testUid, 'lesson_1');
      expect(updatedProgress?.quizCompleted, isTrue);
      expect(updatedProgress?.latestScore, 10);
      expect(updatedProgress?.bestScore, 10);
      expect(updatedProgress?.attemptsCount, 1);
    });

    testWidgets('Encouraging feedback mapping checks', (tester) async {
      final feedbacks = [
        (10, 'ممتاز جدًا! 🌟'),
        (8, 'أحسنت! استمر 👏'),
        (6, 'جيد جدًا! حاول أن تتذكر بعض النقاط مرة أخرى 😊'),
        (4, 'بداية جميلة! شاهد الدرس مرة أخرى وحاول مجددًا 💪'),
        (2, 'لا بأس! أعد مشاهدة الدرس وحاول مرة أخرى 🌱'),
      ];

      for (final item in feedbacks) {
        final res = QuizSubmissionResult(
          score: item.$1,
          totalQuestions: 10,
          percentage: item.$1 * 10,
          isPassed: item.$1 >= 7,
          bestScore: item.$1,
          attemptsCount: 1,
        );
        expect(res.feedbackMessage, item.$2);
      }
    });

    testWidgets('Offline failure displays friendly Arabic notice without marking completed',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': _generate10Questions('quiz_1')},
      );
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: true,
        ),
      ]);

      // Offline handler throws network failure
      Future<QuizSubmissionResult> submissionHandler({
        required String quizId,
        required String lessonId,
        required Map<String, int> answers,
        String? submissionId,
      }) async {
        throw Exception('client is offline: SocketException Network is unreachable');
      }

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
          submissionHandler: submissionHandler,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      for (int i = 1; i <= 10; i++) {
        await tester.tap(find.text('الخيار الأول للسؤال $i'));
        await tester.pumpAndSettle();

        if (i < 10) {
          await tester.tap(find.widgetWithText(ElevatedButton, 'التالي'));
          await tester.pumpAndSettle();
        }
      }

      await tester.tap(find.widgetWithText(ElevatedButton, 'إنهاء الاختبار'));
      await tester.pumpAndSettle();

      // Error banner with friendly Arabic message
      expect(
        find.text(
          'يحتاج الاختبار إلى اتصال بالإنترنت. من فضلك اتصل بالإنترنت وحاول مرة أخرى.',
        ),
        findsOneWidget,
      );
      expect(find.text('إعادة المحاولة'), findsWidgets);

      // Quiz must NOT be marked completed
      final progress = await progressRepo.getProgress(testUid, 'lesson_1');
      expect(progress?.quizCompleted, isFalse);
    });

    testWidgets(
        'Offline error with java.util.concurrent.ExecutionException displays friendly Arabic message without raw Java strings',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': _generate10Questions('quiz_1')},
      );
      final progressRepo = _FakeProgressRepo();
      await progressRepo.markVideoCompleted(testUid, 'lesson_1');

      Future<QuizSubmissionResult> submissionHandler({
        required String quizId,
        required String lessonId,
        required Map<String, int> answers,
        String? submissionId,
      }) async {
        throw Exception(
            'java.util.concurrent.ExecutionException: com.google.firebase.FirebaseException: network error UNAVAILABLE');
      }

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
          submissionHandler: submissionHandler,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      for (int i = 1; i <= 10; i++) {
        await tester.tap(find.text('الخيار الأول للسؤال $i'));
        await tester.pumpAndSettle();

        if (i < 10) {
          await tester.tap(find.widgetWithText(ElevatedButton, 'التالي'));
          await tester.pumpAndSettle();
        }
      }

      await tester.tap(find.widgetWithText(ElevatedButton, 'إنهاء الاختبار'));
      await tester.pumpAndSettle();

      // Verify friendly Arabic message is displayed
      expect(
        find.text(
          'يحتاج الاختبار إلى اتصال بالإنترنت. من فضلك اتصل بالإنترنت وحاول مرة أخرى.',
        ),
        findsOneWidget,
      );
      // Verify raw Java exception string is NEVER exposed
      expect(find.textContaining('java.util'), findsNothing);
      expect(find.textContaining('ExecutionException'), findsNothing);
      expect(find.text('إعادة المحاولة'), findsWidgets);

      final progress = await progressRepo.getProgress(testUid, 'lesson_1');
      expect(progress?.quizCompleted, isFalse);
    });

    testWidgets('Retry quiz resets local session without reducing monotonic bestScore',
        (tester) async {
      final lessonRepo = _FakeLessonRepo(lessons: [testLesson]);
      final quizRepo = _FakeQuizRepo(
        quizzes: [testQuiz],
        questionsMap: {'quiz_1': _generate10Questions('quiz_1')},
      );
      final progressRepo = _FakeProgressRepo([
        UserLearningProgress(
          userId: testUid,
          lessonId: testLesson.id,
          isVideoCompleted: true,
          quizCompleted: true,
          bestScore: 10,
          latestScore: 10,
          attemptsCount: 1,
        ),
      ]);

      // First submit returns 6 (lower score than existing best 10)
      Future<QuizSubmissionResult> submissionHandler({
        required String quizId,
        required String lessonId,
        required Map<String, int> answers,
        String? submissionId,
      }) async {
        return const QuizSubmissionResult(
          score: 6,
          totalQuestions: 10,
          percentage: 60,
          isPassed: false,
          bestScore: 10,
          attemptsCount: 2,
        );
      }

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          lessonRepo: lessonRepo,
          quizRepo: quizRepo,
          progressRepo: progressRepo,
          submissionHandler: submissionHandler,
        ),
      );
      await tester.pumpAndSettle();

      // Start quiz
      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      for (int i = 1; i <= 10; i++) {
        await tester.tap(find.text('الخيار الأول للسؤال $i'));
        await tester.pumpAndSettle();

        if (i < 10) {
          await tester.tap(find.widgetWithText(ElevatedButton, 'التالي'));
          await tester.pumpAndSettle();
        }
      }

      await tester.tap(find.widgetWithText(ElevatedButton, 'إنهاء الاختبار'));
      await tester.pumpAndSettle();

      // Score 6/10
      expect(find.text('6 / 10'), findsOneWidget);
      // Best score must remain 10
      expect(find.text('10 / 10'), findsOneWidget);

      // Tap Retry
      await tester.tap(find.text('إعادة الاختبار'));
      await tester.pumpAndSettle();

      // Back to Question 1 with reset selections
      expect(find.text('السؤال 1 من 10'), findsOneWidget);
      final nextButton = find.widgetWithText(ElevatedButton, 'التالي');
      expect(tester.widget<ElevatedButton>(nextButton).enabled, isFalse);

      // Best score in progress repo must still be 10 (monotonic)
      final p = await progressRepo.getProgress(testUid, 'lesson_1');
      expect(p?.bestScore, 10);
      expect(p?.attemptsCount, 2);
    });
  });
}
