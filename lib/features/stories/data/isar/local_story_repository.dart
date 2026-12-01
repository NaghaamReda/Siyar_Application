import 'package:isar/isar.dart';

import '../../../../core/utils/canonical_id_resolver.dart';
import '../../domain/story.dart';
import '../../domain/story_repository.dart';
import '../../domain/story_summary.dart';
import 'isar_story.dart';

/// Local Isar implementation of [StoryRepository], acting as the offline SSOT.
class LocalStoryRepository implements StoryRepository {
  final Isar _isar;

  List<StorySummary>? _cachedSummaries;
  List<Story>? _cachedPublishedStories;

  LocalStoryRepository(this._isar);

  void _invalidateCache() {
    _cachedSummaries = null;
    _cachedPublishedStories = null;
  }

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async {
    if (limit == null && (offset == null || offset == 0)) {
      if (_cachedPublishedStories != null) {
        return _cachedPublishedStories!;
      }
    }

    var query = _isar.isarStorys
        .filter()
        .isPublishedEqualTo(true)
        .sortBySortOrder();

    List<IsarStory> results;
    if (offset != null && offset > 0) {
      results = await query.offset(offset).limit(limit ?? 9999).findAll();
    } else if (limit != null && limit > 0) {
      results = await query.limit(limit).findAll();
    } else {
      results = await query.findAll();
    }

    final stories = results.map(IsarStoryMapper.toDomain).toList();
    if (limit == null && (offset == null || offset == 0)) {
      _cachedPublishedStories = stories;
    }
    return stories;
  }

  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async {
    if (limit == null && (offset == null || offset == 0)) {
      if (_cachedSummaries != null) {
        return _cachedSummaries!;
      }
    }

    var query = _isar.isarStorys
        .filter()
        .isPublishedEqualTo(true)
        .sortBySortOrder();

    List<IsarStory> results;
    if (offset != null && offset > 0) {
      results = await query.offset(offset).limit(limit ?? 9999).findAll();
    } else if (limit != null && limit > 0) {
      results = await query.limit(limit).findAll();
    } else {
      results = await query.findAll();
    }

    final summaries = results.map(IsarStoryMapper.toSummary).toList();
    if (limit == null && (offset == null || offset == 0)) {
      _cachedSummaries = summaries;
    }
    return summaries;
  }

  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async {
    final results = await _isar.isarStorys
        .filter()
        .isPublishedEqualTo(true)
        .and()
        .categoryIdsElementEqualTo(categoryId)
        .sortBySortOrder()
        .findAll();

    return results.map(IsarStoryMapper.toDomain).toList();
  }

  @override
  Future<Story?> getStoryById(String idOrLegacy) async {
    final canonicalId = CanonicalIdResolver.toCanonicalId(idOrLegacy);

    // 1. Direct canonical lookup
    final isarStory = await _isar.isarStorys
        .filter()
        .canonicalIdEqualTo(canonicalId)
        .findFirst();

    if (isarStory != null) {
      return IsarStoryMapper.toDomain(isarStory);
    }

    // 2. Fallback legacy alias lookup
    final legacyStory = await _isar.isarStorys
        .filter()
        .legacyIdEqualTo(idOrLegacy)
        .findFirst();

    if (legacyStory != null) {
      return IsarStoryMapper.toDomain(legacyStory);
    }

    return null;
  }

  @override
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  }) async {
    final results = await _isar.isarStorys
        .filter()
        .updatedAtGreaterThan(sinceTimestamp)
        .sortByUpdatedAt()
        .limit(limit)
        .findAll();

    return results.map(IsarStoryMapper.toDomain).toList();
  }

  @override
  Stream<List<Story>> watchPublishedStories() {
    return _isar.isarStorys
        .filter()
        .isPublishedEqualTo(true)
        .sortBySortOrder()
        .watch(fireImmediately: true)
        .map((list) {
          final stories = list.map(IsarStoryMapper.toDomain).toList();
          _cachedPublishedStories = stories;
          return stories;
        });
  }

  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() {
    return _isar.isarStorys
        .filter()
        .isPublishedEqualTo(true)
        .sortBySortOrder()
        .watch(fireImmediately: true)
        .map((list) {
          final summaries = list.map(IsarStoryMapper.toSummary).toList();
          _cachedSummaries = summaries;
          return summaries;
        });
  }

  /// Bulk upsert for offline caching and delta synchronization.
  Future<void> saveStories(List<Story> stories) async {
    if (stories.isEmpty) return;
    final existingStories = await _isar.isarStorys.where().findAll();
    final existingMap = <String, IsarStory>{
      for (final s in existingStories) s.canonicalId: s,
    };

    final toUpsert = <IsarStory>[];
    for (final story in stories) {
      final isarModel = IsarStoryMapper.toIsar(story);
      final existing = existingMap[story.id];
      if (existing != null) {
        isarModel.id = existing.id;
      }
      toUpsert.add(isarModel);
    }

    await _isar.writeTxn(() async {
      await _isar.isarStorys.putAll(toUpsert);
    });
    _invalidateCache();
  }

  /// Atomically saves authoritative published stories and reconciles local state:
  /// - Any incoming story is upserted with [isPublished = true].
  /// - Any existing local story that was previously marked [isPublished == true]
  ///   but is absent from [publishedStories] is immediately marked [isPublished = false].
  /// - If [publishedStories] is empty, all currently published stories are unpublished.
  /// - All operations occur in a single atomic [writeTxn] using [putAll] for fast convergence.
  Future<void> saveAndReconcilePublishedStories(List<Story> publishedStories) async {
    final existingStories = await _isar.isarStorys.where().findAll();
    final existingMap = <String, IsarStory>{
      for (final s in existingStories) s.canonicalId: s,
    };

    final incomingIds = <String>{};
    final toUpsert = <IsarStory>[];

    for (final story in publishedStories) {
      incomingIds.add(story.id);
      final isarModel = IsarStoryMapper.toIsar(story);
      final existing = existingMap[story.id];
      if (existing != null) {
        isarModel.id = existing.id;
      }
      isarModel.isPublished = true;
      toUpsert.add(isarModel);
    }

    final toUnpublish = <IsarStory>[];
    for (final existing in existingStories) {
      if (existing.isPublished && !incomingIds.contains(existing.canonicalId)) {
        existing.isPublished = false;
        toUnpublish.add(existing);
      }
    }

    await _isar.writeTxn(() async {
      if (toUpsert.isNotEmpty) {
        await _isar.isarStorys.putAll(toUpsert);
      }
      if (toUnpublish.isNotEmpty) {
        await _isar.isarStorys.putAll(toUnpublish);
      }
    });

    _invalidateCache();
  }

  /// Retrieves all canonical IDs currently cached in local storage.
  Future<Set<String>> getAllLocalCanonicalIds() async {
    final results = await _isar.isarStorys.where().findAll();
    return results.map((s) => s.canonicalId).toSet();
  }

  /// Removes stories from Isar by canonical IDs (for remote deletion reconciliation).
  Future<void> deleteStoriesByCanonicalIds(List<String> canonicalIds) async {
    if (canonicalIds.isEmpty) return;
    await _isar.writeTxn(() async {
      for (final id in canonicalIds) {
        final existing = await _isar.isarStorys
            .filter()
            .canonicalIdEqualTo(id)
            .findFirst();
        if (existing != null) {
          await _isar.isarStorys.delete(existing.id);
        }
      }
    });
    _invalidateCache();
  }

  /// Updates the publication status of a cached story.
  Future<void> setPublishStatus(String canonicalId, bool isPublished) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.isarStorys
          .filter()
          .canonicalIdEqualTo(canonicalId)
          .findFirst();
      if (existing != null) {
        existing.isPublished = isPublished;
        await _isar.isarStorys.put(existing);
      }
    });
    _invalidateCache();
  }
}
