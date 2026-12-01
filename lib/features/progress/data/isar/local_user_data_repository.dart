import 'dart:convert';
import 'dart:math';

import 'package:isar/isar.dart';

import '../../../../core/database/isar/isar_sync_queue_item.dart';
import '../../../achievements/data/isar/isar_achievement.dart';
import '../../../achievements/domain/achievement.dart';
import '../../../achievements/domain/achievement_repository.dart';
import '../../../achievements/domain/user_achievement.dart';
import '../../../bookmarks/data/isar/isar_user_bookmark.dart';
import '../../../bookmarks/domain/bookmark_repository.dart';
import '../../../bookmarks/domain/user_bookmark.dart';
import '../../domain/progress_repository.dart';
import '../../domain/user_progress.dart';
import 'isar_user_progress.dart';

/// Local Isar repository for user progress, bookmarks, achievements, and durable sync queue.
///
/// Serves as the offline Single Source of Truth (SSOT). Every local mutation atomically writes
/// the local entity and an [IsarSyncQueueItem] inside the same Isar transaction.
class LocalUserDataRepository
    implements ProgressRepository, BookmarkRepository, AchievementRepository {
  final Isar _isar;

  LocalUserDataRepository(this._isar);

  bool get isOpen => _isar.isOpen;

  // ==================== ProgressRepository ====================

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async {
    final record = await _isar.isarUserProgress
        .filter()
        .uidEqualTo(uid)
        .and()
        .storyIdEqualTo(storyId)
        .findFirst();

    return record != null ? IsarUserProgressMapper.toDomain(record) : null;
  }

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async {
    final records = await _isar.isarUserProgress
        .filter()
        .uidEqualTo(uid)
        .sortByUpdatedAtDesc()
        .findAll();

    return records.map(IsarUserProgressMapper.toDomain).toList();
  }

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async {
    final records = await _isar.isarUserProgress
        .filter()
        .uidEqualTo(uid)
        .and()
        .isCompletedEqualTo(true)
        .findAll();

    return records.map(IsarUserProgressMapper.toDomain).toList();
  }

  @override
  Future<void> saveProgress(
    String uid,
    UserProgress progress, {
    bool enqueue = true,
  }) async {
    if (!_isar.isOpen) return;
    await _isar.writeTxn(() async {
      if (!_isar.isOpen) return;
      // If applying a remote update, do not overwrite if local pending mutation exists
      if (!enqueue) {
        final pending = await _isar.isarSyncQueueItems
            .filter()
            .uidEqualTo(uid)
            .and()
            .entityTypeEqualTo('progress')
            .and()
            .entityIdEqualTo(progress.storyId)
            .findFirst();
        if (pending != null) {
          return; // Local mutation in-flight takes precedence
        }
      }

      final existing = await _isar.isarUserProgress
          .filter()
          .uidEqualTo(uid)
          .and()
          .storyIdEqualTo(progress.storyId)
          .findFirst();

      // Monotonic completion invariant: once true, never reverts to false
      bool shouldBeCompleted = progress.isCompleted;
      DateTime? completedAt = progress.completedAt;
      if (existing != null && existing.isCompleted) {
        shouldBeCompleted = true;
        completedAt = existing.completedAt ?? progress.completedAt;
      }

      // Monotonic scroll position: if remote, keep max of local and remote
      double scrollPercent = progress.scrollPercent;
      if (!enqueue && existing != null) {
        scrollPercent = max(existing.scrollPercent, progress.scrollPercent);
      }

      final finalProgress = progress.copyWith(
        isCompleted: shouldBeCompleted,
        completedAt: completedAt,
        scrollPercent: scrollPercent,
      );

      final isarModel = IsarUserProgressMapper.toIsar(uid, finalProgress);
      if (existing != null) {
        isarModel.id = existing.id;
      }
      await _isar.isarUserProgress.put(isarModel);

      // Atomically enqueue offline mutation if user-initiated
      if (enqueue) {
        final payload = jsonEncode({
          'storyId': finalProgress.storyId,
          'isStarted': finalProgress.isStarted,
          'isCompleted': finalProgress.isCompleted,
          'scrollPercent': finalProgress.scrollPercent,
          'lastReadAt': finalProgress.lastReadAt?.toIso8601String(),
          'completedAt': finalProgress.completedAt?.toIso8601String(),
          'updatedAt': (finalProgress.updatedAt ?? DateTime.now().toUtc())
              .toIso8601String(),
        });

        final existingQueue = await _isar.isarSyncQueueItems
            .filter()
            .uidEqualTo(uid)
            .and()
            .entityTypeEqualTo('progress')
            .and()
            .entityIdEqualTo(finalProgress.storyId)
            .findFirst();

        if (existingQueue != null) {
          // Coalesce mutation with newest state
          existingQueue.payloadJson = payload;
          existingQueue.lastAttemptedAt = null;
          existingQueue.lastError = null;
          existingQueue.retryCount = 0;
          await _isar.isarSyncQueueItems.put(existingQueue);
        } else {
          final queueItem = IsarSyncQueueItem()
            ..uid = uid
            ..entityType = 'progress'
            ..entityId = finalProgress.storyId
            ..operationType = 'upsert'
            ..payloadJson = payload
            ..createdAt = DateTime.now().toUtc()
            ..retryCount = 0;
          await _isar.isarSyncQueueItems.put(queueItem);
        }
      }
    });
  }

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) {
    return _isar.isarUserProgress
        .filter()
        .uidEqualTo(uid)
        .and()
        .storyIdEqualTo(storyId)
        .watch(fireImmediately: true)
        .map(
          (list) => list.isNotEmpty
              ? IsarUserProgressMapper.toDomain(list.first)
              : null,
        );
  }

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) {
    return _isar.isarUserProgress
        .filter()
        .uidEqualTo(uid)
        .sortByUpdatedAtDesc()
        .watch(fireImmediately: true)
        .map((list) => list.map(IsarUserProgressMapper.toDomain).toList());
  }

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) {
    return _isar.isarUserProgress
        .filter()
        .uidEqualTo(uid)
        .and()
        .isCompletedEqualTo(true)
        .watch(fireImmediately: true)
        .map((list) => list.map(IsarUserProgressMapper.toDomain).toList());
  }

  // ==================== BookmarkRepository ====================

  @override
  Future<bool> isBookmarked(String uid, String storyId) async {
    final record = await _isar.isarUserBookmarks
        .filter()
        .uidEqualTo(uid)
        .and()
        .storyIdEqualTo(storyId)
        .findFirst();

    return record != null;
  }

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async {
    final records = await _isar.isarUserBookmarks
        .filter()
        .uidEqualTo(uid)
        .sortByCreatedAtDesc()
        .findAll();

    return records.map(IsarUserBookmarkMapper.toDomain).toList();
  }

  @override
  Future<bool> toggleBookmark(
    String uid,
    String storyId, {
    bool enqueue = true,
  }) async {
    return await _isar.writeTxn(() async {
      final existing = await _isar.isarUserBookmarks
          .filter()
          .uidEqualTo(uid)
          .and()
          .storyIdEqualTo(storyId)
          .findFirst();

      if (existing != null) {
        // Remove bookmark
        await _isar.isarUserBookmarks.delete(existing.id);

        if (enqueue) {
          final existingQueue = await _isar.isarSyncQueueItems
              .filter()
              .uidEqualTo(uid)
              .and()
              .entityTypeEqualTo('bookmark')
              .and()
              .entityIdEqualTo(storyId)
              .findFirst();

          if (existingQueue != null &&
              existingQueue.operationType == 'upsert') {
            // Cancelled out uncommitted mutation
            await _isar.isarSyncQueueItems.delete(existingQueue.id);
          } else {
            final queueItem = existingQueue ?? IsarSyncQueueItem()
              ..uid = uid
              ..entityType = 'bookmark'
              ..entityId = storyId
              ..createdAt = DateTime.now().toUtc()
              ..retryCount = 0;

            queueItem.operationType = 'delete';
            queueItem.payloadJson = jsonEncode({'storyId': storyId});
            queueItem.lastAttemptedAt = null;
            queueItem.lastError = null;
            await _isar.isarSyncQueueItems.put(queueItem);
          }
        }
        return false;
      } else {
        // Add bookmark
        final newBookmark = IsarUserBookmark()
          ..uid = uid
          ..storyId = storyId
          ..createdAt = DateTime.now();
        await _isar.isarUserBookmarks.put(newBookmark);

        if (enqueue) {
          final existingQueue = await _isar.isarSyncQueueItems
              .filter()
              .uidEqualTo(uid)
              .and()
              .entityTypeEqualTo('bookmark')
              .and()
              .entityIdEqualTo(storyId)
              .findFirst();

          final queueItem = existingQueue ?? IsarSyncQueueItem()
            ..uid = uid
            ..entityType = 'bookmark'
            ..entityId = storyId
            ..createdAt = DateTime.now().toUtc()
            ..retryCount = 0;

          queueItem.operationType = 'upsert';
          queueItem.payloadJson = jsonEncode({
            'storyId': storyId,
            'createdAt': newBookmark.createdAt.toIso8601String(),
          });
          queueItem.lastAttemptedAt = null;
          queueItem.lastError = null;
          await _isar.isarSyncQueueItems.put(queueItem);
        }
        return true;
      }
    });
  }

  @override
  Future<void> removeBookmark(
    String uid,
    String storyId, {
    bool enqueue = true,
  }) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.isarUserBookmarks
          .filter()
          .uidEqualTo(uid)
          .and()
          .storyIdEqualTo(storyId)
          .findFirst();

      if (existing != null) {
        await _isar.isarUserBookmarks.delete(existing.id);
      }

      if (enqueue) {
        final existingQueue = await _isar.isarSyncQueueItems
            .filter()
            .uidEqualTo(uid)
            .and()
            .entityTypeEqualTo('bookmark')
            .and()
            .entityIdEqualTo(storyId)
            .findFirst();

        if (existingQueue != null && existingQueue.operationType == 'upsert') {
          await _isar.isarSyncQueueItems.delete(existingQueue.id);
        } else {
          final queueItem = existingQueue ?? IsarSyncQueueItem()
            ..uid = uid
            ..entityType = 'bookmark'
            ..entityId = storyId
            ..createdAt = DateTime.now().toUtc()
            ..retryCount = 0;

          queueItem.operationType = 'delete';
          queueItem.payloadJson = jsonEncode({'storyId': storyId});
          queueItem.lastAttemptedAt = null;
          queueItem.lastError = null;
          await _isar.isarSyncQueueItems.put(queueItem);
        }
      }
    });
  }

  /// Sets bookmark state from remote synchronization, respecting in-flight local mutations.
  Future<void> saveBookmarksFromRemote(
    String uid,
    List<UserBookmark> remoteBookmarks,
  ) async {
    await _isar.writeTxn(() async {
      final remoteStoryIds = remoteBookmarks.map((b) => b.storyId).toSet();
      final localBookmarks = await _isar.isarUserBookmarks
          .filter()
          .uidEqualTo(uid)
          .findAll();

      // Upsert remote bookmarks not locally pending
      for (final remote in remoteBookmarks) {
        final pending = await _isar.isarSyncQueueItems
            .filter()
            .uidEqualTo(uid)
            .and()
            .entityTypeEqualTo('bookmark')
            .and()
            .entityIdEqualTo(remote.storyId)
            .findFirst();

        if (pending == null) {
          final existing = await _isar.isarUserBookmarks
              .filter()
              .uidEqualTo(uid)
              .and()
              .storyIdEqualTo(remote.storyId)
              .findFirst();

          final isarModel = IsarUserBookmark()
            ..uid = uid
            ..storyId = remote.storyId
            ..createdAt = remote.createdAt;

          if (existing != null) {
            isarModel.id = existing.id;
          }
          await _isar.isarUserBookmarks.put(isarModel);
        }
      }

      // Reconcile removed bookmarks
      for (final local in localBookmarks) {
        if (!remoteStoryIds.contains(local.storyId)) {
          final pending = await _isar.isarSyncQueueItems
              .filter()
              .uidEqualTo(uid)
              .and()
              .entityTypeEqualTo('bookmark')
              .and()
              .entityIdEqualTo(local.storyId)
              .findFirst();

          if (pending == null) {
            await _isar.isarUserBookmarks.delete(local.id);
          }
        }
      }
    });
  }

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) {
    return _isar.isarUserBookmarks
        .filter()
        .uidEqualTo(uid)
        .sortByCreatedAtDesc()
        .watch(fireImmediately: true)
        .map((list) => list.map(IsarUserBookmarkMapper.toDomain).toList());
  }

  // ==================== AchievementRepository ====================

  @override
  Future<List<Achievement>> getSystemAchievements() async {
    final results = await _isar.isarAchievements
        .where()
        .sortBySortOrder()
        .findAll();

    return results.map(IsarAchievementMapper.toDomain).toList();
  }

  @override
  Stream<List<Achievement>> watchAchievements() {
    return _isar.isarAchievements
        .where()
        .sortBySortOrder()
        .watch(fireImmediately: true)
        .map((results) => results.map(IsarAchievementMapper.toDomain).toList());
  }

  /// Bulk upsert for system achievement badge catalog.
  Future<void> saveSystemAchievements(List<Achievement> achievements) async {
    final existingAchievements = await _isar.isarAchievements.where().findAll();
    final existingMap = <String, IsarAchievement>{
      for (final a in existingAchievements) a.achievementId: a,
    };

    final toUpsert = <IsarAchievement>[];
    for (final a in achievements) {
      final isarModel = IsarAchievementMapper.toIsar(
        a,
        updatedAt: DateTime.now().toUtc(),
      );
      final existing = existingMap[a.id];
      if (existing != null) {
        isarModel.id = existing.id;
      }
      toUpsert.add(isarModel);
    }

    await _isar.writeTxn(() async {
      if (toUpsert.isNotEmpty) {
        await _isar.isarAchievements.putAll(toUpsert);
      }
    });
  }

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async {
    final results = await _isar.isarUserAchievements
        .filter()
        .uidEqualTo(uid)
        .findAll();

    return results.map(IsarAchievementMapper.toDomainUser).toList();
  }

  /// Stream of user achievements for reactive UI.
  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) {
    return _isar.isarUserAchievements
        .filter()
        .uidEqualTo(uid)
        .watch(fireImmediately: true)
        .map((list) => list.map(IsarAchievementMapper.toDomainUser).toList());
  }

  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement, {
    bool enqueue = true,
  }) async {
    if (!_isar.isOpen) return;
    await _isar.writeTxn(() async {
      if (!_isar.isOpen) return;
      if (!enqueue) {
        final pending = await _isar.isarSyncQueueItems
            .filter()
            .uidEqualTo(uid)
            .and()
            .entityTypeEqualTo('user_achievement')
            .and()
            .entityIdEqualTo(achievement.achievementId)
            .findFirst();
        if (pending != null) {
          return;
        }
      }

      final existing = await _isar.isarUserAchievements
          .filter()
          .uidEqualTo(uid)
          .and()
          .achievementIdEqualTo(achievement.achievementId)
          .findFirst();

      // Monotonic unlock and progress guarantees: never downgrade
      final isUnlocked =
          (existing != null && existing.isUnlocked) || achievement.isUnlocked;
      final progressValue = existing != null
          ? max(existing.progressValue, achievement.progressValue)
          : achievement.progressValue;
      final unlockedAt = existing?.unlockedAt ?? achievement.unlockedAt;

      final finalAchievement = achievement.copyWith(
        isUnlocked: isUnlocked,
        progressValue: progressValue,
        unlockedAt: unlockedAt,
      );

      final isarModel = IsarAchievementMapper.toIsarUser(
        uid,
        finalAchievement,
        updatedAt: DateTime.now().toUtc(),
      );
      if (existing != null) {
        isarModel.id = existing.id;
      }
      await _isar.isarUserAchievements.put(isarModel);

      if (enqueue && finalAchievement.isUnlocked) {
        final payload = jsonEncode({
          'achievementId': finalAchievement.achievementId,
          'isUnlocked': finalAchievement.isUnlocked,
          'progressValue': finalAchievement.progressValue,
          'targetValue': finalAchievement.targetValue,
          'unlockedAt': finalAchievement.unlockedAt?.toIso8601String(),
        });

        final existingQueue = await _isar.isarSyncQueueItems
            .filter()
            .uidEqualTo(uid)
            .and()
            .entityTypeEqualTo('user_achievement')
            .and()
            .entityIdEqualTo(finalAchievement.achievementId)
            .findFirst();

        if (existingQueue != null) {
          existingQueue.payloadJson = payload;
          existingQueue.lastAttemptedAt = null;
          existingQueue.lastError = null;
          existingQueue.retryCount = 0;
          await _isar.isarSyncQueueItems.put(existingQueue);
        } else {
          final queueItem = IsarSyncQueueItem()
            ..uid = uid
            ..entityType = 'user_achievement'
            ..entityId = finalAchievement.achievementId
            ..operationType = 'upsert'
            ..payloadJson = payload
            ..createdAt = DateTime.now().toUtc()
            ..retryCount = 0;
          await _isar.isarSyncQueueItems.put(queueItem);
        }
      }
    });
  }

  // ==================== Durable Sync Queue Operations ====================

  /// Retrieves pending offline mutations strictly scoped to [uid], ordered FIFO.
  Future<List<IsarSyncQueueItem>> getPendingQueueItems(String uid) async {
    return await _isar.isarSyncQueueItems
        .filter()
        .uidEqualTo(uid)
        .sortByCreatedAt()
        .findAll();
  }

  /// Checks if an in-flight mutation exists for a specific entity.
  Future<bool> hasPendingMutationFor(
    String uid,
    String entityType,
    String entityId,
  ) async {
    final item = await _isar.isarSyncQueueItems
        .filter()
        .uidEqualTo(uid)
        .and()
        .entityTypeEqualTo(entityType)
        .and()
        .entityIdEqualTo(entityId)
        .findFirst();
    return item != null;
  }

  /// Removes committed items from the durable queue atomically.
  Future<void> removeQueueItems(List<int> ids) async {
    await _isar.writeTxn(() async {
      await _isar.isarSyncQueueItems.deleteAll(ids);
    });
  }

  /// Removes pending queue items for a specific entity once confirmed dispatched.
  Future<void> removeQueueItemsForEntity(
    String uid,
    String entityType,
    String entityId,
  ) async {
    if (!_isar.isOpen) return;
    await _isar.writeTxn(() async {
      final items = await _isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .and()
          .entityTypeEqualTo(entityType)
          .and()
          .entityIdEqualTo(entityId)
          .findAll();
      if (items.isNotEmpty) {
        await _isar.isarSyncQueueItems.deleteAll(items.map((i) => i.id).toList());
      }
    });
  }

  /// Records a dispatch attempt failure with error details and incremented retry count.
  Future<void> updateQueueItemFailure(
    int id,
    int retryCount,
    String error,
  ) async {
    await _isar.writeTxn(() async {
      final item = await _isar.isarSyncQueueItems.get(id);
      if (item != null) {
        item.retryCount = retryCount;
        item.lastAttemptedAt = DateTime.now().toUtc();
        item.lastError = error;
        await _isar.isarSyncQueueItems.put(item);
      }
    });
  }

  /// Clears queue items for a user (used during account cleanup if requested).
  Future<void> clearQueueForUser(String uid) async {
    await _isar.writeTxn(() async {
      final items = await _isar.isarSyncQueueItems
          .filter()
          .uidEqualTo(uid)
          .findAll();
      await _isar.isarSyncQueueItems.deleteAll(items.map((i) => i.id).toList());
    });
  }
}
