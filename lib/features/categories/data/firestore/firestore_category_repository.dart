import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/category.dart';
import '../../domain/category_repository.dart';
import 'category_dto.dart';

/// Concrete Firestore implementation of [CategoryRepository].
class FirestoreCategoryRepository implements CategoryRepository {
  final FirebaseFirestore _firestore;

  FirestoreCategoryRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('categories');

  @override
  Future<List<Category>> getActiveCategories() async {
    final snapshot = await _collection
        .where('isActive', isEqualTo: true)
        .get();

    final list = snapshot.docs.map(CategoryDto.fromSnapshot).toList();
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  @override
  Future<Category?> getCategoryById(String id) async {
    final docSnap = await _collection.doc(id).get();
    if (!docSnap.exists) return null;
    return CategoryDto.fromSnapshot(docSnap);
  }

  @override
  Stream<List<Category>> watchActiveCategories() {
    return _collection
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((s) {
          final list = s.docs.map(CategoryDto.fromSnapshot).toList();
          list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          return list;
        });
  }
}
