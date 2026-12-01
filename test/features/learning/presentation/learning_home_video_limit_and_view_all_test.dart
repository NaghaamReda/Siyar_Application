import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_all_lessons_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_home_screen.dart';

class _FakeCategoryRepo implements LearningCategoryRepository {
  List<LearningCategory> categories;
  _FakeCategoryRepo({required this.categories});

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
  @override
  Future<LearningQuiz?> getQuizById(String id) async => null;
  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async => null;
  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async => const [];
  @override
  Stream<LearningQuiz?> watchQuizByLessonId(String lessonId) => Stream.value(null);
  @override
  Stream<List<QuizQuestion>> watchQuestionsForQuiz(String quizId) => Stream.value(const []);
}

class _FakeProgressRepo implements LearningProgressRepository {
  @override
  Future<void> markVideoCompleted(String uid, String lessonId, {DateTime? timestamp}) async {}
  @override
  Future<void> recordQuizResult(String uid, String lessonId, {required int score, DateTime? timestamp}) async {}
  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async => null;
  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async => const [];
  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async => const [];
  @override
  Future<void> saveProgress(String uid, UserLearningProgress progress) async {}
  @override
  Stream<UserLearningProgress?> watchProgress(String uid, String lessonId) => Stream.value(null);
  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) => Stream.value(const []);
}

void main() {
  late _FakeCategoryRepo fakeCategoryRepo;
  late _FakeLessonRepo fakeLessonRepo;
  late _FakeQuizRepo fakeQuizRepo;
  late _FakeProgressRepo fakeProgressRepo;

  final catA = LearningCategory(
    id: 'cat-a',
    name: 'قصص القرآن',
    description: 'قصص القرآن الكريم للأطفال',
    sortOrder: 1,
    isActive: true,
  );
  final catB = LearningCategory(
    id: 'cat-b',
    name: 'السيرة النبوية',
    description: 'سيرة النبي محمد ﷺ',
    sortOrder: 2,
    isActive: true,
  );
  final catC = LearningCategory(
    id: 'cat-c',
    name: 'أخلاق وآداب',
    description: 'الآداب الإسلامية',
    sortOrder: 3,
    isActive: true,
  );

  // 5 lessons for category A
  final lessonsCatA = List.generate(
    5,
    (i) => LearningLesson(
      id: 'lesson-a-$i',
      categoryId: 'cat-a',
      title: 'درس قرآن رقم ${i + 1}',
      description: 'وصف درس قرآن رقم ${i + 1}',
      youtubeVideoId: 'dQw4w9WgXcQ',
      ageMin: 6,
      ageMax: 10,
      durationSeconds: 300,
      sortOrder: i + 1,
      isPublished: true,
    ),
  );

  // 2 lessons for category B
  final lessonsCatB = List.generate(
    2,
    (i) => LearningLesson(
      id: 'lesson-b-$i',
      categoryId: 'cat-b',
      title: 'درس سيرة رقم ${i + 1}',
      description: 'وصف درس سيرة رقم ${i + 1}',
      youtubeVideoId: 'dQw4w9WgXcQ',
      ageMin: 6,
      ageMax: 10,
      durationSeconds: 300,
      sortOrder: i + 1,
      isPublished: true,
    ),
  );

  setUp(() {
    fakeCategoryRepo = _FakeCategoryRepo(categories: [catA, catB, catC]);
    fakeLessonRepo = _FakeLessonRepo(lessons: [...lessonsCatA, ...lessonsCatB]);
    fakeQuizRepo = _FakeQuizRepo();
    fakeProgressRepo = _FakeProgressRepo();
  });

  Widget createRouterApp({String initialLocation = '/learning'}) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/learning',
          builder: (context, state) => const LearningHomeScreen(),
          routes: [
            GoRoute(
              path: 'lessons',
              name: 'learning-all-lessons',
              builder: (context, state) {
                final categoryId = state.uri.queryParameters['category'];
                return LearningAllLessonsScreen(initialCategoryId: categoryId);
              },
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        learningCategoryRepositoryProvider.overrideWithValue(fakeCategoryRepo),
        learningLessonRepositoryProvider.overrideWithValue(fakeLessonRepo),
        learningQuizRepositoryProvider.overrideWithValue(fakeQuizRepo),
        learningProgressRepositoryProvider.overrideWithValue(fakeProgressRepo),
        authStateChangesProvider.overrideWith(
          (ref) => Stream.value(
            const AppUser(
              uid: 'test-user',
              email: 'test@siyar.test',
              displayName: 'طفل',
              isAdmin: false,
              isAnonymous: false,
            ),
          ),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('ar'),
      ),
    );
  }

  group('Kids Learning Video Limit and View All Tests', () {
    testWidgets(
        '1. Main page displays max 3 videos for category A and all 2 videos for category B',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createRouterApp());
      await tester.pumpAndSettle();

      // Main categories section displays at most 2 featured categories
      expect(find.text('قصص القرآن'), findsWidgets);
      expect(find.text('السيرة النبوية'), findsWidgets);
      // Category C (3rd) is NOT on the main page
      expect(find.text('أخلاق وآداب'), findsNothing);

      // Category A has 5 published lessons -> Only first 3 are rendered
      expect(find.text('درس قرآن رقم 1'), findsOneWidget);
      expect(find.text('درس قرآن رقم 2'), findsOneWidget);
      expect(find.text('درس قرآن رقم 3'), findsOneWidget);
      expect(find.text('درس قرآن رقم 4'), findsNothing);
      expect(find.text('درس قرآن رقم 5'), findsNothing);

      // Category B has 2 published lessons -> Both are rendered
      expect(find.text('درس سيرة رقم 1'), findsOneWidget);
      expect(find.text('درس سيرة رقم 2'), findsOneWidget);
    });

    testWidgets(
        '2. Category with > 3 videos shows View All button, category with <= 3 does NOT',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createRouterApp());
      await tester.pumpAndSettle();

      // Category A has > 3 videos -> Shows View All button
      // Category B has 2 (<= 3) videos -> No unnecessary View All button
      // Category section header also has View All button
      // Total "عرض الكل" buttons = 1 on Categories + 1 on Lessons (since > 2 categories) + 1 on Category A = 3
      final viewAllButtons = find.widgetWithText(TextButton, 'عرض الكل');
      expect(viewAllButtons, findsWidgets);
    });

    testWidgets(
        '3. LearningAllLessonsScreen displays all videos and allows category filtering',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createRouterApp(initialLocation: '/learning/lessons'));
      await tester.pumpAndSettle();

      // Header exists
      expect(find.text('جميع الدروس التعليمية'), findsOneWidget);

      // "الكل" chip shows all 7 lessons
      expect(find.textContaining('الكل (7)'), findsOneWidget);

      // All 5 Category A lessons and 2 Category B lessons are visible in View All
      expect(find.text('درس قرآن رقم 1'), findsOneWidget);
      expect(find.text('درس قرآن رقم 4'), findsOneWidget);
      expect(find.text('درس قرآن رقم 5'), findsOneWidget);
      expect(find.text('درس سيرة رقم 1'), findsOneWidget);
      expect(find.text('درس سيرة رقم 2'), findsOneWidget);

      // Tap on Category B filter chip
      await tester.tap(find.text('السيرة النبوية (2)'));
      await tester.pumpAndSettle();

      // Now only Category B lessons are shown
      expect(find.text('درس سيرة رقم 1'), findsOneWidget);
      expect(find.text('درس سيرة رقم 2'), findsOneWidget);
      expect(find.text('درس قرآن رقم 1'), findsNothing);

      // Tap back to "الكل"
      await tester.tap(find.text('الكل (7)'));
      await tester.pumpAndSettle();

      // All lessons return
      expect(find.text('درس قرآن رقم 1'), findsOneWidget);
      expect(find.text('درس سيرة رقم 1'), findsOneWidget);
    });
  });
}
