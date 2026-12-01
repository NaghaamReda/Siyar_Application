import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart' hide Category;

import '../../../core/config/firebase_regions.dart';

import '../../achievements/data/firestore/achievement_dto.dart';
import '../../achievements/domain/achievement.dart';
import '../../achievements/domain/system_achievements.dart';
import '../../categories/data/firestore/category_dto.dart';
import '../../categories/domain/category.dart';
import '../../quotes/data/firestore/quote_dto.dart';
import '../../quotes/domain/quote.dart';
import '../../references/data/firestore/reference_work_dto.dart';
import '../../references/domain/reference_work.dart';
import '../../stories/data/firestore/story_dto.dart';
import '../../stories/domain/story.dart';
import '../../timeline/data/firestore/timeline_event_dto.dart';
import '../../timeline/domain/timeline_event.dart';
import '../../wisdom/data/firestore/wisdom_article_dto.dart';
import '../../wisdom/domain/wisdom_article.dart';
import '../domain/admin_content_repository.dart';
import '../domain/admin_dashboard_metrics.dart';
import '../domain/admin_exceptions.dart';
import '../domain/audit_record.dart';

/// Concrete Firestore implementation of [AdminContentRepository].
class FirestoreAdminContentRepository implements AdminContentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  FirestoreAdminContentRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(
             region: FirebaseRegions.functionsRegion,
           );

  CollectionReference<Map<String, dynamic>> get _storiesCol =>
      _firestore.collection('stories');
  CollectionReference<Map<String, dynamic>> get _categoriesCol =>
      _firestore.collection('categories');
  CollectionReference<Map<String, dynamic>> get _quotesCol =>
      _firestore.collection('quotes');
  CollectionReference<Map<String, dynamic>> get _wisdomCol =>
      _firestore.collection('wisdom');
  CollectionReference<Map<String, dynamic>> get _timelineCol =>
      _firestore.collection('timeline');
  CollectionReference<Map<String, dynamic>> get _referencesCol =>
      _firestore.collection('references');
  CollectionReference<Map<String, dynamic>> get _achievementsCol =>
      _firestore.collection('achievements');
  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _auditLogsCol =>
      _firestore.collection('audit_logs');

  @override
  Future<AdminDashboardMetrics> getLiveMetrics() async {
    try {
      final storiesTotalCountFuture = _storiesCol.count().get();
      final storiesPublishedCountFuture = _storiesCol
          .where('isPublished', isEqualTo: true)
          .count()
          .get();
      final storiesDraftCountFuture = _storiesCol
          .where('isPublished', isEqualTo: false)
          .count()
          .get();
      final categoriesCountFuture = _categoriesCol.count().get();
      final quotesCountFuture = _quotesCol.count().get();
      final wisdomCountFuture = _wisdomCol.count().get();
      final timelineCountFuture = _timelineCol.count().get();
      final referencesCountFuture = _referencesCol.count().get();
      final achievementsCountFuture = _achievementsCol.count().get();
      final usersCountFuture = _usersCol.count().get();

      final results = await Future.wait([
        storiesTotalCountFuture,
        storiesPublishedCountFuture,
        storiesDraftCountFuture,
        categoriesCountFuture,
        quotesCountFuture,
        wisdomCountFuture,
        timelineCountFuture,
        referencesCountFuture,
        achievementsCountFuture,
        usersCountFuture,
      ]);

      final firestoreAchievementCount = results[8].count ?? 0;
      final totalAchievements = firestoreAchievementCount > 0
          ? firestoreAchievementCount
          : SystemAchievements.all.length;

      return AdminDashboardMetrics(
        totalStories: results[0].count ?? 0,
        publishedStories: results[1].count ?? 0,
        draftStories: results[2].count ?? 0,
        totalCategories: results[3].count ?? 0,
        totalQuotes: results[4].count ?? 0,
        totalWisdom: results[5].count ?? 0,
        totalTimeline: results[6].count ?? 0,
        totalReferences: results[7].count ?? 0,
        totalAchievements: totalAchievements,
        totalUsers: results[9].count ?? 0,
        lastCalculatedAt: DateTime.now().toUtc(),
      );
    } catch (e) {
      debugPrint('Error getting live admin metrics: $e');
      rethrow;
    }
  }

  @override
  Future<List<Story>> getAllStories({bool includeDrafts = true}) async {
    Query<Map<String, dynamic>> query = _storiesCol.orderBy('sortOrder');
    if (!includeDrafts) {
      query = query.where('isPublished', isEqualTo: true);
    }
    final snap = await query.get();
    return snap.docs.map((doc) => StoryDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<Story?> getStoryById(String id) async {
    final doc = await _storiesCol.doc(id).get();
    if (!doc.exists) return null;
    return StoryDto.fromSnapshot(doc);
  }

  @override
  Future<void> saveStory(
    Story story, {
    required String actorUid,
    required String actorEmail,
    bool confirmHistoricalProseEdit = false,
  }) async {
    final docRef = _storiesCol.doc(story.id);
    final existingDoc = await docRef.get();

    final isNew = !existingDoc.exists;

    if (!isNew) {
      final existingStory = StoryDto.fromSnapshot(existingDoc);
      // Historical prose protection: check if embedded sections were altered
      final sectionsChanged = !listEquals(
        existingStory.sections,
        story.sections,
      );
      if (sectionsChanged && !confirmHistoricalProseEdit) {
        throw HistoricalProseProtectedException(
          message: 'تعديل النصوص التاريخية المهاجرة يتطلب تأكيداً صريحاً لحماية المحتوى الموثق.',
          storyId: story.id,
          legacyId: story.legacyId,
        );
      }
    }

    final data = StoryDto.toMap(story, isNew: isNew);
    await docRef.set(data, SetOptions(merge: true));

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: isNew ? 'CREATE' : 'UPDATE',
        entityType: 'story',
        entityId: story.id,
        details: {
          'name': story.name,
          'sortOrder': story.sortOrder,
          'isPublished': story.isPublished,
          'isNew': isNew,
        },
      ),
    );
  }

  @override
  Future<void> setStoryPublishStatus(
    String storyId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _storiesCol.doc(storyId).update({
      'isPublished': isPublished,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: isPublished ? 'PUBLISH' : 'UNPUBLISH',
        entityType: 'story',
        entityId: storyId,
        details: {'isPublished': isPublished},
      ),
    );
  }

  @override
  Future<void> deleteStory(
    String storyId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _storiesCol.doc(storyId).delete();

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: 'DELETE',
        entityType: 'story',
        entityId: storyId,
      ),
    );
  }

  @override
  Future<List<Category>> getAllCategories() async {
    final snap = await _categoriesCol.orderBy('sortOrder').get();
    return snap.docs.map((doc) => CategoryDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<void> saveCategory(
    Category category, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final docRef = _categoriesCol.doc(category.id);
    final exists = (await docRef.get()).exists;

    await docRef.set(CategoryDto.toMap(category), SetOptions(merge: true));

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: exists ? 'UPDATE' : 'CREATE',
        entityType: 'category',
        entityId: category.id,
        details: {'nameAr': category.nameAr, 'sortOrder': category.sortOrder},
      ),
    );
  }

  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    // Referential Integrity Check: Ensure no active stories reference this category
    final referencingStoriesSnap = await _storiesCol
        .where('categoryIds', arrayContains: categoryId)
        .limit(10)
        .get();

    if (referencingStoriesSnap.docs.isNotEmpty) {
      final storyIds = referencingStoriesSnap.docs.map((d) => d.id).toList();
      throw ReferentialIntegrityException(
        message:
            'لا يمكن حذف هذا التصنيف لأنه مرتبط بـ ${referencingStoriesSnap.docs.length} سيرة من الصحابة.',
        entityType: 'category',
        entityId: categoryId,
        referencingCount: referencingStoriesSnap.docs.length,
        referencingStoryIds: storyIds,
      );
    }

    await _categoriesCol.doc(categoryId).delete();

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: 'DELETE',
        entityType: 'category',
        entityId: categoryId,
      ),
    );
  }

  @override
  Future<List<Quote>> getAllQuotes() async {
    final snap = await _quotesCol.orderBy('sortOrder').get();
    return snap.docs.map((doc) => QuoteDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<void> saveQuote(
    Quote quote, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final docRef = _quotesCol.doc(quote.id);
    final exists = (await docRef.get()).exists;

    await docRef.set(QuoteDto.toMap(quote), SetOptions(merge: true));

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: exists ? 'UPDATE' : 'CREATE',
        entityType: 'quote',
        entityId: quote.id,
        details: {'source': quote.source, 'sortOrder': quote.sortOrder},
      ),
    );
  }

  @override
  Future<void> deleteQuote(
    String quoteId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _quotesCol.doc(quoteId).delete();

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: 'DELETE',
        entityType: 'quote',
        entityId: quoteId,
      ),
    );
  }

  @override
  Future<List<WisdomArticle>> getAllWisdom() async {
    final snap = await _wisdomCol.orderBy('sortOrder').get();
    return snap.docs.map((doc) => WisdomArticleDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<void> saveWisdom(
    WisdomArticle wisdom, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final docRef = _wisdomCol.doc(wisdom.id);
    final exists = (await docRef.get()).exists;

    await docRef.set(WisdomArticleDto.toMap(wisdom), SetOptions(merge: true));

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: exists ? 'UPDATE' : 'CREATE',
        entityType: 'wisdom',
        entityId: wisdom.id,
        details: {'title': wisdom.title, 'sortOrder': wisdom.sortOrder},
      ),
    );
  }

  @override
  Future<void> deleteWisdom(
    String wisdomId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _wisdomCol.doc(wisdomId).delete();

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: 'DELETE',
        entityType: 'wisdom',
        entityId: wisdomId,
      ),
    );
  }

  @override
  Future<List<TimelineEvent>> getAllTimeline() async {
    final snap = await _timelineCol.orderBy('sortOrder').get();
    return snap.docs.map((doc) => TimelineEventDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<void> saveTimeline(
    TimelineEvent event, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final docRef = _timelineCol.doc(event.id);
    final exists = (await docRef.get()).exists;

    await docRef.set(TimelineEventDto.toMap(event), SetOptions(merge: true));

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: exists ? 'UPDATE' : 'CREATE',
        entityType: 'timeline',
        entityId: event.id,
        details: {'title': event.title, 'sortOrder': event.sortOrder},
      ),
    );
  }

  @override
  Future<void> deleteTimeline(
    String eventId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _timelineCol.doc(eventId).delete();

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: 'DELETE',
        entityType: 'timeline',
        entityId: eventId,
      ),
    );
  }

  @override
  Future<List<ReferenceWork>> getAllReferences() async {
    final snap = await _referencesCol.orderBy('sortOrder').get();
    return snap.docs.map((doc) => ReferenceWorkDto.fromSnapshot(doc)).toList();
  }

  @override
  Future<void> saveReference(
    ReferenceWork reference, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final docRef = _referencesCol.doc(reference.id);
    final exists = (await docRef.get()).exists;

    await docRef.set(
      ReferenceWorkDto.toMap(reference),
      SetOptions(merge: true),
    );

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: exists ? 'UPDATE' : 'CREATE',
        entityType: 'reference',
        entityId: reference.id,
        details: {'title': reference.title, 'sortOrder': reference.sortOrder},
      ),
    );
  }

  @override
  Future<void> deleteReference(
    String referenceId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    // Referential Integrity Check: Verify no story citations reference this referenceId
    final allStories = await getAllStories();
    final referencing = <String>[];
    for (final s in allStories) {
      if (s.citations.any((c) => c.refId == referenceId)) {
        referencing.add(s.id);
      }
    }

    if (referencing.isNotEmpty) {
      throw ReferentialIntegrityException(
        message:
            'لا يمكن حذف هذا المرجع التوثيقي لأنه مستشهد به في ${referencing.length} سيرة من الصحابة.',
        entityType: 'reference',
        entityId: referenceId,
        referencingCount: referencing.length,
        referencingStoryIds: referencing,
      );
    }

    await _referencesCol.doc(referenceId).delete();

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: 'DELETE',
        entityType: 'reference',
        entityId: referenceId,
      ),
    );
  }

  @override
  Future<List<Achievement>> getAllAchievements() async {
    try {
      final snap = await _achievementsCol.orderBy('sortOrder').get();
      if (snap.docs.isEmpty) {
        return SystemAchievements.all;
      }
      final firestoreAchievements = snap.docs
          .map((doc) => AchievementDto.fromSnapshot(doc))
          .toList();
      final map = <String, Achievement>{
        for (final a in SystemAchievements.all) a.id: a,
      };
      for (final a in firestoreAchievements) {
        map[a.id] = a;
      }
      final list = map.values.toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    } catch (e) {
      debugPrint(
        'Error getting achievements from Firestore, falling back to canonical catalog: $e',
      );
      return SystemAchievements.all;
    }
  }

  @override
  Future<void> saveAchievement(
    Achievement achievement, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final docRef = _achievementsCol.doc(achievement.id);
    final exists = (await docRef.get()).exists;

    await docRef.set(
      AchievementDto.toMap(achievement),
      SetOptions(merge: true),
    );

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: exists ? 'UPDATE' : 'CREATE',
        entityType: 'achievement',
        entityId: achievement.id,
        details: {
          'titleAr': achievement.titleAr,
          'targetValue': achievement.targetValue,
        },
      ),
    );
  }

  @override
  Future<void> deleteAchievement(
    String achievementId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    await _achievementsCol.doc(achievementId).delete();

    await logAudit(
      AuditRecord(
        id: '',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: 'DELETE',
        entityType: 'achievement',
        entityId: achievementId,
      ),
    );
  }

  @override
  Future<List<AuditRecord>> getAuditLogs({
    int limit = 50,
    String? entityType,
  }) async {
    Query<Map<String, dynamic>> query = _auditLogsCol
        .orderBy('timestamp', descending: true)
        .limit(limit);
    if (entityType != null && entityType.isNotEmpty) {
      query = query.where('entityType', isEqualTo: entityType);
    }

    final snap = await query.get();
    return snap.docs
        .map((doc) => AuditRecord.fromMap(doc.data(), docId: doc.id))
        .toList();
  }

  @override
  Future<void> logAudit(AuditRecord record) async {
    try {
      final docRef = record.id.isNotEmpty
          ? _auditLogsCol.doc(record.id)
          : _auditLogsCol.doc();
      final data = record.toMap();
      data['id'] = docRef.id;
      // Authoritative server timestamp for Firestore rules enforcement
      data['timestamp'] = FieldValue.serverTimestamp();
      data['targetCollection'] = record.targetCollection;
      await docRef.set(data);
    } catch (e) {
      debugPrint('Warning: Failed to persist audit log: $e');
      // Do not suppress in tests, but in production audit failure shouldn't fail read ops
    }
  }

  @override
  Future<Map<String, dynamic>> lookupUserAccount(String identifier) async {
    try {
      final callable = _functions.httpsCallable('lookupUserAccount');
      final result = await callable.call<Map<String, dynamic>>({
        'query': identifier,
      });
      final data = result.data;
      if (data['success'] == true && data['user'] is Map) {
        return Map<String, dynamic>.from(data['user'] as Map);
      }
      throw AdminUserLookupException('لم يتم العثور على المستخدم.');
    } on FirebaseFunctionsException catch (e) {
      throw AdminUserLookupException(
        e.message ?? 'فشل الاستعلام عن المستخدم: ${e.code}',
        code: e.code,
      );
    } catch (e) {
      throw AdminUserLookupException('خطأ غير متوقع أثناء الاستعلام: $e');
    }
  }
}
