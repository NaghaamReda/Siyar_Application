import '../../achievements/domain/achievement.dart';
import '../../categories/domain/category.dart';
import '../../quotes/domain/quote.dart';
import '../../references/domain/reference_work.dart';
import '../../stories/domain/story.dart';
import '../../timeline/domain/timeline_event.dart';
import '../../wisdom/domain/wisdom_article.dart';
import 'admin_dashboard_metrics.dart';
import 'audit_record.dart';

/// Abstract repository interface for Administrative content operations.
abstract class AdminContentRepository {
  /// Fetches live dashboard metrics calculated across all collections.
  Future<AdminDashboardMetrics> getLiveMetrics();

  /// Fetches all stories (including unpublished drafts).
  Future<List<Story>> getAllStories({bool includeDrafts = true});

  /// Fetches a single story by its canonical ID.
  Future<Story?> getStoryById(String id);

  /// Saves or updates a story.
  /// If [confirmHistoricalProseEdit] is false and the story is a migrated biography
  /// whose sections have been modified, a [HistoricalProseProtectedException] is thrown.
  Future<void> saveStory(
    Story story, {
    required String actorUid,
    required String actorEmail,
    bool confirmHistoricalProseEdit = false,
  });

  /// Changes the publication status (isPublished = true / false) without deleting.
  Future<void> setStoryPublishStatus(
    String storyId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  });

  /// Destructively deletes a story.
  Future<void> deleteStory(
    String storyId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches all categories.
  Future<List<Category>> getAllCategories();

  /// Saves or updates a category.
  Future<void> saveCategory(
    Category category, {
    required String actorUid,
    required String actorEmail,
  });

  /// Deletes a category. Throws [ReferentialIntegrityException] if active stories reference it.
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches all hero carousel quotes.
  Future<List<Quote>> getAllQuotes();

  /// Saves or updates a quote.
  Future<void> saveQuote(
    Quote quote, {
    required String actorUid,
    required String actorEmail,
  });

  /// Deletes a quote.
  Future<void> deleteQuote(
    String quoteId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches all wisdom lessons.
  Future<List<WisdomArticle>> getAllWisdom();

  /// Saves or updates a wisdom article.
  Future<void> saveWisdom(
    WisdomArticle wisdom, {
    required String actorUid,
    required String actorEmail,
  });

  /// Deletes a wisdom article.
  Future<void> deleteWisdom(
    String wisdomId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches all timeline milestones.
  Future<List<TimelineEvent>> getAllTimeline();

  /// Saves or updates a timeline event.
  Future<void> saveTimeline(
    TimelineEvent event, {
    required String actorUid,
    required String actorEmail,
  });

  /// Deletes a timeline event.
  Future<void> deleteTimeline(
    String eventId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches all bibliography reference works.
  Future<List<ReferenceWork>> getAllReferences();

  /// Saves or updates a reference work.
  Future<void> saveReference(
    ReferenceWork reference, {
    required String actorUid,
    required String actorEmail,
  });

  /// Deletes a reference work. Throws [ReferentialIntegrityException] if citations reference it.
  Future<void> deleteReference(
    String referenceId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches all achievements definitions.
  Future<List<Achievement>> getAllAchievements();

  /// Saves or updates an achievement.
  Future<void> saveAchievement(
    Achievement achievement, {
    required String actorUid,
    required String actorEmail,
  });

  /// Deletes an achievement.
  Future<void> deleteAchievement(
    String achievementId, {
    required String actorUid,
    required String actorEmail,
  });

  /// Fetches audit logs from the tamper-proof collection.
  Future<List<AuditRecord>> getAuditLogs({int limit = 50, String? entityType});

  /// Records an audit log entry.
  Future<void> logAudit(AuditRecord record);

  /// Privileged user account lookup via Cloud Function.
  Future<Map<String, dynamic>> lookupUserAccount(String identifier);
}
