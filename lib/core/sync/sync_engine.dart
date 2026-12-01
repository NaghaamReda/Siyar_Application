import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:isar/isar.dart' hide Query;

import '../../features/achievements/data/firestore/achievement_dto.dart';
import '../../features/bookmarks/data/firestore/bookmark_dto.dart';
import '../../features/categories/data/firestore/category_dto.dart';
import '../../features/categories/data/isar/local_category_repository.dart';
import '../../features/content/data/isar/local_content_repository.dart';
import '../../features/learning/data/firestore/user_learning_progress_dto.dart';
import '../../features/learning/data/isar/local_learning_progress_repository.dart';
import '../../features/progress/data/firestore/user_progress_dto.dart';
import '../../features/progress/data/isar/local_user_data_repository.dart';
import '../../features/quotes/data/firestore/quote_dto.dart';
import '../../features/references/data/firestore/reference_work_dto.dart';
import '../../features/stories/data/firestore/story_dto.dart';
import '../../features/stories/data/isar/isar_story.dart';
import '../../features/stories/data/isar/local_story_repository.dart';
import '../../features/stories/domain/story.dart';
import '../../features/timeline/data/firestore/timeline_event_dto.dart';
import '../../features/wisdom/data/firestore/wisdom_article_dto.dart';
import '../database/isar/isar_sync_metadata.dart';
import '../network/connectivity_service.dart';
import 'sync_status.dart';

/// Core offline-first synchronization engine.
///
/// Orchestrates initial multi-phase hydration, deterministic compound-cursor delta sync,
/// unpublish and deletion reconciliation, and durable UID-scoped mutation queue draining.
class SyncEngine {
  final FirebaseFirestore _firestore;
  final Isar isar;
  final LocalStoryRepository storyRepo;
  final LocalCategoryRepository categoryRepo;
  final LocalContentRepository contentRepo;
  final LocalUserDataRepository userDataRepo;
  final LocalLearningProgressRepository? learningProgressRepo;
  final ConnectivityService connectivityService;

  String? _activeUid;
  bool _isSyncing = false;
  bool _pendingSyncRequested = false;
  bool _isDrainingQueue = false;
  bool _pendingDrainRequested = false;
  bool _isDisposed = false;
  StreamSubscription<void>? _connectivitySub;

  final _statusController = StreamController<SyncStatus>.broadcast();
  SyncStatus _status = const SyncStatus();

  SyncEngine({
    FirebaseFirestore? firestore,
    required this.isar,
    required this.storyRepo,
    required this.categoryRepo,
    required this.contentRepo,
    required this.userDataRepo,
    this.learningProgressRepo,
    required this.connectivityService,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<SyncStatus> get statusStream => _statusController.stream;
  SyncStatus get currentStatus => _status;
  String? get activeUid => _activeUid;

  void _updateStatus(SyncStatus newStatus) {
    if (_isDisposed) return;
    _status = newStatus;
    if (!_statusController.isClosed) {
      _statusController.add(newStatus);
    }
  }

  /// Sets the currently active user and adjusts synchronization scope.
  void setActiveUser(String? uid, {bool triggerSync = false}) {
    if (_activeUid == uid) return;
    _activeUid = uid;

    // Trigger sync for new user if explicitly requested
    if (uid != null && triggerSync) {
      syncAll();
    }
  }

  /// Starts listening to connectivity trigger changes.
  void initialize() {
    _connectivitySub?.cancel();
    _connectivitySub = connectivityService.onConnectivityChanged.listen((_) {
      syncAll();
    });
  }

  /// Releases resources.
  void dispose() {
    _isDisposed = true;
    _connectivitySub?.cancel();
    _statusController.close();
  }

  /// Checks whether full initial hydration has previously completed.
  Future<bool> isHydrationComplete() async {
    if (_isDisposed || !isar.isOpen) return false;
    final meta = await isar.isarSyncMetadatas
        .filter()
        .collectionKeyEqualTo('initial_hydration')
        .findFirst();
    return meta?.isInitialSyncComplete ?? false;
  }

  /// Gets checkpoint metadata for a given collection key.
  Future<IsarSyncMetadata?> getMetadata(String collectionKey) async {
    if (_isDisposed || !isar.isOpen) return null;
    return await isar.isarSyncMetadatas
        .filter()
        .collectionKeyEqualTo(collectionKey)
        .findFirst();
  }

  /// Full synchronization entry point.
  Future<void> syncAll() async {
    if (_isSyncing || _isDisposed || !isar.isOpen) {
      if (_isSyncing) {
        _pendingSyncRequested = true;
      }
      return;
    }
    _isSyncing = true;

    try {
      final isHydrated = await isHydrationComplete();
      if (!isHydrated) {
        await performInitialHydration();
      } else {
        await performDeltaSync();
      }

      // If an authenticated user session is active, drain durable mutation queue and sync user state
      if (_activeUid != null) {
        await drainMutationQueue(_activeUid!);
        await syncRemoteUserData(_activeUid!);
      }

      _updateStatus(
        SyncStatus(
          phase: SyncPhase.idle,
          lastSyncedAt: DateTime.now().toUtc(),
          isInitialHydrationComplete: await isHydrationComplete(),
        ),
      );
    } catch (e) {
      _updateStatus(
        SyncStatus(
          phase: SyncPhase.error,
          errorMessage: e.toString(),
          lastSyncedAt: _status.lastSyncedAt,
          isInitialHydrationComplete: await isHydrationComplete(),
        ),
      );
    } finally {
      _isSyncing = false;
      if (_pendingSyncRequested && !_isDisposed) {
        _pendingSyncRequested = false;
        scheduleMicrotask(() => syncAll());
      }
    }
  }

  // ==================== 1. Initial Hydration ====================

  /// Executes multi-phase initial hydration in strict dependency order:
  /// 1. references + categories
  /// 2. timeline + wisdom + quotes + system achievement definitions
  /// 3. stories (with embedded sections & citations)
  Future<void> performInitialHydration() async {
    // Check current completed phase
    final phaseMeta = await isar.isarSyncMetadatas
        .filter()
        .collectionKeyEqualTo('hydration_phase')
        .findFirst();
    int currentPhase = phaseMeta?.recordCount ?? 0;

    // Phase 1: references + categories
    if (currentPhase < 1) {
      _updateStatus(const SyncStatus(phase: SyncPhase.hydratingCategories));

      final categoriesSnap = await _firestore
          .collection('categories')
          .where('isActive', isEqualTo: true)
          .orderBy('sortOrder')
          .get();
      final categories = categoriesSnap.docs
          .map(CategoryDto.fromSnapshot)
          .toList();
      await categoryRepo.saveCategories(categories);

      _updateStatus(const SyncStatus(phase: SyncPhase.hydratingReferences));
      var refsSnap = await _firestore
          .collection('references')
          .orderBy('sortOrder')
          .get();
      if (refsSnap.docs.isEmpty) {
        refsSnap = await _firestore
            .collection('reference_works')
            .orderBy('sortOrder')
            .get();
      }
      final refs = refsSnap.docs.map(ReferenceWorkDto.fromSnapshot).toList();
      await contentRepo.saveReferenceWorks(refs);

      await isar.writeTxn(() async {
        final m = IsarSyncMetadata()
          ..collectionKey = 'hydration_phase'
          ..lastSyncedAt = DateTime.now().toUtc()
          ..isInitialSyncComplete = false
          ..recordCount = 1;
        await isar.isarSyncMetadatas.put(m);
      });
      currentPhase = 1;
    }

    // Phase 2: timeline + wisdom + quotes + achievement catalog
    if (currentPhase < 2) {
      _updateStatus(const SyncStatus(phase: SyncPhase.hydratingTimeline));
      var timelineSnap = await _firestore
          .collection('timeline')
          .orderBy('sortOrder')
          .get();
      if (timelineSnap.docs.isEmpty) {
        timelineSnap = await _firestore
            .collection('timeline_events')
            .orderBy('sortOrder')
            .get();
      }
      final timeline = timelineSnap.docs
          .map(TimelineEventDto.fromSnapshot)
          .toList();
      await contentRepo.saveTimelineEvents(timeline);

      _updateStatus(const SyncStatus(phase: SyncPhase.hydratingWisdom));
      var wisdomSnap = await _firestore
          .collection('wisdom')
          .orderBy('sortOrder')
          .get();
      if (wisdomSnap.docs.isEmpty) {
        wisdomSnap = await _firestore
            .collection('wisdom_articles')
            .orderBy('sortOrder')
            .get();
      }
      final wisdom = wisdomSnap.docs
          .map(WisdomArticleDto.fromSnapshot)
          .toList();
      await contentRepo.saveWisdomArticles(wisdom);

      _updateStatus(const SyncStatus(phase: SyncPhase.hydratingQuotes));
      final quotesSnap = await _firestore
          .collection('quotes')
          .orderBy('sortOrder')
          .get();
      final quotes = quotesSnap.docs.map(QuoteDto.fromSnapshot).toList();
      await contentRepo.saveQuotes(quotes);

      _updateStatus(const SyncStatus(phase: SyncPhase.hydratingAchievements));
      final achievementsSnap = await _firestore
          .collection('achievements')
          .orderBy('sortOrder')
          .get();
      final achievements = achievementsSnap.docs
          .map(AchievementDto.fromSnapshot)
          .toList();
      await userDataRepo.saveSystemAchievements(achievements);

      await isar.writeTxn(() async {
        final m =
            await isar.isarSyncMetadatas
                .filter()
                .collectionKeyEqualTo('hydration_phase')
                .findFirst() ??
            IsarSyncMetadata();
        m.collectionKey = 'hydration_phase';
        m.lastSyncedAt = DateTime.now().toUtc();
        m.isInitialSyncComplete = false;
        m.recordCount = 2;
        await isar.isarSyncMetadatas.put(m);
      });
      currentPhase = 2;
    }

    // Phase 3: stories (all 127 biographies)
    if (currentPhase < 3) {
      _updateStatus(const SyncStatus(phase: SyncPhase.hydratingStories));

      final storiesSnap = await _firestore
          .collection('stories')
          .where('isPublished', isEqualTo: true)
          .orderBy('sortOrder')
          .get();

      final stories = storiesSnap.docs.map(StoryDto.fromSnapshot).toList();
      await storyRepo.saveStories(stories);

      // Find max server updatedAt and last doc id for compound cursor baseline
      DateTime maxUpdatedAt = DateTime.fromMillisecondsSinceEpoch(0);
      String lastDocId = '';
      for (final doc in storiesSnap.docs) {
        final docUpdatedAt = (doc.data()['updatedAt'] as Timestamp?)?.toDate();
        if (docUpdatedAt != null &&
            (docUpdatedAt.isAfter(maxUpdatedAt) ||
                docUpdatedAt.isAtSameMomentAs(maxUpdatedAt))) {
          maxUpdatedAt = docUpdatedAt;
          lastDocId = doc.id;
        }
      }

      // Atomically mark initial hydration complete and record stories checkpoint
      await isar.writeTxn(() async {
        final storyMeta = IsarSyncMetadata()
          ..collectionKey = 'stories'
          ..lastSyncedAt = maxUpdatedAt
          ..lastSyncedDocId = lastDocId
          ..isInitialSyncComplete = true
          ..recordCount = stories.length;
        await isar.isarSyncMetadatas.put(storyMeta);

        final initialMeta = IsarSyncMetadata()
          ..collectionKey = 'initial_hydration'
          ..lastSyncedAt = DateTime.now().toUtc()
          ..isInitialSyncComplete = true
          ..recordCount = stories.length;
        await isar.isarSyncMetadatas.put(initialMeta);

        final phaseM =
            await isar.isarSyncMetadatas
                .filter()
                .collectionKeyEqualTo('hydration_phase')
                .findFirst() ??
            IsarSyncMetadata();
        phaseM.collectionKey = 'hydration_phase';
        phaseM.lastSyncedAt = DateTime.now().toUtc();
        phaseM.isInitialSyncComplete = true;
        phaseM.recordCount = 3;
        await isar.isarSyncMetadatas.put(phaseM);
      });
    }
  }

  // ==================== 2. Delta Synchronization ====================

  /// Executes deterministic compound-cursor delta sync for stories.
  /// Cursor: (updatedAt, documentId)
  Future<void> performDeltaSync() async {
    _updateStatus(const SyncStatus(phase: SyncPhase.deltaSyncing));

    final storyMeta = await isar.isarSyncMetadatas
        .filter()
        .collectionKeyEqualTo('stories')
        .findFirst();

    DateTime? lastSyncedAt = storyMeta?.lastSyncedAt;
    String? lastDocId = storyMeta?.lastSyncedDocId;

    bool hasMore = true;
    const int pageSize = 50;

    while (hasMore) {
      Query<Map<String, dynamic>> query = _firestore
          .collection('stories')
          .where('isPublished', isEqualTo: true)
          .orderBy('updatedAt')
          .orderBy('id');

      if (lastSyncedAt != null && lastDocId != null && lastDocId.isNotEmpty) {
        query = query.startAfter([Timestamp.fromDate(lastSyncedAt), lastDocId]);
      } else if (lastSyncedAt != null) {
        query = query.startAfter([Timestamp.fromDate(lastSyncedAt)]);
      }

      final snapshot = await query.limit(pageSize).get();
      if (snapshot.docs.isEmpty) {
        hasMore = false;
        break;
      }

      final updatedStories = <Story>[];
      DateTime maxServerUpdatedAt =
          lastSyncedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      String lastProcessedDocId = lastDocId ?? '';

      for (final doc in snapshot.docs) {
        final story = StoryDto.fromSnapshot(doc);
        updatedStories.add(story);

        final rawUpdatedAt =
            (doc.data()['updatedAt'] as Timestamp?)?.toDate().toUtc() ??
            story.updatedAt?.toUtc();
        final docUpdatedAt = rawUpdatedAt ?? DateTime.now().toUtc();
        if (docUpdatedAt.isAfter(maxServerUpdatedAt) ||
            docUpdatedAt.isAtSameMomentAs(maxServerUpdatedAt)) {
          maxServerUpdatedAt = docUpdatedAt;
          lastProcessedDocId = doc.id;
        }
      }

      // ATOMIC COMMIT: local entity upserts + checkpoint advancement in the EXACT SAME transaction
      await isar.writeTxn(() async {
        for (final story in updatedStories) {
          final existing = await isar.isarStorys
              .filter()
              .canonicalIdEqualTo(story.id)
              .findFirst();

          final isarModel = IsarStoryMapper.toIsar(story);
          if (existing != null) {
            isarModel.id = existing.id;
          }
          await isar.isarStorys.put(isarModel);
        }

        final m =
            await isar.isarSyncMetadatas
                .filter()
                .collectionKeyEqualTo('stories')
                .findFirst() ??
            IsarSyncMetadata();
        m.collectionKey = 'stories';
        m.lastSyncedAt = maxServerUpdatedAt;
        m.lastSyncedDocId = lastProcessedDocId;
        m.isInitialSyncComplete = true;
        await isar.isarSyncMetadatas.put(m);
      });

      lastSyncedAt = maxServerUpdatedAt;
      lastDocId = lastProcessedDocId;

      if (snapshot.docs.length < pageSize) {
        hasMore = false;
      }
    }

    // Reconcile unpublished and deleted stories
    await reconcileDeletedOrUnpublishedStories();
  }

  /// Reconciles local published stories with remote published IDs.
  /// Any local story no longer published remotely is marked un-published or removed.
  Future<void> reconcileDeletedOrUnpublishedStories() async {
    _updateStatus(const SyncStatus(phase: SyncPhase.reconciling));

    final remotePublishedSnap = await _firestore
        .collection('stories')
        .where('isPublished', isEqualTo: true)
        .get();

    final remotePublishedIds = remotePublishedSnap.docs
        .map((d) => d.id)
        .toSet();
    final localIds = await storyRepo.getAllLocalCanonicalIds();

    final staleOrUnpublished = localIds
        .where((id) => !remotePublishedIds.contains(id))
        .toList();
    if (staleOrUnpublished.isNotEmpty) {
      // Remove stale/unpublished records so reader queries immediately reflect remote state
      await storyRepo.deleteStoriesByCanonicalIds(staleOrUnpublished);
    }
  }

  // ==================== 3. Mutation Queue Draining ====================

  /// Drains durable offline mutations strictly for [uid].
  Future<void> drainMutationQueue(String uid) async {
    if (uid != _activeUid) return; // Strict session isolation check

    if (_isDrainingQueue) {
      _pendingDrainRequested = true;
      return;
    }
    _isDrainingQueue = true;

    try {
      _updateStatus(const SyncStatus(phase: SyncPhase.drainingQueue));
      final pendingItems = await userDataRepo.getPendingQueueItems(uid);
      if (pendingItems.isEmpty) return;

      for (final item in pendingItems) {
        // Guard against race if user switched mid-drain
        if (uid != _activeUid) break;

        // Poison / Max retry handling (skip to prevent head-of-line blocking)
        if (item.retryCount >= 5) {
          continue;
        }

        try {
          final payload = jsonDecode(item.payloadJson) as Map<String, dynamic>;

          switch (item.entityType) {
            case 'progress':
              final Map<String, dynamic> firestorePayload = Map.from(payload);
              if (payload['lastReadAt'] is String) {
                final dt = DateTime.tryParse(payload['lastReadAt'] as String);
                if (dt != null) firestorePayload['lastReadAt'] = Timestamp.fromDate(dt);
              }
              if (payload['completedAt'] is String) {
                final dt = DateTime.tryParse(payload['completedAt'] as String);
                if (dt != null) firestorePayload['completedAt'] = Timestamp.fromDate(dt);
              }
              firestorePayload['updatedAt'] = FieldValue.serverTimestamp();
              await _firestore
                  .collection('users')
                  .doc(uid)
                  .collection('progress')
                  .doc(item.entityId)
                  .set(firestorePayload, SetOptions(merge: true));
              break;

            case 'bookmark':
              if (item.operationType == 'delete') {
                await _firestore
                    .collection('users')
                    .doc(uid)
                    .collection('bookmarks')
                    .doc(item.entityId)
                    .delete();
              } else {
                final Map<String, dynamic> firestorePayload = Map.from(payload);
                if (payload['createdAt'] is String) {
                  final dt = DateTime.tryParse(payload['createdAt'] as String);
                  if (dt != null) firestorePayload['createdAt'] = Timestamp.fromDate(dt);
                }
                await _firestore
                    .collection('users')
                    .doc(uid)
                    .collection('bookmarks')
                    .doc(item.entityId)
                    .set(firestorePayload, SetOptions(merge: true));
              }
              break;

            case 'user_achievement':
              final isUnlocked = payload['isUnlocked'] == true;
              if (!isUnlocked) {
                // Non-unlocked achievements are not persisted to Firestore per security rules
                await userDataRepo.removeQueueItems([item.id]);
                continue;
              }
              final Map<String, dynamic> firestorePayload = Map.from(payload);
              if (payload['unlockedAt'] is String) {
                final dt = DateTime.tryParse(payload['unlockedAt'] as String);
                if (dt != null) firestorePayload['unlockedAt'] = Timestamp.fromDate(dt);
              }
              firestorePayload['updatedAt'] = FieldValue.serverTimestamp();
              await _firestore
                  .collection('users')
                  .doc(uid)
                  .collection('achievements')
                  .doc(item.entityId)
                  .set(firestorePayload, SetOptions(merge: true));
              break;

          case 'learning_progress':
            final Map<String, dynamic> firestorePayload = Map.from(payload);
            if (payload['videoCompletedAt'] is String) {
              final dt =
                  DateTime.tryParse(payload['videoCompletedAt'] as String);
              if (dt != null) {
                firestorePayload['videoCompletedAt'] = Timestamp.fromDate(dt);
              }
            }
            if (payload['quizCompletedAt'] is String) {
              final dt =
                  DateTime.tryParse(payload['quizCompletedAt'] as String);
              if (dt != null) {
                firestorePayload['quizCompletedAt'] = Timestamp.fromDate(dt);
              }
            }
            firestorePayload['updatedAt'] = FieldValue.serverTimestamp();
            await _firestore
                .collection('users')
                .doc(uid)
                .collection('learning_progress')
                .doc(item.entityId)
                .set(firestorePayload, SetOptions(merge: true));
            break;

          default:
            // Unknown entity, mark poison
            await userDataRepo.updateQueueItemFailure(
              item.id,
              999,
              'Unknown entity type: ${item.entityType}',
            );
            continue;
        }

        // Successfully dispatched: remove from queue
        await userDataRepo.removeQueueItems([item.id]);
      } catch (e) {
        final errStr = e.toString();
        // Classify permanent vs transient error
        if (errStr.contains('permission-denied') ||
            errStr.contains('PERMISSION_DENIED')) {
          // Permanent failure: mark poison so it doesn't block other entities
          await userDataRepo.updateQueueItemFailure(item.id, 999, errStr);
        } else {
          // Transient failure: record attempt and backoff
          await userDataRepo.updateQueueItemFailure(
            item.id,
            item.retryCount + 1,
            errStr,
          );
        }
      }
    }
  } finally {
    _isDrainingQueue = false;
    if (_pendingDrainRequested && !_isDisposed && _activeUid != null) {
      _pendingDrainRequested = false;
      scheduleMicrotask(() => drainMutationQueue(_activeUid!));
    }
  }
}

  // ==================== 4. Remote User Data Sync ====================

  /// Pulls remote progress, bookmarks, and achievements for [uid], respecting local in-flight mutations.
  Future<void> syncRemoteUserData(String uid) async {
    if (uid != _activeUid) return;

    // 1. User Progress
    final progressSnap = await _firestore
        .collection('users')
        .doc(uid)
        .collection('progress')
        .get();

    final remoteCompletedStoryIds = <String>{};
    for (final doc in progressSnap.docs) {
      final remoteProg = UserProgressDto.fromSnapshot(doc);
      if (remoteProg.isCompleted) {
        remoteCompletedStoryIds.add(remoteProg.storyId);
      }
      // In-flight precedence check: saveProgress with enqueue: false skips if pending local mutation exists
      await userDataRepo.saveProgress(uid, remoteProg, enqueue: false);
    }

    // Bidirectional reconciliation: if local has a completed story not in Firestore, enqueue and drain it
    final localCompletedProgress = await userDataRepo.getCompletedProgress(uid);
    for (final lp in localCompletedProgress) {
      if (lp.isCompleted && !remoteCompletedStoryIds.contains(lp.storyId)) {
        await userDataRepo.saveProgress(uid, lp, enqueue: true);
        unawaited(drainMutationQueue(uid));
      }
    }

    // 2. Bookmarks
    final bookmarksSnap = await _firestore
        .collection('users')
        .doc(uid)
        .collection('bookmarks')
        .get();

    final remoteBookmarks = bookmarksSnap.docs
        .map(BookmarkDto.fromSnapshot)
        .toList();
    await userDataRepo.saveBookmarksFromRemote(uid, remoteBookmarks);

    // 3. User Achievements
    final achievementsSnap = await _firestore
        .collection('users')
        .doc(uid)
        .collection('achievements')
        .get();

    final remoteAchievementIds = <String>{};
    for (final doc in achievementsSnap.docs) {
      remoteAchievementIds.add(doc.id);
      final remoteUa = UserAchievementDto.fromSnapshot(doc);
      await userDataRepo.saveUserAchievement(uid, remoteUa, enqueue: false);
    }

    // Bidirectional reconciliation: if local has an unlocked achievement not in Firestore, enqueue and drain it
    final localAchievements = await userDataRepo.getUserAchievements(uid);
    for (final lua in localAchievements) {
      if (lua.isUnlocked && !remoteAchievementIds.contains(lua.achievementId)) {
        await userDataRepo.saveUserAchievement(uid, lua, enqueue: true);
        unawaited(drainMutationQueue(uid));
      }
    }

    // 4. Children's Learning Progress
    if (learningProgressRepo != null) {
      final learningSnap = await _firestore
          .collection('users')
          .doc(uid)
          .collection('learning_progress')
          .get();

      for (final doc in learningSnap.docs) {
        final remoteProg = UserLearningProgressDto.fromSnapshot(
          doc,
          fallbackUserId: uid,
        );
        await learningProgressRepo!.saveProgress(
          uid,
          remoteProg,
          enqueue: false,
        );
      }
    }
  }
}
