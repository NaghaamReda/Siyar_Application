import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_content_repository.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_dashboard_metrics.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_exceptions.dart';
import 'package:siyar_al_sahaba/features/admin/domain/audit_record.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

class FakeAdminContentRepository implements AdminContentRepository {
  final Map<String, Story> stories = {};
  final Map<String, Category> categories = {};
  final Map<String, ReferenceWork> references = {};
  final List<AuditRecord> auditLogs = [];

  @override
  Future<AdminDashboardMetrics> getLiveMetrics() async {
    final pubCount = stories.values.where((s) => s.isPublished).length;
    final draftCount = stories.values.where((s) => !s.isPublished).length;
    return AdminDashboardMetrics(
      totalStories: stories.length,
      publishedStories: pubCount,
      draftStories: draftCount,
      totalCategories: categories.length,
      totalQuotes: 3,
      totalWisdom: 3,
      totalTimeline: 14,
      totalReferences: references.length,
      totalAchievements: 5,
      totalUsers: 1,
      lastCalculatedAt: DateTime.utc(2026, 9, 18),
    );
  }

  @override
  Future<List<Story>> getAllStories({bool includeDrafts = true}) async {
    if (includeDrafts) return stories.values.toList();
    return stories.values.where((s) => s.isPublished).toList();
  }

  @override
  Future<Story?> getStoryById(String id) async => stories[id];

  @override
  Future<void> saveStory(
    Story story, {
    required String actorUid,
    required String actorEmail,
    bool confirmHistoricalProseEdit = false,
  }) async {
    final existing = stories[story.id];
    if (existing != null) {
      final proseChanged = existing.sections != story.sections;
      if (proseChanged && !confirmHistoricalProseEdit) {
        throw HistoricalProseProtectedException(
          message:
              'Historical prose modification requires explicit confirmation',
          storyId: story.id,
          legacyId: story.legacyId,
        );
      }
    }
    stories[story.id] = story;
    auditLogs.add(
      AuditRecord(
        id: 'log-${auditLogs.length + 1}',
        timestamp: DateTime.now().toUtc(),
        actorUid: actorUid,
        actorEmail: actorEmail,
        action: existing != null ? 'UPDATE' : 'CREATE',
        entityType: 'story',
        entityId: story.id,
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
    final existing = stories[storyId];
    if (existing != null) {
      stories[storyId] = existing.copyWith(isPublished: isPublished);
      auditLogs.add(
        AuditRecord(
          id: 'log-${auditLogs.length + 1}',
          timestamp: DateTime.now().toUtc(),
          actorUid: actorUid,
          actorEmail: actorEmail,
          action: isPublished ? 'PUBLISH' : 'UNPUBLISH',
          entityType: 'story',
          entityId: storyId,
        ),
      );
    }
  }

  @override
  Future<void> deleteStory(
    String storyId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    stories.remove(storyId);
    auditLogs.add(
      AuditRecord(
        id: 'log-${auditLogs.length + 1}',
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
  Future<List<Category>> getAllCategories() async => categories.values.toList();

  @override
  Future<void> saveCategory(
    Category category, {
    required String actorUid,
    required String actorEmail,
  }) async {
    categories[category.id] = category;
  }

  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final referencing = stories.values
        .where((s) => s.categoryIds.contains(categoryId))
        .map((s) => s.id)
        .toList();
    if (referencing.isNotEmpty) {
      throw ReferentialIntegrityException(
        message: 'Cannot delete category referenced by stories',
        entityType: 'category',
        entityId: categoryId,
        referencingCount: referencing.length,
        referencingStoryIds: referencing,
      );
    }
    categories.remove(categoryId);
  }

  @override
  Future<List<ReferenceWork>> getAllReferences() async =>
      references.values.toList();

  @override
  Future<void> saveReference(
    ReferenceWork reference, {
    required String actorUid,
    required String actorEmail,
  }) async {
    references[reference.id] = reference;
  }

  @override
  Future<void> deleteReference(
    String referenceId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    final referencing = stories.values
        .where((s) => s.citations.any((c) => c.refId == referenceId))
        .map((s) => s.id)
        .toList();
    if (referencing.isNotEmpty) {
      throw ReferentialIntegrityException(
        message: 'Cannot delete reference work cited by stories',
        entityType: 'reference',
        entityId: referenceId,
        referencingCount: referencing.length,
        referencingStoryIds: referencing,
      );
    }
    references.remove(referenceId);
  }

  @override
  Future<List<Achievement>> getAllAchievements() async => [];
  @override
  Future<void> saveAchievement(
    Achievement achievement, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> deleteAchievement(
    String achievementId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  final Map<String, Quote> quotes = {};
  final Map<String, WisdomArticle> wisdom = {};

  @override
  Future<List<Quote>> getAllQuotes() async => quotes.values.toList();
  @override
  Future<void> saveQuote(
    Quote quote, {
    required String actorUid,
    required String actorEmail,
  }) async {
    quotes[quote.id] = quote;
  }

  @override
  Future<void> deleteQuote(
    String quoteId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    quotes.remove(quoteId);
  }

  @override
  Future<List<TimelineEvent>> getAllTimeline() async => [];
  @override
  Future<void> saveTimeline(
    TimelineEvent event, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> deleteTimeline(
    String eventId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<WisdomArticle>> getAllWisdom() async => wisdom.values.toList();
  @override
  Future<void> saveWisdom(
    WisdomArticle wisdomArticle, {
    required String actorUid,
    required String actorEmail,
  }) async {
    wisdom[wisdomArticle.id] = wisdomArticle;
  }

  @override
  Future<void> deleteWisdom(
    String wisdomId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    wisdom.remove(wisdomId);
  }

  @override
  Future<List<AuditRecord>> getAuditLogs({
    int limit = 50,
    String? entityType,
  }) async {
    return auditLogs;
  }

  @override
  Future<void> logAudit(AuditRecord record) async {
    auditLogs.add(record);
  }

  @override
  Future<Map<String, dynamic>> lookupUserAccount(String identifier) async {
    if (identifier == 'admin@siyar.local' || identifier == 'uid-admin-123') {
      return {
        'uid': 'uid-admin-123',
        'email': 'admin@siyar.local',
        'emailVerified': true,
        'displayName': 'المشرف العام',
        'disabled': false,
        'creationTime': '2026-01-01T00:00:00Z',
        'lastSignInTime': '2026-09-18T10:00:00Z',
        'providerIds': ['password'],
      };
    }
    throw AdminUserLookupException('User not found');
  }
}

void main() {
  group('Phase 06: Admin Domain Models & Exceptions', () {
    test('1. AdminDashboardMetrics equality and calculation', () {
      final now = DateTime.utc(2026, 9, 18, 12, 0);
      final m1 = AdminDashboardMetrics(
        totalStories: 127,
        publishedStories: 125,
        draftStories: 2,
        totalCategories: 6,
        totalQuotes: 3,
        totalWisdom: 3,
        totalTimeline: 14,
        totalReferences: 10,
        totalAchievements: 5,
        totalUsers: 12,
        lastCalculatedAt: now,
      );

      final m2 = AdminDashboardMetrics(
        totalStories: 127,
        publishedStories: 125,
        draftStories: 2,
        totalCategories: 6,
        totalQuotes: 3,
        totalWisdom: 3,
        totalTimeline: 14,
        totalReferences: 10,
        totalAchievements: 5,
        totalUsers: 12,
        lastCalculatedAt: now,
      );

      expect(m1, equals(m2));
      expect(m1.hashCode, equals(m2.hashCode));
      expect(m1.totalStories, 127);
      expect(m1.publishedStories + m1.draftStories, m1.totalStories);
    });

    test('2. AuditRecord serialization, deserialization, and equality', () {
      final now = DateTime.utc(2026, 9, 18, 14, 0);
      final record = AuditRecord(
        id: 'audit-101',
        timestamp: now,
        actorUid: 'admin-uid-1',
        actorEmail: 'admin@siyar.local',
        action: 'UPDATE',
        entityType: 'story',
        entityId: 'bura-a',
        details: {'name': 'البراء بن مالك', 'sortOrder': 41},
      );

      final map = record.toMap();
      expect(map['id'], 'audit-101');
      expect(map['actorUid'], 'admin-uid-1');
      expect(map['action'], 'UPDATE');
      expect(map['entityId'], 'bura-a');

      final fromMapRecord = AuditRecord.fromMap(map);
      expect(fromMapRecord.id, record.id);
      expect(fromMapRecord.actorUid, record.actorUid);
      expect(fromMapRecord.action, record.action);
      expect(fromMapRecord.entityId, record.entityId);
      expect(fromMapRecord.details?['name'], 'البراء بن مالك');
    });

    test('3. Exceptions carry appropriate metadata and codes', () {
      final refEx = ReferentialIntegrityException(
        message: 'Cannot delete category',
        entityType: 'category',
        entityId: 'kholafa',
        referencingCount: 4,
        referencingStoryIds: ['abu-bakr', 'umar', 'uthman', 'ali'],
      );
      expect(refEx.code, 'referential_integrity_violation');
      expect(refEx.referencingCount, 4);
      expect(refEx.referencingStoryIds.length, 4);

      final proseEx = HistoricalProseProtectedException(
        message: 'Protected prose cannot be modified without confirmation',
        storyId: 'bura-a',
        legacyId: "bura'a",
      );
      expect(proseEx.code, 'historical_prose_protected');
      expect(proseEx.storyId, 'bura-a');
      expect(proseEx.legacyId, "bura'a");

      final lookupEx = AdminUserLookupException('User not found');
      expect(lookupEx.code, 'user_lookup_failed');
    });
  });

  group('Phase 06: Admin Repository Invariants', () {
    late FakeAdminContentRepository repo;

    setUp(() {
      repo = FakeAdminContentRepository();

      repo.categories['kholafa'] = const Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'أئمة الهدى',
        sortOrder: 1,
        storyCount: 4,
      );

      repo.references['ref-01'] = const ReferenceWork(
        id: 'ref-01',
        title: 'السيرة النبوية',
        author: 'ابن هشام',
        deathYear: 'ت ٢١٨هـ',
        deathYearAH: 218,
        sortOrder: 1,
      );

      repo.stories['abu-bakr'] = const Story(
        id: 'abu-bakr',
        legacyId: 'abu-bakr',
        name: 'أبو بكر الصديق',
        normalizedName: 'ابو بكر الصديق',
        searchKeywords: ['ابو', 'بكر', 'الصديق'],
        medallion: 'أ',
        teaser: 'أول الخلفاء الراشدين',
        categoryIds: ['kholafa'],
        summary: 'خليفة رسول الله',
        sections: [
          StorySection(title: 'إسلامه', body: 'أول من أسلم من الرجال الأحرار.'),
        ],
        citations: [
          StoryCitation(rawText: 'السيرة النبوية لابن هشام', refId: 'ref-01'),
        ],
        sortOrder: 1,
        isPublished: true,
      );
    });

    test(
      '1. Historical prose protection blocks unauthorized modification',
      () async {
        final modified = repo.stories['abu-bakr']!.copyWith(
          sections: const [
            StorySection(title: 'إسلامه', body: 'تعديل غير مصرح به على المتن'),
          ],
        );

        expect(
          () => repo.saveStory(
            modified,
            actorUid: 'admin-1',
            actorEmail: 'admin@siyar.local',
            confirmHistoricalProseEdit: false,
          ),
          throwsA(isA<HistoricalProseProtectedException>()),
        );

        // When confirmation flag is true, saving succeeds
        await repo.saveStory(
          modified,
          actorUid: 'admin-1',
          actorEmail: 'admin@siyar.local',
          confirmHistoricalProseEdit: true,
        );
        expect(
          repo.stories['abu-bakr']!.sections.first.body,
          'تعديل غير مصرح به على المتن',
        );
      },
    );

    test(
      '2. Referential integrity blocks deletion of in-use Category',
      () async {
        expect(
          () => repo.deleteCategory(
            'kholafa',
            actorUid: 'admin-1',
            actorEmail: 'admin@siyar.local',
          ),
          throwsA(isA<ReferentialIntegrityException>()),
        );
        expect(repo.categories.containsKey('kholafa'), isTrue);
      },
    );

    test(
      '3. Referential integrity blocks deletion of in-use ReferenceWork',
      () async {
        expect(
          () => repo.deleteReference(
            'ref-01',
            actorUid: 'admin-1',
            actorEmail: 'admin@siyar.local',
          ),
          throwsA(isA<ReferentialIntegrityException>()),
        );
        expect(repo.references.containsKey('ref-01'), isTrue);
      },
    );

    test('4. Safe unpublishing is distinct from deletion', () async {
      // Unpublish story
      await repo.setStoryPublishStatus(
        'abu-bakr',
        false,
        actorUid: 'admin-1',
        actorEmail: 'admin@siyar.local',
      );

      // Story document is preserved
      expect(repo.stories.containsKey('abu-bakr'), isTrue);
      expect(repo.stories['abu-bakr']!.isPublished, isFalse);

      // Public stories list excludes drafts
      final publicStories = await repo.getAllStories(includeDrafts: false);
      expect(publicStories.any((s) => s.id == 'abu-bakr'), isFalse);

      // Admin all-stories list still includes it
      final allStories = await repo.getAllStories(includeDrafts: true);
      expect(allStories.any((s) => s.id == 'abu-bakr'), isTrue);

      // Metrics reflect draft vs published
      final metrics = await repo.getLiveMetrics();
      expect(metrics.totalStories, 1);
      expect(metrics.publishedStories, 0);
      expect(metrics.draftStories, 1);
    });

    test('5. Privileged user lookup via function abstraction', () async {
      final user = await repo.lookupUserAccount('admin@siyar.local');
      expect(user['uid'], 'uid-admin-123');
      expect(user['email'], 'admin@siyar.local');
      expect(user.containsKey('password'), isFalse);
      expect(user.containsKey('token'), isFalse);

      expect(
        () => repo.lookupUserAccount('nonexistent@user.com'),
        throwsA(isA<AdminUserLookupException>()),
      );
    });
  });
}
