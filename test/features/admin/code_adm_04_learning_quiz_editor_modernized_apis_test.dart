import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_children_learning_repository.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_children_learning_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/learning/learning_quiz_editor_dialog.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';

class FakeModernLearningRepo implements AdminChildrenLearningRepository {
  final List<LearningCategory> categories = [];
  final List<LearningLesson> lessons = [];
  final List<LearningQuiz> quizzes = [
    LearningQuiz(
      id: 'quiz-modern-01',
      lessonId: 'lesson-modern-01',
      title: 'اختبار تجريبي حديث',
      passingScore: 7,
    ),
  ];

  final Map<String, List<QuizQuestion>> questionsMap = {};
  List<String>? lastReorderedIds;

  FakeModernLearningRepo() {
    questionsMap['quiz-modern-01'] = [
      QuizQuestion(
        id: 'q-mod-1',
        quizId: 'quiz-modern-01',
        questionText: 'ما هي عاصمة الدولة الإسلامية الأولى؟',
        choices: ['المدينة المنورة', 'مكة المكرمة', 'الكوفة', 'دمشق'],
        correctChoiceIndex: 0,
        sortOrder: 0,
      ),
      QuizQuestion(
        id: 'q-mod-2',
        quizId: 'quiz-modern-01',
        questionText: 'من هو أول الخلفاء الراشدين؟',
        choices: [
          'عمر بن الخطاب',
          'أبو بكر الصديق',
          'عثمان بن عفان',
          'علي بن أبي طالب',
        ],
        correctChoiceIndex: 1,
        sortOrder: 1,
      ),
    ];
  }

  @override
  Future<ChildrenLearningMetrics> getMetrics() async {
    return (
      totalCategories: categories.length,
      activeCategories: 0,
      totalLessons: lessons.length,
      publishedLessons: 0,
      draftLessons: lessons.length,
      totalQuizzes: quizzes.length,
      totalQuestions: questionsMap.values.fold(
        0,
        (sum, qList) => sum + qList.length,
      ),
    );
  }

  @override
  Future<List<LearningCategory>> getAllCategories() async => categories;
  @override
  Future<LearningCategory?> getCategoryById(String id) async =>
      categories.where((c) => c.id == id).firstOrNull;
  @override
  Future<void> saveCategory(
    LearningCategory category, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> setCategoryActive(
    String categoryId,
    bool isActive, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> reorderCategories(
    List<String> orderedIds, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<LearningLesson>> getAllLessons() async => lessons;
  @override
  Future<LearningLesson?> getLessonById(String id) async =>
      lessons.where((l) => l.id == id).firstOrNull;
  @override
  Future<void> saveLesson(
    LearningLesson lesson, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> setLessonPublishStatus(
    String lessonId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> deleteLesson(
    String lessonId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<LearningQuiz>> getAllQuizzes() async => quizzes;
  @override
  Future<LearningQuiz?> getQuizById(String id) async =>
      quizzes.where((q) => q.id == id).firstOrNull;
  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async =>
      quizzes.where((q) => q.lessonId == lessonId).firstOrNull;
  @override
  Future<void> saveQuiz(
    LearningQuiz quiz, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> deleteQuiz(
    String quizId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async =>
      questionsMap[quizId] ?? [];
  @override
  Future<void> saveQuestion(
    String quizId,
    QuizQuestion question, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final list = questionsMap.putIfAbsent(quizId, () => []);
    list.removeWhere((q) => q.id == question.id);
    list.add(question);
  }

  @override
  Future<void> deleteQuestion(
    String quizId,
    String questionId, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> reorderQuestions(
    String quizId,
    List<String> orderedIds, {
    required String actorUid,
    required String actorEmail,
  }) async {
    lastReorderedIds = orderedIds;
    final list = questionsMap[quizId];
    if (list != null) {
      final updated = <QuizQuestion>[];
      for (int i = 0; i < orderedIds.length; i++) {
        final q = list.firstWhere((item) => item.id == orderedIds[i]);
        updated.add(q.copyWith(sortOrder: i));
      }
      questionsMap[quizId] = updated;
    }
  }
}

Widget createTestApp(Widget child, FakeModernLearningRepo repo) {
  return ProviderScope(
    overrides: [
      adminChildrenLearningRepositoryProvider.overrideWithValue(repo),
      adminActorProvider.overrideWithValue((
        uid: 'admin-mod-uid',
        email: 'admin-mod@siyar.org',
      )),
    ],
    child: MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('CODE-ADM-04: Modernized Flutter APIs in LearningQuizEditorDialog', () {
    testWidgets(
      '1. Quiz editor renders ReorderableListView with onReorderItem',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeModernLearningRepo();
        final quiz = repo.quizzes.first;

        await tester.pumpWidget(
          createTestApp(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    LearningQuizEditorDialog.show(context, initialQuiz: quiz),
                child: const Text('Open Dialog'),
              ),
            ),
            repo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();

        expect(find.text('تعديل الاختبار والأسئلة'), findsOneWidget);
        expect(find.byType(ReorderableListView), findsOneWidget);
        expect(
          find.textContaining('ما هي عاصمة الدولة الإسلامية الأولى؟'),
          findsOneWidget,
        );
        expect(
          find.textContaining('من هو أول الخلفاء الراشدين؟'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '2. Question editor uses RadioGroup to manage choice selection cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeModernLearningRepo();
        final quiz = repo.quizzes.first;

        await tester.pumpWidget(
          createTestApp(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    LearningQuizEditorDialog.show(context, initialQuiz: quiz),
                child: const Text('Open Dialog'),
              ),
            ),
            repo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();

        // Open new question dialog
        await tester.tap(find.text('إضافة سؤال جديد'));
        await tester.pumpAndSettle();

        // The button on parent dialog + the title on the opened question modal
        expect(find.text('إضافة سؤال جديد'), findsNWidgets(2));

        // Verify RadioGroup widget exists and 4 Radios are rendered
        expect(find.byType(RadioGroup<int>), findsOneWidget);
        expect(find.byType(Radio<int>), findsNWidgets(4));

        // Initially choice 0 is selected (indicated by checkmark tooltip)
        expect(find.byTooltip('الإجابة الصحيحة'), findsOneWidget);

        // Tap on radio 2 (index 2)
        await tester.tap(find.byType(Radio<int>).at(2));
        await tester.pumpAndSettle();

        // Verification: RadioGroup propagated state and updated correctly
        expect(find.byTooltip('الإجابة الصحيحة'), findsOneWidget);
      },
    );
  });
}
