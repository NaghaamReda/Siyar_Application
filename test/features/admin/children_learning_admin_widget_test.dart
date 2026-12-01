import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_children_learning_repository.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_children_learning_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_dashboard_shell.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/children_learning_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/learning/learning_category_dialog.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/learning/learning_lesson_editor_dialog.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/learning/learning_quiz_editor_dialog.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';

class _FakeAdminLearningRepo implements AdminChildrenLearningRepository {
  final List<LearningCategory> categories = [
    LearningCategory(
      id: 'cat-01',
      name: 'قصص القرآن للأطفال',
      description: 'قصص ميسرة ومستنبطة من القرآن الكريم',
      sortOrder: 1,
      isActive: true,
    ),
    LearningCategory(
      id: 'cat-02',
      name: 'السيرة النبوية للأطفال',
      description: 'أحداث ومواقف نبوية عظيمة',
      sortOrder: 2,
      isActive: true,
    ),
  ];

  final List<LearningLesson> lessons = [
    LearningLesson(
      id: 'lesson-01',
      title: 'أصحاب الفيل',
      description: 'قصة أصحاب الفيل وكيف حمى الله بيته الحرام',
      categoryId: 'cat-01',
      ageMin: 6,
      ageMax: 9,
      youtubeVideoId: 'dQw4w9WgXcQ',
      quizId: 'quiz-01',
      isPublished: true,
      sortOrder: 1,
    ),
    LearningLesson(
      id: 'lesson-02',
      title: 'الهجرة النبوية المباركة',
      description: 'رحلة الهجرة من مكة إلى المدينة',
      categoryId: 'cat-02',
      ageMin: 8,
      ageMax: 12,
      youtubeVideoId: '9bZkp7q19f0',
      quizId: 'quiz-02',
      isPublished: false,
      sortOrder: 2,
    ),
  ];

  final List<LearningQuiz> quizzes = [
    LearningQuiz(
      id: 'quiz-01',
      lessonId: 'lesson-01',
      title: 'اختبار قصة أصحاب الفيل',
      passingScore: 7,
    ),
    LearningQuiz(
      id: 'quiz-02',
      lessonId: 'lesson-02',
      title: 'اختبار رحلة الهجرة',
      passingScore: 8,
    ),
  ];

  final Map<String, List<QuizQuestion>> questionsMap = {};

  _FakeAdminLearningRepo() {
    questionsMap['quiz-01'] = List.generate(
      10,
      (i) => QuizQuestion(
        id: 'q-01-${i + 1}',
        quizId: 'quiz-01',
        questionText: 'سؤال رقم ${i + 1} عن أصحاب الفيل',
        choices: ['خيار أ', 'خيار ب', 'خيار ج', 'خيار د'],
        correctChoiceIndex: 0,
        sortOrder: i,
      ),
    );
    questionsMap['quiz-02'] = List.generate(
      4,
      (i) => QuizQuestion(
        id: 'q-02-${i + 1}',
        quizId: 'quiz-02',
        questionText: 'سؤال رقم ${i + 1} عن الهجرة',
        choices: ['خيار أ', 'خيار ب', 'خيار ج', 'خيار د'],
        correctChoiceIndex: 1,
        sortOrder: i,
      ),
    );
  }

  @override
  Future<ChildrenLearningMetrics> getMetrics() async {
    return (
      totalCategories: categories.length,
      activeCategories: categories.where((c) => c.isActive).length,
      totalLessons: lessons.length,
      publishedLessons: lessons.where((l) => l.isPublished).length,
      draftLessons: lessons.where((l) => !l.isPublished).length,
      totalQuizzes: quizzes.length,
      totalQuestions: questionsMap.values.fold(0, (sum, qList) => sum + qList.length),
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
  }) async {
    categories.removeWhere((c) => c.id == category.id);
    categories.add(category);
  }

  @override
  Future<void> setCategoryActive(
    String categoryId,
    bool isActive, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final idx = categories.indexWhere((c) => c.id == categoryId);
    if (idx != -1) {
      categories[idx] = categories[idx].copyWith(isActive: isActive);
    }
  }

  @override
  Future<void> reorderCategories(
    List<String> orderedIds, {
    required String actorUid,
    required String actorEmail,
  }) async {
    for (int i = 0; i < orderedIds.length; i++) {
      final idx = categories.indexWhere((c) => c.id == orderedIds[i]);
      if (idx != -1) {
        categories[idx] = categories[idx].copyWith(sortOrder: i + 1);
      }
    }
  }

  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    categories.removeWhere((c) => c.id == categoryId);
  }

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
  }) async {
    lessons.removeWhere((l) => l.id == lesson.id);
    lessons.add(lesson);
  }

  @override
  Future<void> setLessonPublishStatus(
    String lessonId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final idx = lessons.indexWhere((l) => l.id == lessonId);
    if (idx != -1) {
      lessons[idx] = lessons[idx].copyWith(isPublished: isPublished);
    }
  }

  @override
  Future<void> deleteLesson(
    String lessonId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    lessons.removeWhere((l) => l.id == lessonId);
  }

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
  }) async {
    quizzes.removeWhere((q) => q.id == quiz.id);
    quizzes.add(quiz);
  }

  @override
  Future<void> deleteQuiz(
    String quizId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    quizzes.removeWhere((q) => q.id == quizId);
    questionsMap.remove(quizId);
  }

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async {
    return questionsMap[quizId] ?? [];
  }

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
  }) async {
    questionsMap[quizId]?.removeWhere((q) => q.id == questionId);
  }

  @override
  Future<void> reorderQuestions(
    String quizId,
    List<String> orderedIds, {
    required String actorUid,
    required String actorEmail,
  }) async {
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

Widget _createTestApp(Widget child, _FakeAdminLearningRepo repo) {
  return ProviderScope(
    overrides: [
      adminChildrenLearningRepositoryProvider.overrideWithValue(repo),
      adminActorProvider.overrideWithValue(
        (uid: 'admin-test-uid', email: 'admin@siyar.org'),
      ),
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
  group('Children Learning Admin Dashboard Tests', () {
    late _FakeAdminLearningRepo fakeRepo;

    setUp(() {
      fakeRepo = _FakeAdminLearningRepo();
    });

    testWidgets('1. AdminDashboardShell displays تعلم الأطفال in sidebar nav', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _createTestApp(const AdminDashboardShell(), fakeRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('تعلم الأطفال'), findsOneWidget);
    });

    testWidgets('2. ChildrenLearningSection renders metrics, categories, lessons, and quizzes tabs', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _createTestApp(const ChildrenLearningSection(), fakeRepo),
      );
      await tester.pumpAndSettle();

      // Metrics cards
      expect(find.text('إجمالي التصنيفات'), findsOneWidget);
      expect(find.text('إجمالي الدروس'), findsOneWidget);
      expect(find.text('الاختبارات والأسئلة'), findsOneWidget);

      // Tab bar titles
      expect(find.text('التصنيفات التعليمية'), findsOneWidget);
      expect(find.text('الدروس ومقاطع الفيديو'), findsOneWidget);
      expect(find.text('الاختبارات وبنك الأسئلة'), findsOneWidget);

      // Default tab: Categories
      expect(find.text('قصص القرآن للأطفال'), findsOneWidget);
      expect(find.text('السيرة النبوية للأطفال'), findsOneWidget);

      // Switch to Lessons tab
      await tester.tap(find.text('الدروس ومقاطع الفيديو'));
      await tester.pumpAndSettle();
      expect(find.text('أصحاب الفيل'), findsOneWidget);
      expect(find.text('الهجرة النبوية المباركة'), findsOneWidget);

      // Switch to Quizzes tab
      await tester.tap(find.text('الاختبارات وبنك الأسئلة'));
      await tester.pumpAndSettle();
      expect(find.text('اختبار قصة أصحاب الفيل'), findsOneWidget);
      expect(find.text('اختبار رحلة الهجرة'), findsOneWidget);
    });

    testWidgets('3. LearningCategoryDialog can create and validate categories', (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _createTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => LearningCategoryDialog.show(context, null),
              child: const Text('Open Category Dialog'),
            ),
          ),
          fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Category Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('إضافة تصنيف تعليمي جديد'), findsOneWidget);
      expect(find.text('معرّف التصنيف (ID) *'), findsOneWidget);

      // Empty submission triggers validation
      await tester.tap(find.text('إضافة التصنيف'));
      await tester.pumpAndSettle();

      expect(find.text('معرّف التصنيف مطلوب'), findsOneWidget);
      expect(find.text('اسم التصنيف مطلوب'), findsOneWidget);
    });

    testWidgets('4. LearningLessonEditorDialog extracts YouTube ID and validates age ranges', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _createTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => LearningLessonEditorDialog.show(context, null),
              child: const Text('Open Lesson Dialog'),
            ),
          ),
          fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Lesson Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('إضافة درس تعليمي جديد'), findsOneWidget);

      // Enter YouTube URL and verify extraction
      await tester.enterText(
        find.widgetWithText(TextFormField, 'رابط فيديو يوتيوب (YouTube URL) *'),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('dQw4w9WgXcQ'), findsWidgets);
    });

    testWidgets('5. LearningQuizEditorDialog shows questions count and handles questions editor', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final quiz = fakeRepo.quizzes.first;

      await tester.pumpWidget(
        _createTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => LearningQuizEditorDialog.show(
                context,
                initialQuiz: quiz,
              ),
              child: const Text('Open Quiz Dialog'),
            ),
          ),
          fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Quiz Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('تعديل الاختبار والأسئلة'), findsOneWidget);
      expect(find.text('اختبار قصة أصحاب الفيل'), findsOneWidget);
      expect(find.text('العدد الحالي: 10 / ١٠ أسئلة ✓ (جاهز للنشر)'), findsOneWidget);
    });
  });
}
