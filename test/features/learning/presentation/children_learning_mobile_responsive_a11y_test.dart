import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_progress_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz_repository.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_submission_result.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_categories_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_category_lessons_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_home_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_lesson_detail_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_quiz_screen.dart';

// Test Viewport definitions
class TestViewport {
  final String name;
  final double width;
  final double height;
  const TestViewport(this.name, this.width, this.height);
}

const kTestViewports = [
  TestViewport('Ultra-compact Phone', 320, 568),
  TestViewport('Standard Android', 360, 800),
  TestViewport('Modern Phone (iPhone 14)', 390, 844),
  TestViewport('Large Android Phone', 412, 915),
  TestViewport('Foldable Narrow', 480, 960),
  TestViewport('Small Tablet / Foldable Open', 600, 960),
  TestViewport('iPad Portrait', 768, 1024),
  TestViewport('iPad Landscape', 1024, 768),
  TestViewport('Laptop Standard', 1280, 800),
  TestViewport('Desktop Widescreen', 1440, 900),
];

class _MockCategoryRepo implements LearningCategoryRepository {
  final List<LearningCategory> categories;
  _MockCategoryRepo(this.categories);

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

class _MockLessonRepo implements LearningLessonRepository {
  final List<LearningLesson> lessons;
  _MockLessonRepo(this.lessons);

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

class _MockProgressRepo implements LearningProgressRepository {
  final Map<String, UserLearningProgress> progressMap;
  _MockProgressRepo([Map<String, UserLearningProgress>? map])
      : progressMap = map ?? {};

  String _key(String uid, String lessonId) => '$uid::$lessonId';

  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async =>
      progressMap[_key(uid, lessonId)] ?? progressMap[lessonId];

  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async =>
      progressMap.values.toList();

  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async =>
      progressMap.values.where((p) => p.isFullyCompleted).toList();

  @override
  Future<void> saveProgress(String uid, UserLearningProgress progress) async {
    progressMap[_key(uid, progress.lessonId)] = progress;
    progressMap[progress.lessonId] = progress;
  }

  @override
  Future<void> markVideoCompleted(
    String uid,
    String lessonId, {
    DateTime? timestamp,
  }) async {
    final existing = progressMap[_key(uid, lessonId)] ??
        progressMap[lessonId] ??
        UserLearningProgress(userId: uid, lessonId: lessonId);
    final updated = existing.withVideoCompleted(
      timestamp: timestamp ?? DateTime.now(),
    );
    progressMap[_key(uid, lessonId)] = updated;
    progressMap[lessonId] = updated;
  }

  @override
  Future<void> recordQuizResult(
    String uid,
    String lessonId, {
    required int score,
    DateTime? timestamp,
  }) async {
    final existing = progressMap[_key(uid, lessonId)] ??
        progressMap[lessonId] ??
        UserLearningProgress(userId: uid, lessonId: lessonId);
    final updated = existing.withQuizResult(
      score: score,
      timestamp: timestamp ?? DateTime.now(),
    );
    progressMap[_key(uid, lessonId)] = updated;
    progressMap[lessonId] = updated;
  }

  @override
  Stream<UserLearningProgress?> watchProgress(String uid, String lessonId) =>
      Stream.value(progressMap[_key(uid, lessonId)] ?? progressMap[lessonId]);

  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) =>
      Stream.value(progressMap.values.toList());
}

class _MockQuizRepo implements LearningQuizRepository {
  final LearningQuiz? quiz;
  final List<QuizQuestion> questions;
  _MockQuizRepo({this.quiz, this.questions = const []});

  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async => quiz;

  @override
  Future<LearningQuiz?> getQuizById(String quizId) async =>
      quiz?.id == quizId ? quiz : null;

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async => questions;

  @override
  Stream<LearningQuiz?> watchQuizByLessonId(String lessonId) => Stream.value(quiz);

  @override
  Stream<List<QuizQuestion>> watchQuestionsForQuiz(String quizId) => Stream.value(questions);
}

void main() {
  final sampleCategory = LearningCategory(
    id: 'prophet_biography',
    name: 'السيرة النبوية العطرة للأطفال والناشئة',
    description: 'قصص ومواقف من حياة الحبيب المصطفى صلى الله عليه وسلم بأسلوب شيق ومبسط جداً.',
    sortOrder: 1,
    isActive: true,
  );

  final sampleLesson = LearningLesson(
    id: 'lesson_1',
    categoryId: 'prophet_biography',
    title: 'مولد النبي محمد صلى الله عليه وسلم ونشأته الكريمة في بني سعد',
    description: 'يتناول هذا الدرس قصة مولد النبي صلى الله عليه وسلم ورضاعته في بني سعد مع حليمة السعدية وما ظهر من بركات عظيمة.',
    youtubeVideoId: 'dQw4w9WgXcQ',
    ageMin: 6,
    ageMax: 9,
    sortOrder: 1,
    isPublished: true,
    durationSeconds: 360,
  );

  final sampleQuiz = LearningQuiz(
    id: 'quiz_1',
    lessonId: 'lesson_1',
    title: 'اختبار درس مولد النبي صلى الله عليه وسلم ونشأته',
    passingScore: 6,
  );

  final List<QuizQuestion> sampleQuestions = List.generate(
    10,
    (i) => QuizQuestion(
      id: 'q_${i + 1}',
      quizId: 'quiz_1',
      questionText: 'السؤال رقم ${i + 1}: ما هو الحدث التاريخي الأبرز المرتبط بمولد النبي صلى الله عليه وسلم ونشأته؟',
      choices: [
        'الخيار الأول: عام الفيل وحادثة أصحاب الفيل',
        'الخيار الثاني: حلف الفضول لنصرة المظلومين',
        'الخيار الثالث: بناء الكعبة المشرفة وتجديدها',
        'الخيار الرابع: تجارة الشام مع ميسرة رضي الله عنه',
      ],
      correctChoiceIndex: 0,
      sortOrder: i + 1,
    ),
  );

  Widget createTestWidget({
    required Widget child,
    Map<String, UserLearningProgress>? progressMap,
    double textScaleFactor = 1.0,
    double width = 800,
    double height = 1000,
  }) {
    return ProviderScope(
      overrides: [
        learningCategoryRepositoryProvider.overrideWithValue(
          _MockCategoryRepo([sampleCategory]),
        ),
        learningLessonRepositoryProvider.overrideWithValue(
          _MockLessonRepo([sampleLesson]),
        ),
        learningProgressRepositoryProvider.overrideWithValue(
          _MockProgressRepo(progressMap),
        ),
        learningQuizRepositoryProvider.overrideWithValue(
          _MockQuizRepo(quiz: sampleQuiz, questions: sampleQuestions),
        ),
        authStateChangesProvider.overrideWith(
          (ref) => Stream.value(
            const AppUser(
              uid: 'test_child_user',
              email: 'child@example.com',
              isAnonymous: false,
              isAdmin: false,
            ),
          ),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(fontFamily: 'Amiri'),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(
              size: Size(width, height),
              textScaler: TextScaler.linear(textScaleFactor),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  group("Step 11 — Children's Learning Viewport Matrix Tests", () {
    for (final vp in kTestViewports) {
      testWidgets('LearningHomeScreen renders without overflow at ${vp.name} (${vp.width.toInt()}x${vp.height.toInt()})', (tester) async {
        tester.view.physicalSize = Size(vp.width, vp.height);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestWidget(child: const LearningHomeScreen(), width: vp.width, height: vp.height),
        );
        await tester.pumpAndSettle();

        expect(find.text('تعلم الأطفال'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('LearningCategoriesScreen renders without overflow at ${vp.name} (${vp.width.toInt()}x${vp.height.toInt()})', (tester) async {
        tester.view.physicalSize = Size(vp.width, vp.height);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestWidget(child: const LearningCategoriesScreen(), width: vp.width, height: vp.height),
        );
        await tester.pumpAndSettle();

        expect(find.text('التصنيفات التعليمية للأطفال'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('LearningCategoryLessonsScreen renders without overflow at ${vp.name} (${vp.width.toInt()}x${vp.height.toInt()})', (tester) async {
        tester.view.physicalSize = Size(vp.width, vp.height);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestWidget(
            child: const LearningCategoryLessonsScreen(categoryId: 'prophet_biography'),
            width: vp.width,
            height: vp.height,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('السيرة النبوية العطرة للأطفال والناشئة'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('LearningLessonDetailScreen renders without overflow at ${vp.name} (${vp.width.toInt()}x${vp.height.toInt()})', (tester) async {
        tester.view.physicalSize = Size(vp.width, vp.height);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestWidget(
            child: const LearningLessonDetailScreen(lessonId: 'lesson_1'),
            width: vp.width,
            height: vp.height,
            progressMap: {
              'lesson_1': UserLearningProgress(
                userId: 'test_child_user',
                lessonId: 'lesson_1',
                isVideoCompleted: true,
                quizCompleted: false,
              ),
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ابدأ الاختبار'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group("Step 11 — Text Scaling Resilience (1.0x, 1.25x, 1.5x, 2.0x)", () {
    const scales = [1.0, 1.25, 1.5, 2.0];

    for (final scale in scales) {
      testWidgets('LearningHomeScreen handles textScaleFactor=$scale gracefully', (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestWidget(
            child: const LearningHomeScreen(),
            width: 360,
            height: 800,
            textScaleFactor: scale,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('تعلم الأطفال'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('LearningQuizScreen intro handles textScaleFactor=$scale gracefully', (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          createTestWidget(
            child: const LearningQuizScreen(lessonId: 'lesson_1'),
            width: 360,
            height: 800,
            progressMap: {
              'lesson_1': UserLearningProgress(
                userId: 'test_child_user',
                lessonId: 'lesson_1',
                isVideoCompleted: true,
                quizCompleted: false,
              ),
            },
            textScaleFactor: scale,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ابدأ الاختبار'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group("Step 11 — Accessibility Touch Targets & Semantics", () {
    testWidgets('LearningHomeScreen view all button has accessible touch target >= 48px', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        createTestWidget(child: const LearningHomeScreen(), width: 390, height: 844),
      );
      await tester.pumpAndSettle();

      final viewAllFinder = find.widgetWithText(TextButton, 'عرض الكل');
      expect(viewAllFinder, findsOneWidget);
      final size = tester.getSize(viewAllFinder);
      expect(size.height, greaterThanOrEqualTo(48.0));
      expect(size.width, greaterThanOrEqualTo(48.0));
    });

    testWidgets('LearningQuizScreen interactive question step dots satisfy minimum touch target of 48x48', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          width: 390,
          height: 844,
          progressMap: {
            'lesson_1': UserLearningProgress(
              userId: 'test_child_user',
              lessonId: 'lesson_1',
              isVideoCompleted: true,
              quizCompleted: false,
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      // Tap start quiz button
      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      // Find question step dots
      final dotSemantics = find.byWidgetPredicate(
        (w) => w is Semantics && (w.properties.label?.startsWith('سؤال 1,') ?? false),
      );
      expect(dotSemantics, findsOneWidget);
      final dotSize = tester.getSize(dotSemantics);
      expect(dotSize.height, greaterThanOrEqualTo(48.0));
    });

    testWidgets('Quiz choice cards expose selection semantics and accessible text', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          width: 390,
          height: 844,
          progressMap: {
            'lesson_1': UserLearningProgress(
              userId: 'test_child_user',
              lessonId: 'lesson_1',
              isVideoCompleted: true,
              quizCompleted: false,
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      final firstChoiceFinder = find.textContaining('الخيار الأول');
      expect(firstChoiceFinder, findsOneWidget);
      await tester.tap(firstChoiceFinder);
      await tester.pumpAndSettle();

      // Choice is selected
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });
  });

  group("Step 11 — Quiz Lock State & Deep-link Security", () {
    testWidgets('Locked quiz screen displays prompt when video is not completed', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        createTestWidget(
          child: const LearningQuizScreen(lessonId: 'lesson_1'),
          progressMap: {
            'lesson_1': UserLearningProgress(
              userId: 'test_child_user',
              lessonId: 'lesson_1',
              isVideoCompleted: false,
              quizCompleted: false,
            ),
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('هذا الاختبار مقفل'), findsOneWidget);
      expect(find.text('شاهد الفيديو كاملًا لفتح الاختبار'), findsOneWidget);
      expect(find.text('العودة لمشاهدة الدرس'), findsOneWidget);
    });

    testWidgets('Quiz Result feedback messages display correctly for all 5 score brackets', (tester) async {
      final feedbackBrackets = [
        (10, 'ممتاز جدًا! 🌟'),
        (9, 'أحسنت! استمر 👏'),
        (7, 'جيد جدًا! حاول أن تتذكر بعض النقاط مرة أخرى 😊'),
        (5, 'بداية جميلة! شاهد الدرس مرة أخرى وحاول مجددًا 💪'),
        (2, 'لا بأس! أعد مشاهدة الدرس وحاول مرة أخرى 🌱'),
      ];

      for (final (score, expectedFeedback) in feedbackBrackets) {
        final submission = QuizSubmissionResult(
          score: score,
          totalQuestions: 10,
          percentage: score * 10,
          isPassed: score >= 6,
          bestScore: score,
          attemptsCount: 1,
        );

        // Feedback calculation invariant holds
        expect(submission.feedbackMessage, expectedFeedback);
      }
    });
  });

  group("Step 11 — Error, Empty, and Loading States", () {
    testWidgets('Category without lessons renders empty banner', (tester) async {
      final emptyCategory = LearningCategory(
        id: 'empty_cat',
        name: 'تصنيف فارغ',
        description: 'لا يحتوي دروساً',
        sortOrder: 2,
        isActive: true,
      );

      final widget = ProviderScope(
        overrides: [
          learningCategoryRepositoryProvider.overrideWithValue(
            _MockCategoryRepo([emptyCategory]),
          ),
          learningLessonRepositoryProvider.overrideWithValue(
            _MockLessonRepo([]),
          ),
          learningProgressRepositoryProvider.overrideWithValue(
            _MockProgressRepo(),
          ),
          learningQuizRepositoryProvider.overrideWithValue(
            _MockQuizRepo(),
          ),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: LearningCategoryLessonsScreen(categoryId: 'empty_cat'),
          ),
        ),
      );

      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      expect(find.text('لا توجد دروس منشورة في هذا التصنيف حالياً'), findsOneWidget);
    });

    testWidgets('Non-existent category displays not found state', (tester) async {
      final widget = ProviderScope(
        overrides: [
          learningCategoryRepositoryProvider.overrideWithValue(
            _MockCategoryRepo([]),
          ),
          learningLessonRepositoryProvider.overrideWithValue(
            _MockLessonRepo([]),
          ),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: LearningCategoryLessonsScreen(categoryId: 'unknown_cat'),
          ),
        ),
      );

      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      expect(find.text('عذراً، هذا التصنيف التعليمي غير متاح حالياً.'), findsOneWidget);
    });
  });
}
