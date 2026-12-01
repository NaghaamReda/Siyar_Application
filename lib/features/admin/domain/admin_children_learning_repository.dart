import '../../learning/domain/learning_category.dart';
import '../../learning/domain/learning_lesson.dart';
import '../../learning/domain/learning_quiz.dart';
import '../../learning/domain/quiz_question.dart';

/// Metrics summary for Children's Learning Admin Dashboard.
typedef ChildrenLearningMetrics = ({
  int totalCategories,
  int activeCategories,
  int totalLessons,
  int publishedLessons,
  int draftLessons,
  int totalQuizzes,
  int totalQuestions,
});

/// Administrative repository interface for managing Children's Learning content
/// (Categories, Lessons, Quizzes, and Questions) with authoritative audit logging.
abstract class AdminChildrenLearningRepository {
  // Metrics
  Future<ChildrenLearningMetrics> getMetrics();

  // Category Operations
  Future<List<LearningCategory>> getAllCategories();
  Future<LearningCategory?> getCategoryById(String id);
  Future<void> saveCategory(
    LearningCategory category, {
    required String actorUid,
    required String actorEmail,
  });
  Future<void> setCategoryActive(
    String categoryId,
    bool isActive, {
    required String actorUid,
    required String actorEmail,
  });
  Future<void> reorderCategories(
    List<String> orderedIds, {
    required String actorUid,
    required String actorEmail,
  });
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  });

  // Lesson Operations
  Future<List<LearningLesson>> getAllLessons();
  Future<LearningLesson?> getLessonById(String id);
  Future<void> saveLesson(
    LearningLesson lesson, {
    required String actorUid,
    required String actorEmail,
  });
  Future<void> setLessonPublishStatus(
    String lessonId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  });
  Future<void> deleteLesson(
    String lessonId, {
    required String actorUid,
    required String actorEmail,
  });

  // Quiz & Question Operations
  Future<List<LearningQuiz>> getAllQuizzes();
  Future<LearningQuiz?> getQuizByLessonId(String lessonId);
  Future<LearningQuiz?> getQuizById(String quizId);
  Future<void> saveQuiz(
    LearningQuiz quiz, {
    required String actorUid,
    required String actorEmail,
  });
  Future<void> deleteQuiz(
    String quizId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches quiz questions with their authorized answer keys for administrative view.
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId);

  /// Saves a question, updating public question content and the protected answers subcollection.
  Future<void> saveQuestion(
    String quizId,
    QuizQuestion question, {
    required String actorUid,
    required String actorEmail,
  });

  /// Deletes a question and its corresponding answer key.
  Future<void> deleteQuestion(
    String quizId,
    String questionId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Reorders questions within a quiz.
  Future<void> reorderQuestions(
    String quizId,
    List<String> orderedQuestionIds, {
    required String actorUid,
    required String actorEmail,
  });
}
