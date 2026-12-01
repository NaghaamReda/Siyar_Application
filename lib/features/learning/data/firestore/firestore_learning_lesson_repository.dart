import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/learning_lesson.dart';
import '../../domain/learning_lesson_repository.dart';
import 'learning_lesson_dto.dart';

/// Firestore implementation for [LearningLessonRepository].
class FirestoreLearningLessonRepository implements LearningLessonRepository {
  final FirebaseFirestore _firestore;

  FirestoreLearningLessonRepository([FirebaseFirestore? firestore])
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('children_learning_lessons');

  @override
  Future<List<LearningLesson>> getPublishedLessons({
    int? limit,
    int? offset,
  }) async {
    Query<Map<String, dynamic>> query = _collection
        .where('isPublished', isEqualTo: true)
        .orderBy('sortOrder');

    if (limit != null && limit > 0) {
      query = query.limit(limit);
    }

    final snap = await query.get();
    return snap.docs.map(LearningLessonDto.fromSnapshot).toList();
  }

  @override
  Future<List<LearningLesson>> getLessonsByCategory(String categoryId) async {
    final snap = await _collection
        .where('categoryId', isEqualTo: categoryId)
        .where('isPublished', isEqualTo: true)
        .orderBy('sortOrder')
        .get();

    return snap.docs.map(LearningLessonDto.fromSnapshot).toList();
  }

  @override
  Future<LearningLesson?> getLessonById(String id) async {
    final doc = await _collection.doc(id).get();
    return doc.exists ? LearningLessonDto.fromSnapshot(doc) : null;
  }

  @override
  Stream<List<LearningLesson>> watchPublishedLessons() {
    return _collection
        .where('isPublished', isEqualTo: true)
        .orderBy('sortOrder')
        .snapshots()
        .map((snap) => snap.docs.map(LearningLessonDto.fromSnapshot).toList());
  }

  @override
  Stream<List<LearningLesson>> watchLessonsByCategory(String categoryId) {
    return _collection
        .where('categoryId', isEqualTo: categoryId)
        .where('isPublished', isEqualTo: true)
        .orderBy('sortOrder')
        .snapshots()
        .map((snap) => snap.docs.map(LearningLessonDto.fromSnapshot).toList());
  }

  /// Admin mutation: creates or updates a lesson.
  Future<void> saveLesson(LearningLesson lesson) async {
    await _collection.doc(lesson.id).set(
      LearningLessonDto.toMap(lesson),
      SetOptions(merge: true),
    );
  }

  /// Admin mutation: publishes or unpublishes a lesson.
  Future<void> setPublishStatus(String lessonId, bool isPublished) async {
    await _collection.doc(lessonId).update({
      'isPublished': isPublished,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Admin mutation: deletes a lesson by [id].
  Future<void> deleteLesson(String id) async {
    await _collection.doc(id).delete();
  }
}
