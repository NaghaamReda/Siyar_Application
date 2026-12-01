import 'learning_quiz.dart';
import 'quiz_question.dart';

/// Contract for accessing quizzes and quiz questions.
abstract class LearningQuizRepository {
  /// Fetches the quiz linked to a specific [lessonId].
  Future<LearningQuiz?> getQuizByLessonId(String lessonId);

  /// Fetches an individual quiz by its [quizId].
  Future<LearningQuiz?> getQuizById(String quizId);

  /// Fetches the ordered list of questions belonging to [quizId].
  Future<List<QuizQuestion>> getQuestionsForQuiz(String quizId);

  /// Streams real-time updates for a lesson's quiz.
  Stream<LearningQuiz?> watchQuizByLessonId(String lessonId);

  /// Streams real-time updates for questions of a given [quizId].
  Stream<List<QuizQuestion>> watchQuestionsForQuiz(String quizId);
}
