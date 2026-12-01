import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../achievements/presentation/achievements_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/learning_category.dart';
import '../domain/learning_lesson.dart';
import '../domain/learning_quiz.dart';
import '../domain/quiz_question.dart';
import '../domain/user_learning_progress.dart';

export '../../../core/sync/sync_providers.dart'
    show
        learningProgressRepositoryProvider,
        learningCategoryRepositoryProvider,
        learningLessonRepositoryProvider,
        learningQuizRepositoryProvider;

/// Reactive stream provider for a specific lesson's progress for the active user.
final userLearningProgressProvider =
    StreamProvider.family<UserLearningProgress?, String>((ref, lessonId) {
      final authState = ref.watch(authStateChangesProvider);
      final user = authState.asData?.value;
      if (user == null) {
        return Stream.value(null);
      }
      final repo = ref.watch(learningProgressRepositoryProvider);
      return repo.watchProgress(user.uid, lessonId);
    });

/// Reactive stream provider for all learning progress records of the active user.
final allUserLearningProgressProvider =
    StreamProvider<List<UserLearningProgress>>((ref) {
      final authState = ref.watch(authStateChangesProvider);
      final user = authState.asData?.value;
      if (user == null) {
        return Stream.value(const []);
      }
      final repo = ref.watch(learningProgressRepositoryProvider);
      return repo.watchAllProgress(user.uid);
    });

/// Derived provider exposing the total count of fully completed lessons for the active user.
final completedLearningLessonsCountProvider = Provider<int>((ref) {
  final progressAsync = ref.watch(allUserLearningProgressProvider);
  final list = progressAsync.asData?.value ?? const [];
  return list.where((p) => p.isFullyCompleted).length;
});

/// Reactive stream provider for all active educational categories.
final activeLearningCategoriesProvider =
    StreamProvider<List<LearningCategory>>((ref) {
      final repo = ref.watch(learningCategoryRepositoryProvider);
      return repo.watchActiveCategories();
    });

/// Reactive stream provider for all published lessons.
final publishedLearningLessonsProvider =
    StreamProvider<List<LearningLesson>>((ref) {
      final repo = ref.watch(learningLessonRepositoryProvider);
      return repo.watchPublishedLessons();
    });

/// Reactive stream provider for published lessons filtered by [categoryId].
final lessonsByCategoryProvider =
    StreamProvider.family<List<LearningLesson>, String>((ref, categoryId) {
      final repo = ref.watch(learningLessonRepositoryProvider);
      return repo.watchLessonsByCategory(categoryId);
    });

/// Reactive stream provider for a lesson's quiz.
final quizForLessonProvider =
    StreamProvider.family<LearningQuiz?, String>((ref, lessonId) {
      final repo = ref.watch(learningQuizRepositoryProvider);
      return repo.watchQuizByLessonId(lessonId);
    });

/// Reactive stream provider for questions of a given [quizId].
final questionsForQuizProvider =
    StreamProvider.family<List<QuizQuestion>, String>((ref, quizId) {
      final repo = ref.watch(learningQuizRepositoryProvider);
      return repo.watchQuestionsForQuiz(quizId);
    });

/// Asynchronously fetches an individual category by [categoryId].
final learningCategoryByIdProvider =
    FutureProvider.family<LearningCategory?, String>((ref, categoryId) async {
      final repo = ref.watch(learningCategoryRepositoryProvider);
      return repo.getCategoryById(categoryId);
    });

/// Asynchronously fetches an individual lesson by [lessonId].
final learningLessonByIdProvider =
    FutureProvider.family<LearningLesson?, String>((ref, lessonId) async {
      final repo = ref.watch(learningLessonRepositoryProvider);
      return repo.getLessonById(lessonId);
    });

/// Controller handling learning progress mutations for the active user.
class LearningProgressController {
  final Ref _ref;

  LearningProgressController(this._ref);

  /// Marks video completed for [lessonId] for the currently active user session.
  ///
  /// If the active session is unauthenticated, an anonymous guest session is
  /// established seamlessly so progress persistence and quiz unlocking function correctly.
  Future<void> markLessonVideoCompleted(String lessonId) async {
    var user = _ref.read(authStateChangesProvider).asData?.value;
    if (user == null) {
      user = await ensureActiveUserSession(_ref);
      if (user == null) {
        return;
      }
    }

    final repo = _ref.read(learningProgressRepositoryProvider);
    await repo.markVideoCompleted(user.uid, lessonId);
    await _ref.read(achievementsEvaluationServiceProvider).evaluateAndPersist();
  }
}

final learningProgressControllerProvider =
    Provider<LearningProgressController>((ref) {
  return LearningProgressController(ref);
});

