import 'dart:async';

import '../../../core/sync/sync_engine.dart';
import '../domain/learning_progress_repository.dart';
import '../domain/user_learning_progress.dart';
import 'firestore/firestore_learning_progress_repository.dart';
import 'isar/local_learning_progress_repository.dart';

/// Offline-first implementation of [LearningProgressRepository].
///
/// Guaranteed Properties:
/// 1. Single Source of Truth (SSOT): All UI reads and streams are served directly from [localRepo].
/// 2. Atomic Offline Enqueue: Local mutations are committed locally and enqueued for sync atomically.
/// 3. Remote Fallback: First-read misses query [remoteRepo] and populate local cache without re-enqueuing.
/// 4. Continuous Realtime Bridge: Connects remote Firestore snapshots into local Isar state.
class OfflineFirstLearningProgressRepository
    implements LearningProgressRepository {
  final LocalLearningProgressRepository localRepo;
  final FirestoreLearningProgressRepository? remoteRepo;
  final SyncEngine? syncEngine;

  final Map<String, StreamSubscription> _singleProgressSubs = {};
  final Map<String, StreamSubscription> _allProgressSubs = {};

  OfflineFirstLearningProgressRepository({
    required this.localRepo,
    this.remoteRepo,
    this.syncEngine,
  });

  @override
  Future<UserLearningProgress?> getProgress(String uid, String lessonId) async {
    final local = await localRepo.getProgress(uid, lessonId);
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local == null) {
      try {
        final remoteProg = await remote.getProgress(uid, lessonId);
        if (remoteProg != null) {
          await localRepo.saveProgress(uid, remoteProg, enqueue: false);
        }
        return remoteProg;
      } catch (_) {
        return local;
      }
    } else {
      unawaited(_refreshProgress(uid, lessonId));
      return local;
    }
  }

  Future<void> _refreshProgress(String uid, String lessonId) async {
    final remote = remoteRepo;
    if (remote == null) return;
    try {
      final remoteProg = await remote.getProgress(uid, lessonId);
      if (remoteProg != null) {
        await localRepo.saveProgress(uid, remoteProg, enqueue: false);
      }
    } catch (_) {}
  }

  @override
  Future<List<UserLearningProgress>> getAllProgress(String uid) async {
    final local = await localRepo.getAllProgress(uid);
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local.isEmpty) {
      try {
        final remoteList = await remote.getAllProgress(uid);
        for (final p in remoteList) {
          await localRepo.saveProgress(uid, p, enqueue: false);
        }
        return remoteList.isNotEmpty ? remoteList : local;
      } catch (_) {
        return local;
      }
    } else {
      unawaited(_refreshAllProgress(uid));
      return local;
    }
  }

  Future<void> _refreshAllProgress(String uid) async {
    final remote = remoteRepo;
    if (remote == null) return;
    try {
      final remoteList = await remote.getAllProgress(uid);
      for (final p in remoteList) {
        await localRepo.saveProgress(uid, p, enqueue: false);
      }
    } catch (_) {}
  }

  @override
  Future<List<UserLearningProgress>> getCompletedProgress(String uid) async {
    return localRepo.getCompletedProgress(uid);
  }

  @override
  Future<void> saveProgress(String uid, UserLearningProgress progress) async {
    // 1. Save locally with atomic offline sync queue insertion
    await localRepo.saveProgress(uid, progress, enqueue: true);

    // 2. Best-effort online dispatch to Firestore
    final remote = remoteRepo;
    if (remote != null) {
      try {
        await remote.saveProgress(uid, progress);
      } catch (_) {
        // Offline or transient network failure: OfflineSyncEngine will drain queue
      }
    }

    // 3. Trigger sync engine queue drain
    if (syncEngine != null) {
      unawaited(syncEngine!.drainMutationQueue(uid));
    }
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
    _startRemoteProgressBridge(uid, lessonId);
    return localRepo.watchProgress(uid, lessonId);
  }

  @override
  Stream<List<UserLearningProgress>> watchAllProgress(String uid) {
    _startRemoteAllProgressBridge(uid);
    return localRepo.watchAllProgress(uid);
  }

  void _startRemoteProgressBridge(String uid, String lessonId) {
    final remote = remoteRepo;
    final key = '$uid:$lessonId';
    if (remote == null || _singleProgressSubs.containsKey(key)) return;
    try {
      _singleProgressSubs[key] = remote.watchProgress(uid, lessonId).listen(
        (remoteProg) async {
          if (remoteProg != null) {
            await localRepo.saveProgress(uid, remoteProg, enqueue: false);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  void _startRemoteAllProgressBridge(String uid) {
    final remote = remoteRepo;
    if (remote == null || _allProgressSubs.containsKey(uid)) return;
    try {
      _allProgressSubs[uid] = remote.watchAllProgress(uid).listen(
        (remoteList) async {
          for (final p in remoteList) {
            await localRepo.saveProgress(uid, p, enqueue: false);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  void dispose() {
    for (final s in _singleProgressSubs.values) {
      s.cancel();
    }
    _singleProgressSubs.clear();
    for (final s in _allProgressSubs.values) {
      s.cancel();
    }
    _allProgressSubs.clear();
  }
}
