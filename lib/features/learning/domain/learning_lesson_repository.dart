import 'learning_lesson.dart';

/// Contract for accessing and querying educational lessons.
abstract class LearningLessonRepository {
  /// Fetches all published lessons with optional pagination.
  Future<List<LearningLesson>> getPublishedLessons({int? limit, int? offset});

  /// Fetches published lessons under a specific [categoryId] ordered by `sortOrder`.
  Future<List<LearningLesson>> getLessonsByCategory(String categoryId);

  /// Fetches an individual lesson by its unique [id].
  Future<LearningLesson?> getLessonById(String id);

  /// Streams real-time updates of all published lessons.
  Stream<List<LearningLesson>> watchPublishedLessons();

  /// Streams real-time updates of published lessons under a specific [categoryId].
  Stream<List<LearningLesson>> watchLessonsByCategory(String categoryId);
}
