import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../achievements/domain/achievement.dart';
import '../../achievements/domain/system_achievements.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../categories/domain/category.dart';
import '../../quotes/domain/quote.dart';
import '../../references/domain/reference_work.dart';
import '../../stories/domain/story.dart';
import '../../timeline/domain/timeline_event.dart';
import '../../wisdom/domain/wisdom_article.dart';
import '../data/firestore_admin_content_repository.dart';
import '../domain/admin_content_repository.dart';
import '../domain/admin_dashboard_metrics.dart';
import '../domain/admin_exceptions.dart';
import '../domain/audit_record.dart';

/// Provider for [AdminContentRepository].
final adminRepositoryProvider = Provider<AdminContentRepository>((ref) {
  try {
    return FirestoreAdminContentRepository();
  } catch (_) {
    return const _UninitializedAdminContentRepository();
  }
});

/// Current authenticated admin actor info (UID & Email).
final adminActorProvider = Provider<({String uid, String email})>((ref) {
  try {
    final user = ref.watch(authRepositoryProvider).currentUser;
    return (
      uid: user?.uid ?? 'unknown_admin',
      email: user?.email ?? 'admin@siyar.local',
    );
  } catch (_) {
    return (uid: 'unknown_admin', email: 'admin@siyar.local');
  }
});

/// Asynchronous live metrics provider (never hard-coded).
final adminMetricsProvider =
    AsyncNotifierProvider<AdminMetricsNotifier, AdminDashboardMetrics>(
      AdminMetricsNotifier.new,
    );

class AdminMetricsNotifier extends AsyncNotifier<AdminDashboardMetrics> {
  @override
  Future<AdminDashboardMetrics> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getLiveMetrics();
    } catch (_) {
      return AdminDashboardMetrics(
        totalStories: 0,
        publishedStories: 0,
        draftStories: 0,
        totalCategories: 0,
        totalQuotes: 0,
        totalWisdom: 0,
        totalTimeline: 0,
        totalReferences: 0,
        totalAchievements: SystemAchievements.all.length,
        totalUsers: 0,
        lastCalculatedAt: DateTime.now(),
      );
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(adminRepositoryProvider);
      return repo.getLiveMetrics();
    });
  }
}

/// Stories manager provider
final adminStoriesProvider =
    AsyncNotifierProvider<AdminStoriesNotifier, List<Story>>(
      AdminStoriesNotifier.new,
    );

class AdminStoriesNotifier extends AsyncNotifier<List<Story>> {
  @override
  Future<List<Story>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getAllStories(includeDrafts: true);
    } catch (_) {
      return const [];
    }
  }

  Future<void> togglePublish(String storyId, bool newStatus) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);

    await repo.setStoryPublishStatus(
      storyId,
      newStatus,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );

    // Refresh state and metrics
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> deleteStory(String storyId) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);

    await repo.deleteStory(
      storyId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );

    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> saveStory(
    Story story, {
    bool confirmHistoricalProseEdit = false,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);

    await repo.saveStory(
      story,
      actorUid: actor.uid,
      actorEmail: actor.email,
      confirmHistoricalProseEdit: confirmHistoricalProseEdit,
    );

    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }
}

/// Categories manager provider
final adminCategoriesProvider =
    AsyncNotifierProvider<AdminCategoriesNotifier, List<Category>>(
      AdminCategoriesNotifier.new,
    );

class AdminCategoriesNotifier extends AsyncNotifier<List<Category>> {
  @override
  Future<List<Category>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getAllCategories();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCategory(Category category) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveCategory(
      category,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> deleteCategory(String categoryId) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteCategory(
      categoryId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }
}

/// Quotes manager provider
final adminQuotesProvider =
    AsyncNotifierProvider<AdminQuotesNotifier, List<Quote>>(
      AdminQuotesNotifier.new,
    );

class AdminQuotesNotifier extends AsyncNotifier<List<Quote>> {
  @override
  Future<List<Quote>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getAllQuotes();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveQuote(Quote quote) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveQuote(quote, actorUid: actor.uid, actorEmail: actor.email);
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> deleteQuote(String quoteId) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteQuote(
      quoteId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }
}

/// Wisdom manager provider
final adminWisdomProvider =
    AsyncNotifierProvider<AdminWisdomNotifier, List<WisdomArticle>>(
      AdminWisdomNotifier.new,
    );

class AdminWisdomNotifier extends AsyncNotifier<List<WisdomArticle>> {
  @override
  Future<List<WisdomArticle>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getAllWisdom();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveWisdom(WisdomArticle wisdom) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveWisdom(wisdom, actorUid: actor.uid, actorEmail: actor.email);
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> deleteWisdom(String wisdomId) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteWisdom(
      wisdomId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }
}

/// Timeline manager provider
final adminTimelineProvider =
    AsyncNotifierProvider<AdminTimelineNotifier, List<TimelineEvent>>(
      AdminTimelineNotifier.new,
    );

class AdminTimelineNotifier extends AsyncNotifier<List<TimelineEvent>> {
  @override
  Future<List<TimelineEvent>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getAllTimeline();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveTimeline(TimelineEvent event) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveTimeline(
      event,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> deleteTimeline(String eventId) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteTimeline(
      eventId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }
}

/// References manager provider
final adminReferencesProvider =
    AsyncNotifierProvider<AdminReferencesNotifier, List<ReferenceWork>>(
      AdminReferencesNotifier.new,
    );

class AdminReferencesNotifier extends AsyncNotifier<List<ReferenceWork>> {
  @override
  Future<List<ReferenceWork>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getAllReferences();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveReference(ReferenceWork reference) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveReference(
      reference,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> deleteReference(String referenceId) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteReference(
      referenceId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }
}

/// Achievements manager provider
final adminAchievementsProvider =
    AsyncNotifierProvider<AdminAchievementsNotifier, List<Achievement>>(
      AdminAchievementsNotifier.new,
    );

class AdminAchievementsNotifier extends AsyncNotifier<List<Achievement>> {
  @override
  Future<List<Achievement>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getAllAchievements();
      if (list.isNotEmpty) return list;
      return SystemAchievements.all;
    } catch (_) {
      return SystemAchievements.all;
    }
  }

  Future<void> saveAchievement(Achievement achievement) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.saveAchievement(
      achievement,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }

  Future<void> deleteAchievement(String achievementId) async {
    final repo = ref.read(adminRepositoryProvider);
    final actor = ref.read(adminActorProvider);
    await repo.deleteAchievement(
      achievementId,
      actorUid: actor.uid,
      actorEmail: actor.email,
    );
    ref.invalidateSelf();
    ref.read(adminMetricsProvider.notifier).refresh();
  }
}

/// Audit logs provider
final adminAuditLogsProvider =
    AsyncNotifierProvider<AdminAuditLogsNotifier, List<AuditRecord>>(
      AdminAuditLogsNotifier.new,
    );

class AdminAuditLogsNotifier extends AsyncNotifier<List<AuditRecord>> {
  @override
  Future<List<AuditRecord>> build() async {
    try {
      final repo = ref.watch(adminRepositoryProvider);
      return await repo.getAuditLogs(limit: 50);
    } catch (_) {
      return const [];
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(adminRepositoryProvider);
      return repo.getAuditLogs(limit: 50);
    });
  }
}

/// Privileged user lookup provider
final adminUserLookupProvider =
    AsyncNotifierProvider<AdminUserLookupNotifier, Map<String, dynamic>?>(
      AdminUserLookupNotifier.new,
    );

class AdminUserLookupNotifier extends AsyncNotifier<Map<String, dynamic>?> {
  @override
  Future<Map<String, dynamic>?> build() async => null;

  Future<void> lookup(String query) async {
    if (query.trim().isEmpty) return;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(adminRepositoryProvider);
      return repo.lookupUserAccount(query.trim());
    });
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

/// Fallback implementation of [AdminContentRepository] when Firebase is not initialized (e.g. unit/widget tests).
class _UninitializedAdminContentRepository implements AdminContentRepository {
  const _UninitializedAdminContentRepository();

  @override
  Future<AdminDashboardMetrics> getLiveMetrics() async => AdminDashboardMetrics(
    totalStories: 0,
    publishedStories: 0,
    draftStories: 0,
    totalCategories: 0,
    totalQuotes: 0,
    totalWisdom: 0,
    totalTimeline: 0,
    totalReferences: 0,
    totalAchievements: SystemAchievements.all.length,
    totalUsers: 0,
    lastCalculatedAt: DateTime.now(),
  );

  @override
  Future<List<Story>> getAllStories({bool includeDrafts = true}) async =>
      const [];

  @override
  Future<Story?> getStoryById(String id) async => null;

  @override
  Future<void> saveStory(
    Story story, {
    required String actorUid,
    required String actorEmail,
    bool confirmHistoricalProseEdit = false,
  }) async {}

  @override
  Future<void> setStoryPublishStatus(
    String storyId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<void> deleteStory(
    String storyId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<Category>> getAllCategories() async => const [];

  @override
  Future<void> saveCategory(
    Category category, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<Quote>> getAllQuotes() async => const [];

  @override
  Future<void> saveQuote(
    Quote quote, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<void> deleteQuote(
    String quoteId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<WisdomArticle>> getAllWisdom() async => const [];

  @override
  Future<void> saveWisdom(
    WisdomArticle wisdom, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<void> deleteWisdom(
    String wisdomId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<TimelineEvent>> getAllTimeline() async => const [];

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
  Future<List<ReferenceWork>> getAllReferences() async => const [];

  @override
  Future<void> saveReference(
    ReferenceWork reference, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<void> deleteReference(
    String referenceId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<Achievement>> getAllAchievements() async =>
      SystemAchievements.all;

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

  @override
  Future<List<AuditRecord>> getAuditLogs({
    int limit = 50,
    String? entityType,
  }) async => const [];

  @override
  Future<void> logAudit(AuditRecord record) async {}

  @override
  Future<Map<String, dynamic>> lookupUserAccount(String identifier) async =>
      throw AdminUserLookupException('Repository not initialized');
}
