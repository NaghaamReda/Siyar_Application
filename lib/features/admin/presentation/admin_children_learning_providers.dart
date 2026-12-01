import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../learning/domain/learning_category.dart';
import '../../learning/domain/learning_lesson.dart';
import '../../learning/domain/learning_quiz.dart';
import '../../learning/domain/lesson_publish_validator.dart';
import '../../learning/domain/quiz_question.dart';
import '../data/firestore_admin_children_learning_repository.dart';
import '../domain/admin_children_learning_repository.dart';
import 'admin_providers.dart';

/// Provider for [AdminChildrenLearningRepository].
final adminChildrenLearningRepositoryProvider =
    Provider<AdminChildrenLearningRepository>((ref) {
  return FirestoreAdminChildrenLearningRepository();
});

/// Metrics for Children's Learning
final adminLearningMetricsProvider =
    AsyncNotifierProvider<AdminLearningMetricsNotifier, ChildrenLearningMetrics>(
  AdminLearningMetricsNotifier.new,
);

class AdminLearningMetricsNotifier
    extends AsyncNotifier<ChildrenLearningMetrics> {
  @override
  Future<ChildrenLearningMetrics> build() async {
    final repo = ref.watch(adminChildrenLearningRepositoryProvider);
    return repo.getMetrics();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(adminChildrenLearningRepositoryProvider);
      return repo.getMetrics();
    });
  }
}

/// Categories Manager
final adminLearningCategoriesProvider =
    AsyncNotifierProvider<AdminLearningCategoriesNotifier, List<LearningCategory>>(
  AdminLearningCategoriesNotifier.new,
);

class AdminLearningCategoriesNotifier
    extends AsyncNotifier<List<LearningCategory>> {
  @override
  Future<List<LearningCategory>> build() async {
    final repo = ref.watch(adminChildrenLearningRepositoryProvider);
    return repo.getAllCategories();
  }

  Future<void> saveCategory(LearningCategory category) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveCategory(
      category,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }

  Future<void> setCategoryActive(String categoryId, bool isActive) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.setCategoryActive(
      categoryId,
      isActive,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }

  Future<void> reorderCategories(List<String> orderedIds) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.reorderCategories(
      orderedIds,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
  }

  Future<void> deleteCategory(String categoryId) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteCategory(
      categoryId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }
}

/// Lessons Manager
final adminLearningLessonsProvider =
    AsyncNotifierProvider<AdminLearningLessonsNotifier, List<LearningLesson>>(
  AdminLearningLessonsNotifier.new,
);

class AdminLearningLessonsNotifier extends AsyncNotifier<List<LearningLesson>> {
  @override
  Future<List<LearningLesson>> build() async {
    final repo = ref.watch(adminChildrenLearningRepositoryProvider);
    return repo.getAllLessons();
  }

  Future<void> saveLesson(LearningLesson lesson) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveLesson(
      lesson,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }

  Future<void> setPublishStatus(String lessonId, bool isPublished) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.setLessonPublishStatus(
      lessonId,
      isPublished,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }

  Future<void> deleteLesson(String lessonId) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteLesson(
      lessonId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }
}

/// Quizzes Manager
final adminLearningQuizzesProvider =
    AsyncNotifierProvider<AdminLearningQuizzesNotifier, List<LearningQuiz>>(
  AdminLearningQuizzesNotifier.new,
);

class AdminLearningQuizzesNotifier extends AsyncNotifier<List<LearningQuiz>> {
  @override
  Future<List<LearningQuiz>> build() async {
    final repo = ref.watch(adminChildrenLearningRepositoryProvider);
    return repo.getAllQuizzes();
  }

  Future<void> saveQuiz(LearningQuiz quiz) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveQuiz(
      quiz,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }

  Future<void> deleteQuiz(String quizId) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteQuiz(
      quizId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }
}

/// Quiz Questions Provider Family
final adminQuizQuestionsProvider =
    FutureProvider.family<List<QuizQuestion>, String>((ref, quizId) async {
  final repo = ref.watch(adminChildrenLearningRepositoryProvider);
  return repo.getQuestionsForQuiz(quizId);
});

/// Quiz question mutations helper provider
final adminQuizQuestionOpsProvider = Provider<AdminQuizQuestionOps>((ref) {
  return AdminQuizQuestionOps(ref);
});

class AdminQuizQuestionOps {
  final Ref ref;

  AdminQuizQuestionOps(this.ref);

  Future<void> saveQuestion(String quizId, QuizQuestion question) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveQuestion(
      quizId,
      question,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidate(adminQuizQuestionsProvider(quizId));
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }

  Future<void> deleteQuestion(String quizId, String questionId) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteQuestion(
      quizId,
      questionId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidate(adminQuizQuestionsProvider(quizId));
    ref.read(adminLearningMetricsProvider.notifier).refresh();
  }

  Future<void> reorderQuestions(String quizId, List<String> orderedIds) async {
    final repo = ref.read(adminChildrenLearningRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.reorderQuestions(
      quizId,
      orderedIds,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidate(adminQuizQuestionsProvider(quizId));
  }
}

/// Evaluator provider checking publish readiness for a lesson
final lessonPublishValidationProvider =
    FutureProvider.family<LessonPublishValidationResult, LearningLesson>(
        (ref, lesson) async {
  final repo = ref.watch(adminChildrenLearningRepositoryProvider);
  final categories = await ref.watch(adminLearningCategoriesProvider.future);
  final category = categories.where((c) => c.id == lesson.categoryId).firstOrNull;

  LearningQuiz? quiz;
  List<QuizQuestion>? questions;

  if (lesson.quizId != null && lesson.quizId!.isNotEmpty) {
    quiz = await repo.getQuizById(lesson.quizId!);
    if (quiz != null) {
      questions = await repo.getQuestionsForQuiz(quiz.id);
    }
  } else {
    quiz = await repo.getQuizByLessonId(lesson.id);
    if (quiz != null) {
      questions = await repo.getQuestionsForQuiz(quiz.id);
    }
  }

  const validator = LessonPublishValidator();
  return validator.validate(
    lesson: lesson,
    category: category,
    quiz: quiz,
    questions: questions,
  );
});
