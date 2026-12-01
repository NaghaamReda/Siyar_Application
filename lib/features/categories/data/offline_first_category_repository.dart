import 'dart:async';

import '../domain/category.dart';
import '../domain/category_repository.dart';
import 'firestore/firestore_category_repository.dart';
import 'isar/local_category_repository.dart';

/// Offline-first implementation of [CategoryRepository].
class OfflineFirstCategoryRepository implements CategoryRepository {
  final LocalCategoryRepository localRepo;
  final FirestoreCategoryRepository? remoteRepo;

  StreamSubscription<List<Category>>? _remoteCategoriesSub;

  OfflineFirstCategoryRepository({required this.localRepo, this.remoteRepo});

  @override
  Future<List<Category>> getActiveCategories() async {
    final localCats = await localRepo.getActiveCategories();
    final remote = remoteRepo;
    if (remote == null) return localCats;

    if (localCats.isEmpty) {
      try {
        final remoteCats = await remote.getActiveCategories();
        if (remoteCats.isNotEmpty) {
          await localRepo.saveAndReconcileActiveCategories(remoteCats);
        }
        return remoteCats;
      } catch (_) {}
      return localCats;
    } else {
      _startRemoteCategoriesListener();
      return localCats;
    }
  }

  @override
  Future<Category?> getCategoryById(String id) async {
    final localCat = await localRepo.getCategoryById(id);
    final remote = remoteRepo;
    if (remote == null) return localCat;

    if (localCat == null) {
      try {
        final remoteCat = await remote.getCategoryById(id);
        if (remoteCat != null) {
          await localRepo.saveCategories([remoteCat]);
        }
        return remoteCat;
      } catch (_) {}
      return null;
    } else {
      unawaited(_refreshCategory(remote, id));
      return localCat;
    }
  }

  Future<void> _refreshCategory(
    FirestoreCategoryRepository remote,
    String id,
  ) async {
    try {
      final remoteCat = await remote.getCategoryById(id);
      if (remoteCat != null) {
        await localRepo.saveCategories([remoteCat]);
      }
    } catch (_) {}
  }

  @override
  Stream<List<Category>> watchActiveCategories() {
    _startRemoteCategoriesListener();
    return localRepo.watchActiveCategories();
  }

  List<Category>? _pendingCategoriesSnapshot;
  bool _isSyncingCategories = false;

  void _handleRemoteCategories(List<Category> remoteCategories) {
    if (remoteCategories.isEmpty) return;
    _pendingCategoriesSnapshot = remoteCategories;
    if (_isSyncingCategories) return;
    _processPendingCategories();
  }

  Future<void> _processPendingCategories() async {
    _isSyncingCategories = true;
    try {
      while (_pendingCategoriesSnapshot != null) {
        final current = _pendingCategoriesSnapshot!;
        _pendingCategoriesSnapshot = null;
        await localRepo.saveAndReconcileActiveCategories(current);
      }
    } catch (_) {
      // Gracefully prevent unhandled errors from breaking the stream
    } finally {
      _isSyncingCategories = false;
    }
  }

  void _startRemoteCategoriesListener() {
    final remote = remoteRepo;
    if (remote == null || _remoteCategoriesSub != null) return;
    try {
      _remoteCategoriesSub = remote.watchActiveCategories().listen(
        _handleRemoteCategories,
        onError: (_) {},
      );
    } catch (_) {}
  }

  void dispose() {
    _remoteCategoriesSub?.cancel();
    _remoteCategoriesSub = null;
    _pendingCategoriesSnapshot = null;
    _isSyncingCategories = false;
  }
}
