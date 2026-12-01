import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:isar/isar.dart';

import '../../../../core/database/isar/isar_sync_queue_item.dart';
import '../../domain/learning_progress_repository.dart';
import '../../domain/user_learning_progress.dart';
import 'isar_user_learning_progress.dart';

/// Local offline and in-memory repository implementing [LearningProgressRepository] with full reactivity.
///
/// Guaranteed Properties:
/// 1. Reactive Streams: emits immediate state and updates reactively (from Isar queries or memory).
/// 2. User Isolation: partitions storage strictly by `userId`.
/// 3. Monotonic Integrity: preserves completion flags, monotonic `bestScore`, and non-decreasing attempt counts.
/// 4. Durable Offline Queue: atomically enqueues offline mutations when backed by Isar.
class LocalLearningProgressRepository implements LearningProgressRepository {
  final Isar? isar;

  /// Internal in-memory fallback storage: `uid -> (lessonId -> UserLearningProgress)`.
  final Map<String, Map<String, UserLearningProgress>> _memoryStorage = {};

  /// Controller notifying reactive stream subscribers of data mutations in memory fallback mode.
  final StreamController<void> _updateController =
      StreamController<void>.broadcast();

  LocalLearningProgressRepository({this.isar});

  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async {
    final isar = this.isar;
    if (isar != null && isar.isOpen) {
      final record = await isar.isarUserLearningProgress
          .filter()
          .uidEqualTo(uid)
          .and()
          .lessonIdEqualTo(lessonId)
          .findFirst();
      return record != null
          ? IsarUserLearningProgressMapper.toDomain(record)
          : null;
    }
    return _memoryStorage[uid]?[lessonId];
  }

  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async {
    final isar = this.isar;
    if (isar != null && isar.isOpen) {
      final records = await isar.isarUserLearningProgress
          .filter()
          .uidEqualTo(uid)
          .sortByUpdatedAtDesc()
          .findAll();
      return records.map(IsarUserLearningProgressMapper.toDomain).toList();
    }
    final userMap = _memoryStorage[uid];
    if (userMap == null) return const [];
    return userMap.values.toList();
  }

  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async {
    final isar = this.isar;
    if (isar != null && isar.isOpen) {
      final records = await isar.isarUserLearningProgress
          .filter()
          .uidEqualTo(uid)
          .and()
          .isVideoCompletedEqualTo(true)
          .and()
          .isQuizCompletedEqualTo(true)
          .findAll();
      return records.map(IsarUserLearningProgressMapper.toDomain).toList();
    }
    final all = await getAllProgress(uid);
    return all.where((p) => p.isFullyCompleted).toList();
  }

  @override
  Future<void> saveProgress(
    String uid,
    UserLearningProgress progress, {
    bool enqueue = true,
  }) async {
    final isar = this.isar;
    if (isar != null && isar.isOpen) {
      await isar.writeTxn(() async {
        // If applying a remote update, do not overwrite if a local pending mutation exists
        if (!enqueue) {
          final pending = await isar.isarSyncQueueItems
              .filter()
              .uidEqualTo(uid)
              .and()
              .entityTypeEqualTo('learning_progress')
              .and()
              .entityIdEqualTo(progress.lessonId)
              .findFirst();
          if (pending != null) {
            return; // In-flight local mutation takes precedence
          }
        }

        final existing = await isar.isarUserLearningProgress
            .filter()
            .uidEqualTo(uid)
            .and()
            .lessonIdEqualTo(progress.lessonId)
            .findFirst();

        // Monotonic guarantees
        final monotonicVideo =
            (existing?.isVideoCompleted ?? false) || progress.isVideoCompleted;
        final monotonicQuiz =
            (existing?.isQuizCompleted ?? false) || progress.quizCompleted;

        int? resolvedBest = progress.bestScore;
        if (existing?.bestScore != null && progress.bestScore != null) {
          resolvedBest = max(existing!.bestScore!, progress.bestScore!);
        } else if (existing?.bestScore != null) {
          resolvedBest = existing!.bestScore;
        }

        final attempts = max(existing?.attemptsCount ?? 0, progress.attemptsCount);
        final existingDomain = existing != null
            ? IsarUserLearningProgressMapper.toDomain(existing)
            : null;
        final passedAttempts = max(
          existingDomain?.passedAttemptsCount ?? 0,
          progress.passedAttemptsCount,
        );
        final highScoreAttempts = max(
          existingDomain?.highScoreAttemptsCount ?? 0,
          progress.highScoreAttemptsCount,
        );

        final finalProgress = progress.copyWith(
          isVideoCompleted: monotonicVideo,
          videoCompletedAt:
              progress.videoCompletedAt ?? existing?.videoCompletedAt,
          quizStarted:
              (existing?.quizStarted ?? false) || progress.quizStarted,
          quizCompleted: monotonicQuiz,
          bestScore: resolvedBest,
          latestScore: progress.latestScore ?? existing?.latestScore,
          attemptsCount: attempts,
          passedAttemptsCount: passedAttempts,
          highScoreAttemptsCount: highScoreAttempts,
          quizCompletedAt:
              progress.quizCompletedAt ?? existing?.quizCompletedAt,
          updatedAt: progress.updatedAt ?? DateTime.now().toUtc(),
        );

        final isarModel =
            IsarUserLearningProgressMapper.toIsar(uid, finalProgress);
        if (existing != null) {
          isarModel.id = existing.id;
        }
        await isar.isarUserLearningProgress.put(isarModel);

        // Atomically enqueue offline sync item
        if (enqueue) {
          final payload = jsonEncode({
            'lessonId': finalProgress.lessonId,
            'isVideoCompleted': finalProgress.isVideoCompleted,
            'videoCompletedAt':
                finalProgress.videoCompletedAt?.toIso8601String(),
            'quizStarted': finalProgress.quizStarted,
            'quizCompleted': finalProgress.quizCompleted,
            'bestScore': finalProgress.bestScore,
            'latestScore': finalProgress.latestScore,
            'attemptsCount': finalProgress.attemptsCount,
            'passedAttemptsCount': finalProgress.passedAttemptsCount,
            'highScoreAttemptsCount': finalProgress.highScoreAttemptsCount,
            'quizCompletedAt':
                finalProgress.quizCompletedAt?.toIso8601String(),
            'updatedAt':
                (finalProgress.updatedAt ?? DateTime.now().toUtc())
                    .toIso8601String(),
          });

          final existingQueue = await isar.isarSyncQueueItems
              .filter()
              .uidEqualTo(uid)
              .and()
              .entityTypeEqualTo('learning_progress')
              .and()
              .entityIdEqualTo(finalProgress.lessonId)
              .findFirst();

          final queueItem = existingQueue ?? IsarSyncQueueItem();
          queueItem.uid = uid;
          queueItem.entityType = 'learning_progress';
          queueItem.entityId = finalProgress.lessonId;
          queueItem.operationType = 'upsert';
          queueItem.payloadJson = payload;
          queueItem.createdAt = DateTime.now().toUtc();
          queueItem.retryCount = 0;
          queueItem.lastError = null;

          await isar.isarSyncQueueItems.put(queueItem);
        }
      });
      _updateController.add(null);
      return;
    }

    // In-memory fallback
    final userMap = _memoryStorage.putIfAbsent(uid, () => {});
    final existing = userMap[progress.lessonId];

    if (existing == null) {
      userMap[progress.lessonId] = progress;
    } else {
      final monotonicVideoCompleted =
          existing.isVideoCompleted || progress.isVideoCompleted;
      final monotonicQuizCompleted =
          existing.quizCompleted || progress.quizCompleted;

      int? resolvedBest;
      if (existing.bestScore != null && progress.bestScore != null) {
        resolvedBest = max(existing.bestScore!, progress.bestScore!);
      } else {
        resolvedBest = progress.bestScore ?? existing.bestScore;
      }

      userMap[progress.lessonId] = existing.copyWith(
        isVideoCompleted: monotonicVideoCompleted,
        videoCompletedAt:
            progress.videoCompletedAt ?? existing.videoCompletedAt,
        quizStarted: existing.quizStarted || progress.quizStarted,
        quizCompleted: monotonicQuizCompleted,
        bestScore: resolvedBest,
        latestScore: progress.latestScore ?? existing.latestScore,
        attemptsCount: max(existing.attemptsCount, progress.attemptsCount),
        passedAttemptsCount: max(
          existing.passedAttemptsCount,
          progress.passedAttemptsCount,
        ),
        highScoreAttemptsCount: max(
          existing.highScoreAttemptsCount,
          progress.highScoreAttemptsCount,
        ),
        quizCompletedAt:
            progress.quizCompletedAt ?? existing.quizCompletedAt,
        updatedAt: progress.updatedAt ?? DateTime.now().toUtc(),
      );
    }

    _updateController.add(null);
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
    final isar = this.isar;
    if (isar != null && isar.isOpen) {
      return isar.isarUserLearningProgress
          .filter()
          .uidEqualTo(uid)
          .and()
          .lessonIdEqualTo(lessonId)
          .watch(fireImmediately: true)
          .map(
            (list) => list.isNotEmpty
                ? IsarUserLearningProgressMapper.toDomain(list.first)
                : null,
          );
    }

    // In-memory stream generator
    Stream<UserLearningProgress?> generator() async* {
      yield await getProgress(uid, lessonId);
      yield* _updateController.stream.asyncMap(
        (_) => getProgress(uid, lessonId),
      );
    }

    return generator();
  }

  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) {
    final isar = this.isar;
    if (isar != null && isar.isOpen) {
      return isar.isarUserLearningProgress
          .filter()
          .uidEqualTo(uid)
          .sortByUpdatedAtDesc()
          .watch(fireImmediately: true)
          .map(
            (list) =>
                list.map(IsarUserLearningProgressMapper.toDomain).toList(),
          );
    }

    Stream<List<UserLearningProgress>> generator() async* {
      yield await getAllProgress(uid);
      yield* _updateController.stream.asyncMap((_) => getAllProgress(uid));
    }

    return generator();
  }

  /// Removes pending queue items for a specific entity once confirmed dispatched.
  Future<void> removeQueueItemsForEntity(
    String uid,
    String entityType,
    String entityId,
  ) async {
    final isar = this.isar;
    if (isar != null && isar.isOpen) {
      await isar.writeTxn(() async {
        final items = await isar.isarSyncQueueItems
            .filter()
            .uidEqualTo(uid)
            .and()
            .entityTypeEqualTo(entityType)
            .and()
            .entityIdEqualTo(entityId)
            .findAll();
        if (items.isNotEmpty) {
          await isar.isarSyncQueueItems.deleteAll(items.map((i) => i.id).toList());
        }
      });
    }
  }

  /// Closes the internal update controller when disposed.
  void dispose() {
    _updateController.close();
  }
}
