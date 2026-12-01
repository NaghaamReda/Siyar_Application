import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/learning_category.dart';
import '../../domain/learning_category_repository.dart';
import 'learning_category_dto.dart';

/// Firestore implementation for [LearningCategoryRepository].
class FirestoreLearningCategoryRepository implements LearningCategoryRepository {
  final FirebaseFirestore _firestore;

  FirestoreLearningCategoryRepository([FirebaseFirestore? firestore])
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('children_learning_categories');

  @override
  Future<List<LearningCategory>> getActiveCategories() async {
    final snap = await _collection
        .where('isActive', isEqualTo: true)
        .orderBy('sortOrder')
        .get();

    return snap.docs.map(LearningCategoryDto.fromSnapshot).toList();
  }

  @override
  Future<LearningCategory?> getCategoryById(String id) async {
    final doc = await _collection.doc(id).get();
    return doc.exists ? LearningCategoryDto.fromSnapshot(doc) : null;
  }

  @override
  Stream<List<LearningCategory>> watchActiveCategories() {
    return _collection
        .where('isActive', isEqualTo: true)
        .orderBy('sortOrder')
        .snapshots()
        .map(
          (snap) => snap.docs.map(LearningCategoryDto.fromSnapshot).toList(),
        );
  }

  /// Admin mutation: creates or updates a category.
  Future<void> saveCategory(LearningCategory category) async {
    await _collection.doc(category.id).set(
      LearningCategoryDto.toMap(category),
      SetOptions(merge: true),
    );
  }

  /// Admin mutation: deletes a category by [id].
  Future<void> deleteCategory(String id) async {
    await _collection.doc(id).delete();
  }
}
