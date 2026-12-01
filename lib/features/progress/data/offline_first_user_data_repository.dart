import 'dart:async';

import '../../../core/sync/sync_engine.dart';
import '../../achievements/domain/achievement.dart';
import '../../achievements/domain/achievement_repository.dart';
import '../../achievements/domain/system_achievements.dart';
import '../../achievements/domain/user_achievement.dart';
import '../../bookmarks/domain/bookmark_repository.dart';
import '../../bookmarks/domain/user_bookmark.dart';
import '../domain/progress_repository.dart';
import '../domain/user_progress.dart';
import 'firestore/firestore_user_data_repository.dart';
import 'isar/local_user_data_repository.dart';

/// Offline-first implementation for user data (progress, bookmarks, achievements).
///
/// Directs all reads to the local Isar database.
/// All mutations are executed atomically on [LocalUserDataRepository] (which saves local state
/// and enqueues to the durable offline queue inside the same Isar transaction).
class OfflineFirstUserDataRepository
    implements ProgressRepository, BookmarkRepository, AchievementRepository {
  final LocalUserDataRepository localRepo;
  final FirestoreUserDataRepository? remoteRepo;
  final SyncEngine? syncEngine;

  final Map<String, StreamSubscription> _achievementSubs = {};
  final Map<String, StreamSubscription> _progressSubs = {};
  final Map<String, StreamSubscription> _allProgressSubs = {};
  final Map<String, StreamSubscription> _completedProgressSubs = {};
  final Map<String, StreamSubscription> _bookmarkSubs = {};
  StreamSubscription? _systemAchievementSub;

  OfflineFirstUserDataRepository({
    required this.localRepo,
    this.remoteRepo,
    this.syncEngine,
  });

  // ==================== ProgressRepository ====================

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async {
    final local = await localRepo.getProgress(uid, storyId);
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local == null) {
      try {
        final remoteProg = await remote.getProgress(uid, storyId);
        if (remoteProg != null) {
          await localRepo.saveProgress(uid, remoteProg, enqueue: false);
        }
        return remoteProg;
      } catch (_) {
        return local;
      }
    } else {
      unawaited(_refreshProgress(uid, storyId));
      return local;
    }
  }

  Future<void> _refreshProgress(String uid, String storyId) async {
    final remote = remoteRepo;
    if (remote == null) return;
    try {
      final remoteProg = await remote.getProgress(uid, storyId);
      if (remoteProg != null) {
        await localRepo.saveProgress(uid, remoteProg, enqueue: false);
      }
    } catch (_) {}
  }

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async {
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
  Future<List<UserProgress>> getCompletedProgress(String uid) async {
    return localRepo.getCompletedProgress(uid);
  }

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {
    // 1. Atomically updates local Isar and enqueues durable mutation
    await localRepo.saveProgress(uid, progress, enqueue: true);

    // 2. Best-effort online dispatch to Firestore
    final remote = remoteRepo;
    if (remote != null) {
      try {
        await remote.saveProgress(uid, progress);
      } catch (_) {
        // Offline or transient: queue item remains for syncEngine to drain
      }
    }

    // 3. Trigger sync engine queue drain
    if (syncEngine != null) {
      await syncEngine!.drainMutationQueue(uid);
    }
  }

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) {
    _subscribeRemoteProgress(uid, storyId);
    return localRepo.watchProgress(uid, storyId);
  }

  void _subscribeRemoteProgress(String uid, String storyId) {
    final remote = remoteRepo;
    final key = '$uid:$storyId';
    if (remote == null || _progressSubs.containsKey(key)) return;
    try {
      _progressSubs[key] = remote.watchProgress(uid, storyId).listen(
        (prog) async {
          if (prog != null) {
            await localRepo.saveProgress(uid, prog, enqueue: false);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) {
    _subscribeRemoteAllProgress(uid);
    return localRepo.watchAllProgress(uid);
  }

  void _subscribeRemoteAllProgress(String uid) {
    final remote = remoteRepo;
    if (remote == null || _allProgressSubs.containsKey(uid)) return;
    try {
      _allProgressSubs[uid] = remote.watchAllProgress(uid).listen(
        (list) async {
          for (final p in list) {
            await localRepo.saveProgress(uid, p, enqueue: false);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) {
    _subscribeRemoteCompletedProgress(uid);
    return localRepo.watchCompletedProgress(uid);
  }

  void _subscribeRemoteCompletedProgress(String uid) {
    final remote = remoteRepo;
    if (remote == null || _completedProgressSubs.containsKey(uid)) return;
    try {
      _completedProgressSubs[uid] = remote.watchCompletedProgress(uid).listen(
        (list) async {
          for (final p in list) {
            await localRepo.saveProgress(uid, p, enqueue: false);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  // ==================== BookmarkRepository ====================

  @override
  Future<bool> isBookmarked(String uid, String storyId) async {
    return localRepo.isBookmarked(uid, storyId);
  }

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async {
    final local = await localRepo.getAllBookmarks(uid);
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local.isEmpty) {
      try {
        final remoteList = await remote.getAllBookmarks(uid);
        await localRepo.saveBookmarksFromRemote(uid, remoteList);
        return remoteList.isNotEmpty ? remoteList : local;
      } catch (_) {
        return local;
      }
    } else {
      unawaited(_refreshBookmarks(uid));
      return local;
    }
  }

  Future<void> _refreshBookmarks(String uid) async {
    final remote = remoteRepo;
    if (remote == null) return;
    try {
      final remoteList = await remote.getAllBookmarks(uid);
      await localRepo.saveBookmarksFromRemote(uid, remoteList);
    } catch (_) {}
  }

  @override
  Future<bool> toggleBookmark(String uid, String storyId) async {
    final result = await localRepo.toggleBookmark(uid, storyId, enqueue: true);
    final remote = remoteRepo;
    if (remote != null) {
      try {
        if (result) {
          await remote.saveBookmark(uid, storyId);
        } else {
          await remote.removeBookmark(uid, storyId);
        }
      } catch (_) {
        // Offline: queue item remains for syncEngine
      }
    }
    if (syncEngine != null) {
      await syncEngine!.drainMutationQueue(uid);
    }
    return result;
  }

  @override
  Future<void> removeBookmark(String uid, String storyId) async {
    await localRepo.removeBookmark(uid, storyId, enqueue: true);
    final remote = remoteRepo;
    if (remote != null) {
      try {
        await remote.removeBookmark(uid, storyId);
      } catch (_) {
        // Offline: queue item remains for syncEngine
      }
    }
    if (syncEngine != null) {
      await syncEngine!.drainMutationQueue(uid);
    }
  }

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) {
    _subscribeRemoteBookmarks(uid);
    return localRepo.watchBookmarks(uid);
  }

  void _subscribeRemoteBookmarks(String uid) {
    final remote = remoteRepo;
    if (remote == null || _bookmarkSubs.containsKey(uid)) return;
    try {
      _bookmarkSubs[uid] = remote.watchBookmarks(uid).listen(
        (bookmarks) async {
          await localRepo.saveBookmarksFromRemote(uid, bookmarks);
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  // ==================== AchievementRepository ====================

  @override
  Future<List<Achievement>> getSystemAchievements() async {
    final local = await localRepo.getSystemAchievements();
    final remote = remoteRepo;

    if (local.isNotEmpty) {
      if (remote != null) {
        unawaited(_refreshSystemAchievements());
      }
      return local;
    }

    if (remote != null) {
      try {
        final remoteList = await remote.getSystemAchievements();
        if (remoteList.isNotEmpty) {
          await localRepo.saveSystemAchievements(remoteList);
          return remoteList;
        }
      } catch (_) {}
    }

    return SystemAchievements.all;
  }

  Future<void> _refreshSystemAchievements() async {
    final remote = remoteRepo;
    if (remote == null) return;
    try {
      final remoteList = await remote.getSystemAchievements();
      if (remoteList.isNotEmpty) {
        await localRepo.saveSystemAchievements(remoteList);
      }
    } catch (_) {}
  }

  @override
  Stream<List<Achievement>> watchAchievements() {
    _subscribeSystemAchievements();
    return localRepo.watchAchievements();
  }

  void _subscribeSystemAchievements() {
    final remote = remoteRepo;
    if (remote == null || _systemAchievementSub != null) return;
    try {
      _systemAchievementSub = remote.watchAchievements().listen(
        (achievements) async {
          if (achievements.isNotEmpty) {
            await localRepo.saveSystemAchievements(achievements);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async {
    final local = await localRepo.getUserAchievements(uid);
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local.isEmpty) {
      try {
        final remoteList = await remote.getUserAchievements(uid);
        for (final ua in remoteList) {
          await localRepo.saveUserAchievement(uid, ua, enqueue: false);
        }
        return await localRepo.getUserAchievements(uid);
      } catch (_) {
        return local;
      }
    } else {
      unawaited(_refreshUserAchievements(uid));
      return local;
    }
  }

  Future<void> _refreshUserAchievements(String uid) async {
    final remote = remoteRepo;
    if (remote == null) return;
    try {
      final remoteList = await remote.getUserAchievements(uid);
      for (final ua in remoteList) {
        await localRepo.saveUserAchievement(uid, ua, enqueue: false);
      }
    } catch (_) {}
  }

  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement,
  ) async {
    // 1. Save locally with atomic offline sync queue insertion
    await localRepo.saveUserAchievement(uid, achievement, enqueue: true);

    // 2. Best-effort direct online write (only for unlocked achievements, per firestore.rules)
    final remote = remoteRepo;
    if (remote != null && achievement.isUnlocked) {
      try {
        await remote.saveUserAchievement(uid, achievement);
      } catch (_) {
        // Offline: queue item remains for syncEngine
      }
    }

    // 3. Trigger sync engine queue drain
    if (syncEngine != null && achievement.isUnlocked) {
      await syncEngine!.drainMutationQueue(uid);
    }
  }

  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) {
    _subscribeRemoteAchievements(uid);
    return localRepo.watchUserAchievements(uid);
  }

  void _subscribeRemoteAchievements(String uid) {
    final remote = remoteRepo;
    if (remote == null || _achievementSubs.containsKey(uid)) return;
    try {
      _achievementSubs[uid] = remote.watchUserAchievements(uid).listen(
        (remoteList) async {
          for (final ua in remoteList) {
            await localRepo.saveUserAchievement(uid, ua, enqueue: false);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  void dispose() {
    for (final s in _achievementSubs.values) {
      s.cancel();
    }
    _achievementSubs.clear();
    for (final s in _progressSubs.values) {
      s.cancel();
    }
    _progressSubs.clear();
    for (final s in _allProgressSubs.values) {
      s.cancel();
    }
    _allProgressSubs.clear();
    for (final s in _completedProgressSubs.values) {
      s.cancel();
    }
    _completedProgressSubs.clear();
    for (final s in _bookmarkSubs.values) {
      s.cancel();
    }
    _bookmarkSubs.clear();
    _systemAchievementSub?.cancel();
    _systemAchievementSub = null;
  }
}
