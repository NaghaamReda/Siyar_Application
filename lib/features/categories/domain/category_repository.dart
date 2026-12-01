import 'category.dart';

/// Abstract contract for retrieving companion categories.
abstract class CategoryRepository {
  /// Fetches all active categories ordered by [Category.sortOrder].
  Future<List<Category>> getActiveCategories();

  /// Retrieves a specific category by canonical token.
  Future<Category?> getCategoryById(String id);

  /// Real-time stream of active categories.
  Stream<List<Category>> watchActiveCategories();
}
