import 'dart:async';

import '../domain/story.dart';
import '../domain/story_repository.dart';
import '../domain/story_summary.dart';
import 'firestore/firestore_story_repository.dart';
import 'isar/local_story_repository.dart';

/// Offline-first implementation of [StoryRepository].
///
/// Directs reads to the local Isar database for instant offline access and sub-millisecond
/// query speeds, while delegating synchronization and updates to the sync engine and
/// maintaining a continuous realtime bridge from Firestore into Isar.
class OfflineFirstStoryRepository implements StoryRepository {
  final LocalStoryRepository localRepo;
  final FirestoreStoryRepository? remoteRepo;

  StreamSubscription<List<Story>>? _remoteStoriesSub;

  OfflineFirstStoryRepository({required this.localRepo, this.remoteRepo});

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async {
    final localStories = await localRepo.getPublishedStories(
      limit: limit,
      offset: offset,
    );

    final remote = remoteRepo;
    if (remote == null) return localStories;

    if (localStories.isEmpty) {
      try {
        final remoteStories = await remote.getPublishedStories(
          limit: limit,
          offset: offset,
        );
        if (remoteStories.isNotEmpty) {
          await localRepo.saveAndReconcilePublishedStories(remoteStories);
        }
        return remoteStories;
      } catch (_) {}
      return localStories;
    } else {
      // Local data returned immediately (0ms). Start remote snapshot listener in background.
      _startRemoteStoriesListener();
      return localStories;
    }
  }

  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async {
    _startRemoteStoriesListener();
    return localRepo.getPublishedStorySummaries(limit: limit, offset: offset);
  }

  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async {
    final localStories = await localRepo.getStoriesByCategory(categoryId);
    final remote = remoteRepo;
    if (remote == null) return localStories;

    if (localStories.isEmpty) {
      try {
        final remoteStories = await remote.getStoriesByCategory(categoryId);
        if (remoteStories.isNotEmpty) {
          await localRepo.saveStories(remoteStories);
        }
        return remoteStories;
      } catch (_) {}
      return localStories;
    } else {
      unawaited(_refreshStoriesByCategory(remote, categoryId));
      return localStories;
    }
  }

  Future<void> _refreshStoriesByCategory(
    FirestoreStoryRepository remote,
    String categoryId,
  ) async {
    try {
      final remoteStories = await remote.getStoriesByCategory(categoryId);
      if (remoteStories.isNotEmpty) {
        await localRepo.saveStories(remoteStories);
      }
    } catch (_) {}
  }

  @override
  Future<Story?> getStoryById(String idOrLegacy) async {
    final localStory = await localRepo.getStoryById(idOrLegacy);
    final remote = remoteRepo;
    if (remote == null) return localStory;

    if (localStory == null) {
      try {
        final remoteStory = await remote.getStoryById(idOrLegacy);
        if (remoteStory != null) {
          await localRepo.saveStories([remoteStory]);
        }
        return remoteStory;
      } catch (_) {}
      return null;
    } else {
      unawaited(_refreshStory(remote, idOrLegacy));
      return localStory;
    }
  }

  Future<void> _refreshStory(
    FirestoreStoryRepository remote,
    String idOrLegacy,
  ) async {
    try {
      final remoteStory = await remote.getStoryById(idOrLegacy);
      if (remoteStory != null) {
        await localRepo.saveStories([remoteStory]);
      }
    } catch (_) {}
  }

  @override
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  }) async {
    final remote = remoteRepo;
    if (remote != null) {
      try {
        return await remote.getStoriesUpdatedSince(
          sinceTimestamp,
          limit: limit,
        );
      } catch (_) {}
    }
    return localRepo.getStoriesUpdatedSince(sinceTimestamp, limit: limit);
  }

  @override
  Stream<List<Story>> watchPublishedStories() {
    _startRemoteStoriesListener();
    return localRepo.watchPublishedStories();
  }

  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() {
    _startRemoteStoriesListener();
    return localRepo.watchPublishedStorySummaries();
  }

  List<Story>? _pendingStoriesSnapshot;
  bool _isSyncingStories = false;

  void _handleRemoteStories(List<Story> remoteStories) {
    if (remoteStories.isEmpty) return;
    _pendingStoriesSnapshot = remoteStories;
    if (_isSyncingStories) return;
    _processPendingStories();
  }

  Future<void> _processPendingStories() async {
    _isSyncingStories = true;
    try {
      while (_pendingStoriesSnapshot != null) {
        final current = _pendingStoriesSnapshot!;
        _pendingStoriesSnapshot = null;
        await localRepo.saveAndReconcilePublishedStories(current);
      }
    } catch (_) {
      // Gracefully prevent unhandled errors from breaking the stream
    } finally {
      _isSyncingStories = false;
    }
  }

  void _startRemoteStoriesListener() {
    final remote = remoteRepo;
    if (remote == null || _remoteStoriesSub != null) return;
    try {
      _remoteStoriesSub = remote.watchPublishedStories().listen(
        _handleRemoteStories,
        onError: (_) {},
      );
    } catch (_) {}
  }

  void dispose() {
    _remoteStoriesSub?.cancel();
    _remoteStoriesSub = null;
    _pendingStoriesSnapshot = null;
    _isSyncingStories = false;
  }
}
