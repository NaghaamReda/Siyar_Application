import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../achievements/data/firestore/achievement_dto.dart';
import '../../../achievements/domain/achievement.dart';
import '../../../achievements/domain/achievement_repository.dart';
import '../../../achievements/domain/system_achievements.dart';
import '../../../achievements/domain/user_achievement.dart';
import '../../../bookmarks/data/firestore/bookmark_dto.dart';
import '../../../bookmarks/domain/bookmark_repository.dart';
import '../../../bookmarks/domain/user_bookmark.dart';
import '../../domain/progress_repository.dart';
import '../../domain/user_progress.dart';
import 'user_progress_dto.dart';

/// Concrete Firestore repository for user-owned subcollections:
/// - `users/{uid}/progress/{storyId}`
/// - `users/{uid}/bookmarks/{storyId}`
/// - `users/{uid}/achievements/{achievementId}`
class FirestoreUserDataRepository
    implements ProgressRepository, BookmarkRepository, AchievementRepository {
  final FirebaseFirestore _firestore;

  FirestoreUserDataRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userProgressCollection(
    String uid,
  ) => _firestore.collection('users').doc(uid).collection('progress');

  CollectionReference<Map<String, dynamic>> _userBookmarksCollection(
    String uid,
  ) => _firestore.collection('users').doc(uid).collection('bookmarks');

  CollectionReference<Map<String, dynamic>> _userAchievementsCollection(
    String uid,
  ) => _firestore.collection('users').doc(uid).collection('achievements');

  // ==================== ProgressRepository ====================

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async {
    final docSnap = await _userProgressCollection(uid).doc(storyId).get();
    if (!docSnap.exists) return null;
    return UserProgressDto.fromSnapshot(docSnap);
  }

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async {
    final snapshot = await _userProgressCollection(uid)
        .orderBy('updatedAt', descending: true)
        .get();

    return snapshot.docs.map(UserProgressDto.fromSnapshot).toList();
  }

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async {
    final snapshot = await _userProgressCollection(uid)
        .where('isCompleted', isEqualTo: true)
        .get();

    return snapshot.docs.map(UserProgressDto.fromSnapshot).toList();
  }

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {
    final docRef = _userProgressCollection(uid).doc(progress.storyId);

    // Monotonic guarantee: check if already completed before writing
    final existingSnap = await docRef.get();
    bool shouldBeCompleted = progress.isCompleted;
    if (existingSnap.exists && existingSnap.data()?['isCompleted'] == true) {
      shouldBeCompleted = true;
    }

    final payload = UserProgressDto.toMap(
      progress.copyWith(isCompleted: shouldBeCompleted),
    );

    await docRef.set(payload, SetOptions(merge: true));
  }

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) {
    return _userProgressCollection(uid)
        .doc(storyId)
        .snapshots()
        .map((snap) => snap.exists ? UserProgressDto.fromSnapshot(snap) : null);
  }

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) {
    return _userProgressCollection(uid).snapshots().map((snapshot) {
      final list = snapshot.docs.map(UserProgressDto.fromSnapshot).toList();
      list.sort((a, b) {
        final aTime = a.lastReadAt ?? a.updatedAt;
        final bTime = b.lastReadAt ?? b.updatedAt;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) {
    return _userProgressCollection(uid)
        .where('isCompleted', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map(UserProgressDto.fromSnapshot).toList();
          list.sort((a, b) {
            final aTime = a.completedAt ?? a.updatedAt;
            final bTime = b.completedAt ?? b.updatedAt;
            if (aTime == null && bTime == null) return 0;
            if (aTime == null) return 1;
            if (bTime == null) return -1;
            return bTime.compareTo(aTime);
          });
          return list;
        });
  }

  // ==================== BookmarkRepository ====================

  @override
  Future<bool> isBookmarked(String uid, String storyId) async {
    final docSnap = await _userBookmarksCollection(uid).doc(storyId).get();
    return docSnap.exists;
  }

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async {
    final snapshot = await _userBookmarksCollection(uid)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map(BookmarkDto.fromSnapshot).toList();
  }

  @override
  Future<bool> toggleBookmark(String uid, String storyId) async {
    final docRef = _userBookmarksCollection(uid).doc(storyId);
    final docSnap = await docRef.get();

    if (docSnap.exists) {
      await docRef.delete();
      return false;
    } else {
      await docRef.set(
        BookmarkDto.toMap(
          UserBookmark(storyId: storyId, createdAt: DateTime.now()),
        ),
      );
      return true;
    }
  }

  /// Saves or upserts a bookmark directly to Firestore.
  Future<void> saveBookmark(String uid, String storyId) async {
    final docRef = _userBookmarksCollection(uid).doc(storyId);
    await docRef.set(
      BookmarkDto.toMap(
        UserBookmark(storyId: storyId, createdAt: DateTime.now()),
      ),
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> removeBookmark(String uid, String storyId) async {
    await _userBookmarksCollection(uid).doc(storyId).delete();
  }

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) {
    return _userBookmarksCollection(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(BookmarkDto.fromSnapshot).toList());
  }

  // ==================== AchievementRepository ====================

  @override
  Future<List<Achievement>> getSystemAchievements() async {
    try {
      final snapshot = await _firestore
          .collection('achievements')
          .orderBy('sortOrder', descending: false)
          .get();

      if (snapshot.docs.isEmpty) {
        return SystemAchievements.all;
      }

      final firestoreAchievements =
          snapshot.docs.map(AchievementDto.fromSnapshot).toList();
      final map = <String, Achievement>{
        for (final a in SystemAchievements.all) a.id: a,
      };
      for (final a in firestoreAchievements) {
        map[a.id] = a;
      }
      return map.values.toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    } catch (_) {
      return SystemAchievements.all;
    }
  }

  @override
  Stream<List<Achievement>> watchAchievements() {
    return _firestore
        .collection('achievements')
        .orderBy('sortOrder', descending: false)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) {
            return SystemAchievements.all;
          }
          final firestoreAchievements =
              snapshot.docs.map(AchievementDto.fromSnapshot).toList();
          final map = <String, Achievement>{
            for (final a in SystemAchievements.all) a.id: a,
          };
          for (final a in firestoreAchievements) {
            map[a.id] = a;
          }
          return map.values.toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        })
        .handleError((dynamic _) => SystemAchievements.all);
  }

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async {
    final snapshot = await _userAchievementsCollection(uid).get();
    return snapshot.docs.map(UserAchievementDto.fromSnapshot).toList();
  }

  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement,
  ) async {
    await _userAchievementsCollection(uid)
        .doc(achievement.achievementId)
        .set(UserAchievementDto.toMap(achievement), SetOptions(merge: true));
  }

  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) {
    return _userAchievementsCollection(uid)
        .snapshots()
        .map((s) => s.docs.map(UserAchievementDto.fromSnapshot).toList());
  }
}
