import 'learning_category.dart';

/// Contract for accessing and querying educational categories.
abstract class LearningCategoryRepository {
  /// Fetches all currently active categories ordered by `sortOrder`.
  Future<List<LearningCategory>> getActiveCategories();

  /// Fetches a specific category by its unique [id].
  Future<LearningCategory?> getCategoryById(String id);

  /// Streams real-time updates of active categories.
  Stream<List<LearningCategory>> watchActiveCategories();
}
