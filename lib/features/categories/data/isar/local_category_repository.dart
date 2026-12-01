import 'package:isar/isar.dart';

import '../../domain/category.dart';
import '../../domain/category_repository.dart';
import 'isar_category.dart';

/// Local Isar implementation of [CategoryRepository].
class LocalCategoryRepository implements CategoryRepository {
  final Isar _isar;

  LocalCategoryRepository(this._isar);

  @override
  Future<List<Category>> getActiveCategories() async {
    final results = await _isar.isarCategorys
        .filter()
        .isActiveEqualTo(true)
        .sortBySortOrder()
        .findAll();

    return results.map(IsarCategoryMapper.toDomain).toList();
  }

  @override
  Future<Category?> getCategoryById(String id) async {
    final result = await _isar.isarCategorys
        .filter()
        .categoryIdEqualTo(id)
        .findFirst();

    return result != null ? IsarCategoryMapper.toDomain(result) : null;
  }

  @override
  Stream<List<Category>> watchActiveCategories() {
    return _isar.isarCategorys
        .filter()
        .isActiveEqualTo(true)
        .sortBySortOrder()
        .watch(fireImmediately: true)
        .map((list) => list.map(IsarCategoryMapper.toDomain).toList());
  }

  /// Bulk upsert for offline caching.
  Future<void> saveCategories(List<Category> categories) async {
    if (categories.isEmpty) return;
    final existingCats = await _isar.isarCategorys.where().findAll();
    final existingMap = <String, IsarCategory>{
      for (final c in existingCats) c.categoryId: c,
    };

    final toUpsert = <IsarCategory>[];
    for (final cat in categories) {
      final isarModel = IsarCategoryMapper.toIsar(cat);
      final existing = existingMap[cat.id];
      if (existing != null) {
        isarModel.id = existing.id;
      }
      toUpsert.add(isarModel);
    }

    await _isar.writeTxn(() async {
      await _isar.isarCategorys.putAll(toUpsert);
    });
  }

  /// Atomically saves authoritative active categories and reconciles local state:
  /// - Any incoming category is upserted with [isActive = true].
  /// - Any existing local category that was previously marked [isActive == true]
  ///   but is absent from [activeCategories] is immediately marked [isActive = false].
  /// - If [activeCategories] is empty, all currently active categories are deactivated.
  /// - All operations occur in a single atomic [writeTxn] using [putAll] for fast convergence.
  Future<void> saveAndReconcileActiveCategories(List<Category> activeCategories) async {
    final existingCats = await _isar.isarCategorys.where().findAll();
    final existingMap = <String, IsarCategory>{
      for (final c in existingCats) c.categoryId: c,
    };

    final incomingIds = <String>{};
    final toUpsert = <IsarCategory>[];

    for (final cat in activeCategories) {
      incomingIds.add(cat.id);
      final isarModel = IsarCategoryMapper.toIsar(cat);
      final existing = existingMap[cat.id];
      if (existing != null) {
        isarModel.id = existing.id;
      }
      isarModel.isActive = true;
      toUpsert.add(isarModel);
    }

    final toDeactivate = <IsarCategory>[];
    for (final existing in existingCats) {
      if (existing.isActive && !incomingIds.contains(existing.categoryId)) {
        existing.isActive = false;
        toDeactivate.add(existing);
      }
    }

    await _isar.writeTxn(() async {
      if (toUpsert.isNotEmpty) {
        await _isar.isarCategorys.putAll(toUpsert);
      }
      if (toDeactivate.isNotEmpty) {
        await _isar.isarCategorys.putAll(toDeactivate);
      }
    });
  }

  /// Get all local category IDs for reconciliation.
  Future<List<String>> getAllCategoryIds() async {
    final results = await _isar.isarCategorys.where().findAll();
    return results.map((c) => c.categoryId).toList();
  }

  /// Delete categories by IDs for remote deletion reconciliation.
  Future<void> deleteCategories(List<String> ids) async {
    await _isar.writeTxn(() async {
      for (final id in ids) {
        final existing = await _isar.isarCategorys
            .filter()
            .categoryIdEqualTo(id)
            .findFirst();
        if (existing != null) {
          await _isar.isarCategorys.delete(existing.id);
        }
      }
    });
  }
}
