import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/canonical_id_resolver.dart';
import '../../domain/story.dart';
import '../../domain/story_repository.dart';
import '../../domain/story_summary.dart';
import 'story_dto.dart';

/// Concrete Firestore implementation of [StoryRepository].
class FirestoreStoryRepository implements StoryRepository {
  final FirebaseFirestore _firestore;

  FirestoreStoryRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('stories');

  static StorySummary _toSummary(Story s) => StorySummary(
    id: s.id,
    legacyId: s.legacyId,
    name: s.name,
    normalizedName: s.normalizedName,
    searchKeywords: s.searchKeywords,
    laqab: s.laqab,
    medallion: s.medallion,
    teaser: s.teaser,
    categoryIds: s.categoryIds,
    sortOrder: s.sortOrder,
    isPublished: s.isPublished,
  );

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async {
    Query<Map<String, dynamic>> query = _collection
        .where('isPublished', isEqualTo: true)
        .orderBy('sortOrder', descending: false);

    if (limit != null && limit > 0) {
      query = query.limit(limit);
    }

    final snapshot = await query.get();
    return snapshot.docs.map(StoryDto.fromSnapshot).toList();
  }

  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async {
    final stories = await getPublishedStories(limit: limit, offset: offset);
    return stories.map(_toSummary).toList();
  }

  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async {
    final query = _collection
        .where('isPublished', isEqualTo: true)
        .where('categoryIds', arrayContains: categoryId)
        .orderBy('sortOrder', descending: false);

    final snapshot = await query.get();
    return snapshot.docs.map(StoryDto.fromSnapshot).toList();
  }

  @override
  Future<Story?> getStoryById(String idOrLegacy) async {
    final canonicalId = CanonicalIdResolver.toCanonicalId(idOrLegacy);

    // Direct lookup by canonical document ID
    final docSnap = await _collection.doc(canonicalId).get();
    if (docSnap.exists) {
      return StoryDto.fromSnapshot(docSnap);
    }

    // Fallback: search by legacyId field if document was not found by docId
    final legacyQuery = await _collection
        .where('legacyId', isEqualTo: idOrLegacy)
        .limit(1)
        .get();

    if (legacyQuery.docs.isNotEmpty) {
      return StoryDto.fromSnapshot(legacyQuery.docs.first);
    }

    return null;
  }

  @override
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  }) async {
    final query = _collection
        .where('updatedAt', isGreaterThan: Timestamp.fromDate(sinceTimestamp))
        .orderBy('updatedAt', descending: false)
        .limit(limit);

    final snapshot = await query.get();
    return snapshot.docs.map(StoryDto.fromSnapshot).toList();
  }

  @override
  Stream<List<Story>> watchPublishedStories() {
    return _collection
        .where('isPublished', isEqualTo: true)
        .orderBy('sortOrder', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(StoryDto.fromSnapshot).toList());
  }

  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() {
    return watchPublishedStories().map((list) => list.map(_toSummary).toList());
  }
}
