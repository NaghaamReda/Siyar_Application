import 'user_learning_progress.dart';

/// Contract for reading, watching, and mutating user learning progress.
abstract class LearningProgressRepository {
  /// Fetches progress for a specific user and lesson.
  Future<UserLearningProgress?> getProgress(String uid, String lessonId);

  /// Fetches all learning progress records for a user.
  Future<List<UserLearningProgress>> getAllProgress(String uid);

  /// Fetches all fully completed lessons (video + quiz) for a user.
  Future<List<UserLearningProgress>> getCompletedProgress(String uid);

  /// Persists a progress record ensuring user isolation and monotonic properties.
  Future<void> saveProgress(String uid, UserLearningProgress progress);

  /// Convenience mutation: marks video watched/completed for [lessonId].
  Future<void> markVideoCompleted(
    String uid,
    String lessonId, {
    DateTime? timestamp,
  });

  /// Convenience mutation: records quiz completion and score for [lessonId].
  Future<void> recordQuizResult(
    String uid,
    String lessonId, {
    required int score,
    DateTime? timestamp,
  });

  /// Streams real-time progress for a specific lesson.
  Stream<UserLearningProgress?> watchProgress(String uid, String lessonId);

  /// Streams all progress records for a specific user.
  Stream<List<UserLearningProgress>> watchAllProgress(String uid);
}
