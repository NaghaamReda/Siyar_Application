import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/learning_progress_repository.dart';
import '../../domain/user_learning_progress.dart';
import 'user_learning_progress_dto.dart';

/// Firestore remote implementation for [LearningProgressRepository].
class FirestoreLearningProgressRepository implements LearningProgressRepository {
  final FirebaseFirestore _firestore;

  FirestoreLearningProgressRepository([FirebaseFirestore? firestore])
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userProgressCollection(
    String uid,
  ) => _firestore
      .collection('users')
      .doc(uid)
      .collection('learning_progress');

  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async {
    final doc = await _userProgressCollection(uid).doc(lessonId).get();
    return doc.exists
        ? UserLearningProgressDto.fromSnapshot(doc, fallbackUserId: uid)
        : null;
  }

  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async {
    final snap = await _userProgressCollection(uid).get();
    return snap.docs
        .map((d) => UserLearningProgressDto.fromSnapshot(d, fallbackUserId: uid))
        .toList();
  }

  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async {
    final all = await getAllProgress(uid);
    return all.where((p) => p.isFullyCompleted).toList();
  }

  @override
  Future<void> saveProgress(String uid, UserLearningProgress progress) async {
    await _userProgressCollection(uid).doc(progress.lessonId).set(
      UserLearningProgressDto.toMap(progress),
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> markVideoCompleted(
    String uid,
    String lessonId, {
    DateTime? timestamp,
  }) async {
    final existing =
        await getProgress(uid, lessonId) ??
        UserLearningProgress.initial(userId: uid, lessonId: lessonId);
    final updated = existing.withVideoCompleted(timestamp: timestamp);
    await saveProgress(uid, updated);
  }

  @override
  Future<void> recordQuizResult(
    String uid,
    String lessonId, {
    required int score,
    DateTime? timestamp,
  }) async {
    final existing =
        await getProgress(uid, lessonId) ??
        UserLearningProgress.initial(userId: uid, lessonId: lessonId);
    final updated = existing.withQuizResult(score: score, timestamp: timestamp);
    await saveProgress(uid, updated);
  }

  @override
  Stream<UserLearningProgress?> watchProgress(String uid, String lessonId) {
    return _userProgressCollection(uid)
        .doc(lessonId)
        .snapshots()
        .map(
          (doc) => doc.exists
              ? UserLearningProgressDto.fromSnapshot(doc, fallbackUserId: uid)
              : null,
        );
  }

  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) {
    return _userProgressCollection(uid)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (d) => UserLearningProgressDto.fromSnapshot(
                  d,
                  fallbackUserId: uid,
                ),
              )
              .toList(),
        );
  }
}
