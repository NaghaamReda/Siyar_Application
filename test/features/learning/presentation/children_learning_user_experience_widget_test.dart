import 'dart:async';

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
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/learning_providers.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_categories_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_category_lessons_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_home_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/screens/learning_lesson_detail_screen.dart';
import 'package:siyar_al_sahaba/features/learning/presentation/widgets/learning_video_player.dart';

class _FakeCategoryRepo implements LearningCategoryRepository {
  List<LearningCategory> categories;

  _FakeCategoryRepo({required this.categories});

  @override
  Future<List<LearningCategory>> getActiveCategories() async {
    return categories.where((c) => c.isActive).toList();
  }

  @override
  Future<LearningCategory?> getCategoryById(String id) async {
    return categories.where((c) => c.id == id).firstOrNull;
  }

  @override
  Stream<List<LearningCategory>> watchActiveCategories() {
    return Stream.value(categories.where((c) => c.isActive).toList());
  }
}

class _FakeLessonRepo implements LearningLessonRepository {
  List<LearningLesson> lessons;

  _FakeLessonRepo({required this.lessons});

  @override
  Future<List<LearningLesson>> getPublishedLessons({int? limit, int? offset}) async {
    return lessons.where((l) => l.isPublished).toList();
  }

  @override
  Future<List<LearningLesson>> getLessonsByCategory(String categoryId) async {
    return lessons
        .where((l) => l.categoryId == categoryId && l.isPublished)
        .toList();
  }

  @override
  Future<LearningLesson?> getLessonById(String id) async {
    return lessons.where((l) => l.id == id).firstOrNull;
  }

  @override
  Stream<List<LearningLesson>> watchPublishedLessons() {
    return Stream.value(lessons.where((l) => l.isPublished).toList());
  }

  @override
  Stream<List<LearningLesson>> watchLessonsByCategory(String categoryId) {
    return Stream.value(
      lessons.where((l) => l.categoryId == categoryId && l.isPublished).toList(),
    );
  }
}

class _FakeQuizRepo implements LearningQuizRepository {
  List<LearningQuiz> quizzes;
  final Map<String, List<QuizQuestion>> questionsMap = const {};

  _FakeQuizRepo({
    required this.quizzes,
  });

  @override
  Future<LearningQuiz?> getQuizById(String id) async {
    return quizzes.where((q) => q.id == id).firstOrNull;
  }

  @override
  Future<LearningQuiz?> getQuizByLessonId(String lessonId) async {
    return quizzes.where((q) => q.lessonId == lessonId).firstOrNull;
  }

  @override
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId) async {
    return questionsMap[quizId] ?? const [];
  }

  @override
  Stream<LearningQuiz?> watchQuizByLessonId(String lessonId) {
    return Stream.value(quizzes.where((q) => q.lessonId == lessonId).firstOrNull);
  }

  @override
  Stream<List<QuizQuestion>> watchQuestionsForQuiz(String quizId) {
    return Stream.value(questionsMap[quizId] ?? const []);
  }
}

class _FakeProgressRepo implements LearningProgressRepository {
  final Map<String, UserLearningProgress> _store = {};
  final StreamController<Map<String, UserLearningProgress>> _controller =
      StreamController<Map<String, UserLearningProgress>>.broadcast();

  String _key(String uid, String lessonId) => '$uid::$lessonId';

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
        .where((p) => p.userId == uid && p.isFullyCompleted)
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

void main() {
  late _FakeCategoryRepo fakeCategoryRepo;
  late _FakeLessonRepo fakeLessonRepo;
  late _FakeQuizRepo fakeQuizRepo;
  late _FakeProgressRepo fakeProgressRepo;

  const testUser = AppUser(
    uid: 'user-123',
    email: 'child@siyar.test',
    displayName: 'أحمد الصغير',
    isAdmin: false,
    isAnonymous: false,
  );

  setUp(() {
    fakeCategoryRepo = _FakeCategoryRepo(
      categories: [
        LearningCategory(
          id: 'cat-quran',
          name: 'قصص القرآن للأطفال',
          description: 'قصص مباركة من كتاب الله',
          sortOrder: 1,
          isActive: true,
        ),
        LearningCategory(
          id: 'cat-prophet',
          name: 'السيرة النبوية للأطفال',
          description: 'قبسات عطرة من حياة النبي ﷺ',
          sortOrder: 2,
          isActive: true,
        ),
        LearningCategory(
          id: 'cat-inactive',
          name: 'تصنيف معطل للتجربة',
          description: 'لا يجب أن يظهر للأطفال',
          sortOrder: 3,
          isActive: false,
        ),
      ],
    );

    fakeLessonRepo = _FakeLessonRepo(
      lessons: [
        LearningLesson(
          id: 'lesson-elephant',
          title: 'قصة أصحاب الفيل',
          description: 'كيف حمت قدرة الله الكعبة المشرفة من جيش أبرهة',
          categoryId: 'cat-quran',
          ageMin: 6,
          ageMax: 10,
          youtubeVideoId: 'dQw4w9WgXcQ',
          durationSeconds: 320,
          quizId: 'quiz-elephant',
          isPublished: true,
          sortOrder: 1,
        ),
        LearningLesson(
          id: 'lesson-hijra',
          title: 'رحلة الهجرة النبوية',
          description: 'أحداث الهجرة المباركة من مكة إلى المدينة المنورة',
          categoryId: 'cat-prophet',
          ageMin: 8,
          ageMax: 12,
          youtubeVideoId: '9bZkp7q19f0',
          durationSeconds: 450,
          quizId: 'quiz-hijra',
          isPublished: true,
          sortOrder: 2,
        ),
        LearningLesson(
          id: 'lesson-draft',
          title: 'درس مسودة غير منشور',
          description: 'مسودة لا يجب أن تظهر للمستخدم العادي',
          categoryId: 'cat-quran',
          ageMin: 6,
          ageMax: 8,
          youtubeVideoId: 'abcdefghijk',
          isPublished: false,
          sortOrder: 3,
        ),
      ],
    );

    fakeQuizRepo = _FakeQuizRepo(
      quizzes: [
        LearningQuiz(
          id: 'quiz-elephant',
          lessonId: 'lesson-elephant',
          title: 'اختبار قصة أصحاب الفيل',
          passingScore: 8,
        ),
      ],
    );

    fakeProgressRepo = _FakeProgressRepo();
  });

  Widget createTestWidget(
    Widget child, {
    AppUser? user = testUser,
  }) {
    return ProviderScope(
      overrides: [
        learningCategoryRepositoryProvider.overrideWithValue(fakeCategoryRepo),
        learningLessonRepositoryProvider.overrideWithValue(fakeLessonRepo),
        learningQuizRepositoryProvider.overrideWithValue(fakeQuizRepo),
        learningProgressRepositoryProvider.overrideWithValue(fakeProgressRepo),
        authStateChangesProvider.overrideWith((ref) => Stream.value(user)),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      ),
    );
  }

  group("Children's Learning User Experience Widget Tests", () {
    testWidgets('1. LearningHomeScreen loads with Arabic header and intro banner', (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestWidget(const LearningHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('تعلم الأطفال'), findsWidgets);
      expect(find.text('نتعلم ونستمتع بقصص ومعلومات إسلامية بطريقة بسيطة'), findsOneWidget);
      expect(find.text('التصنيفات التعليمية'), findsOneWidget);
      expect(find.text('الدروس التعليمية المتاحة'), findsOneWidget);
    });

    testWidgets('2. LearningHomeScreen displays active categories and published lessons, hiding inactive and unpublished', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestWidget(const LearningHomeScreen()));
      await tester.pumpAndSettle();

      // Active categories shown
      expect(find.text('قصص القرآن للأطفال'), findsWidgets);
      expect(find.text('السيرة النبوية للأطفال'), findsWidgets);

      // Inactive category hidden
      expect(find.text('تصنيف معطل للتجربة'), findsNothing);

      // Published lessons shown
      expect(find.text('قصة أصحاب الفيل'), findsOneWidget);
      expect(find.text('رحلة الهجرة النبوية'), findsOneWidget);

      // Unpublished draft hidden
      expect(find.text('درس مسودة غير منشور'), findsNothing);
    });

    testWidgets('3. LearningHomeScreen handles empty lessons state gracefully', (tester) async {
      fakeLessonRepo = _FakeLessonRepo(lessons: []);

      await tester.pumpWidget(createTestWidget(const LearningHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('لا توجد دروس متاحة حاليًا'), findsOneWidget);
    });

    testWidgets('4. LearningCategoriesScreen displays active categories and hides inactive', (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestWidget(const LearningCategoriesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('التصنيفات التعليمية للأطفال'), findsOneWidget);
      expect(find.text('قصص القرآن للأطفال'), findsOneWidget);
      expect(find.text('السيرة النبوية للأطفال'), findsOneWidget);
      expect(find.text('تصنيف معطل للتجربة'), findsNothing);
    });

    testWidgets('5. LearningCategoryLessonsScreen displays category lessons and filters out unpublished', (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        createTestWidget(
          const LearningCategoryLessonsScreen(categoryId: 'cat-quran'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('قصص القرآن للأطفال'), findsWidgets);
      expect(find.text('قصة أصحاب الفيل'), findsOneWidget);
      // Draft lesson in cat-quran is hidden
      expect(find.text('درس مسودة غير منشور'), findsNothing);
    });

    testWidgets('6. LearningCategoryLessonsScreen displays not-found state for invalid or inactive category', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const LearningCategoryLessonsScreen(categoryId: 'cat-non-existent'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('عذراً، هذا التصنيف التعليمي غير متاح حالياً.'), findsOneWidget);
      expect(find.text('العودة لكافة التصنيفات'), findsOneWidget);
    });

    testWidgets('7. LearningLessonDetailScreen renders lesson header, age range, video area container, and quiz CTA', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        createTestWidget(
          const LearningLessonDetailScreen(lessonId: 'lesson-elephant'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('قصة أصحاب الفيل'), findsWidgets);
      expect(find.text('الفئة: 6–10 سنة'), findsOneWidget);
      expect(find.byType(LearningVideoPlayer), findsOneWidget);
      expect(find.text('اختبار قصة أصحاب الفيل'), findsOneWidget);
      expect(find.text('شاهد الفيديو كاملًا لفتح الاختبار'), findsWidgets);
    });

    testWidgets('8. LearningLessonDetailScreen handles invalid lesson with not-found state', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const LearningLessonDetailScreen(lessonId: 'lesson-unknown'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('هذا الدرس غير متاح حالياً.'), findsOneWidget);
      expect(find.text('العودة لتعلم الأطفال'), findsOneWidget);
    });

    testWidgets('9. Reactive progress: marking video completed updates UI immediately', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        createTestWidget(
          const LearningLessonDetailScreen(lessonId: 'lesson-elephant'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('شاهد الفيديو كاملًا لفتح الاختبار'), findsWidgets);

      // Simulate video completion via progress repo
      await fakeProgressRepo.markVideoCompleted('user-123', 'lesson-elephant');
      await tester.pumpAndSettle();

      // Reactive stream updates UI to watched status and unlocks quiz button
      expect(find.text('✓ تمت مشاهدة الدرس'), findsOneWidget);
      expect(find.text('ابدأ الاختبار'), findsOneWidget);
    });

    testWidgets('10. Quiz entry CTA is visible and unlocked after video completion', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Pre-mark video completed to unlock quiz CTA
      await fakeProgressRepo.markVideoCompleted('user-123', 'lesson-elephant');

      await tester.pumpWidget(
        createTestWidget(
          const LearningLessonDetailScreen(lessonId: 'lesson-elephant'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ابدأ الاختبار'), findsOneWidget);
    });

    testWidgets('11. Responsive layout works on small mobile screen (360px) without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestWidget(const LearningHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('تعلم الأطفال'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
