import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../../features/achievements/domain/achievement.dart';
import '../../features/achievements/domain/achievement_repository.dart';
import '../../features/achievements/domain/system_achievements.dart';
import '../../features/achievements/domain/user_achievement.dart';
import '../../features/bookmarks/domain/bookmark_repository.dart';
import '../../features/bookmarks/domain/user_bookmark.dart';
import '../../features/categories/data/firestore/firestore_category_repository.dart';
import '../../features/categories/data/isar/local_category_repository.dart';
import '../../features/categories/data/offline_first_category_repository.dart';
import '../../features/categories/domain/category.dart';
import '../../features/categories/domain/category_repository.dart';
import '../../features/content/data/firestore/firestore_content_repository.dart';
import '../../features/content/data/isar/local_content_repository.dart';
import '../../features/content/data/offline_first_content_repository.dart';
import '../../features/content/domain/educational_content_repository.dart';
import '../../features/progress/data/firestore/firestore_user_data_repository.dart';
import '../../features/progress/data/isar/local_user_data_repository.dart';
import '../../features/progress/data/offline_first_user_data_repository.dart';
import '../../features/progress/domain/progress_repository.dart';
import '../../features/progress/domain/user_progress.dart';
import '../../features/quotes/domain/quote.dart';
import '../../features/references/domain/reference_work.dart';
import '../../features/stories/data/firestore/firestore_story_repository.dart';
import '../../features/stories/data/isar/local_story_repository.dart';
import '../../features/stories/data/offline_first_story_repository.dart';
import '../../features/stories/domain/story.dart';
import '../../features/stories/domain/story_repository.dart';
import '../../features/stories/domain/story_summary.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../../features/learning/data/firestore/firestore_learning_category_repository.dart';
import '../../features/learning/data/firestore/firestore_learning_lesson_repository.dart';
import '../../features/learning/data/firestore/firestore_learning_progress_repository.dart';
import '../../features/learning/data/firestore/firestore_learning_quiz_repository.dart';
import '../../features/learning/data/isar/local_learning_progress_repository.dart';
import '../../features/learning/data/offline_first_learning_progress_repository.dart';
import '../../features/learning/domain/learning_category_repository.dart';
import '../../features/learning/domain/learning_lesson_repository.dart';
import '../../features/learning/domain/learning_progress_repository.dart';
import '../../features/learning/domain/learning_quiz_repository.dart';
import '../../features/timeline/domain/timeline_event.dart';
import '../../features/wisdom/domain/wisdom_article.dart';
import '../database/isar_database_service.dart';
import '../network/connectivity_service.dart';
import 'sync_engine.dart';
import 'sync_status.dart';

/// Provider for [IsarDatabaseService].
final isarDatabaseServiceProvider = Provider<IsarDatabaseService>((ref) {
  return IsarDatabaseService();
});

/// Provider for active [Isar] instance.
final isarInstanceProvider = Provider<Isar>((ref) {
  return ref.watch(isarDatabaseServiceProvider).isar;
});

/// Provider for [ConnectivityService].
final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityService();
  service.initialize();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Local repositories providers
final localStoryRepositoryProvider = Provider<LocalStoryRepository>((ref) {
  return LocalStoryRepository(ref.watch(isarInstanceProvider));
});

final localCategoryRepositoryProvider = Provider<LocalCategoryRepository>((
  ref,
) {
  return LocalCategoryRepository(ref.watch(isarInstanceProvider));
});

final localContentRepositoryProvider = Provider<LocalContentRepository>((ref) {
  return LocalContentRepository(ref.watch(isarInstanceProvider));
});

final localUserDataRepositoryProvider = Provider<LocalUserDataRepository>((
  ref,
) {
  return LocalUserDataRepository(ref.watch(isarInstanceProvider));
});

final localLearningProgressRepositoryProvider =
    Provider<LocalLearningProgressRepository>((ref) {
      final dbService = ref.watch(isarDatabaseServiceProvider);
      final isar = dbService.isOpen ? dbService.isar : null;
      final repo = LocalLearningProgressRepository(isar: isar);
      ref.onDispose(() => repo.dispose());
      return repo;
    });

/// Remote repositories providers
final firestoreStoryRepositoryProvider = Provider<FirestoreStoryRepository>((
  ref,
) {
  return FirestoreStoryRepository();
});

final firestoreCategoryRepositoryProvider =
    Provider<FirestoreCategoryRepository>((ref) {
      return FirestoreCategoryRepository();
    });

final firestoreContentRepositoryProvider = Provider<FirestoreContentRepository>(
  (ref) {
    return FirestoreContentRepository();
  },
);

final firestoreUserDataRepositoryProvider =
    Provider<FirestoreUserDataRepository>((ref) {
      return FirestoreUserDataRepository();
    });

final firestoreLearningCategoryRepositoryProvider =
    Provider<FirestoreLearningCategoryRepository>((ref) {
      return FirestoreLearningCategoryRepository();
    });

final firestoreLearningLessonRepositoryProvider =
    Provider<FirestoreLearningLessonRepository>((ref) {
      return FirestoreLearningLessonRepository();
    });

final firestoreLearningQuizRepositoryProvider =
    Provider<LearningQuizRepository>((ref) {
      return FirestoreLearningQuizRepository();
    });

final firestoreLearningProgressRepositoryProvider =
    Provider<FirestoreLearningProgressRepository>((ref) {
      return FirestoreLearningProgressRepository();
    });

/// Central [SyncEngine] provider.
final syncEngineProvider = Provider<SyncEngine?>((ref) {
  final dbService = ref.watch(isarDatabaseServiceProvider);
  if (!dbService.isOpen) {
    return null;
  }
  final engine = SyncEngine(
    firestore: FirebaseFirestore.instance,
    isar: ref.watch(isarInstanceProvider),
    storyRepo: ref.watch(localStoryRepositoryProvider),
    categoryRepo: ref.watch(localCategoryRepositoryProvider),
    contentRepo: ref.watch(localContentRepositoryProvider),
    userDataRepo: ref.watch(localUserDataRepositoryProvider),
    learningProgressRepo: ref.watch(localLearningProgressRepositoryProvider),
    connectivityService: ref.watch(connectivityServiceProvider),
  );

  // Immediate synchronous active UID initialization from FirebaseAuth currentUser
  try {
    final currentFirebaseUser = FirebaseAuth.instance.currentUser;
    if (currentFirebaseUser != null) {
      engine.setActiveUser(currentFirebaseUser.uid, triggerSync: false);
    }
  } catch (_) {}

  final initialUser = ref.read(authStateChangesProvider).asData?.value;
  if (initialUser != null) {
    engine.setActiveUser(initialUser.uid, triggerSync: false);
  }

  ref.listen(authStateChangesProvider, (_, next) {
    final user = next.asData?.value;
    engine.setActiveUser(user?.uid, triggerSync: user != null);
  });

  engine.initialize();

  // Non-blocking cold-start background synchronization
  unawaited(engine.syncAll());

  ref.onDispose(() => engine.dispose());
  return engine;
});

/// Stream provider for reactive [SyncStatus].
final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final dbService = ref.watch(isarDatabaseServiceProvider);
  if (!dbService.isOpen) {
    return Stream.value(const SyncStatus(phase: SyncPhase.idle));
  }
  final engine = ref.watch(syncEngineProvider);
  if (engine == null) {
    return Stream.value(const SyncStatus(phase: SyncPhase.idle));
  }
  return engine.statusStream;
});

bool _isFirebaseAvailable() {
  try {
    return Firebase.apps.isNotEmpty;
  } catch (_) {
    return false;
  }
}

StoryRepository _resolveStoryFallback(Ref ref) {
  if (!_isFirebaseAvailable()) {
    return const _EmptyStoryRepository();
  }
  try {
    return ref.watch(firestoreStoryRepositoryProvider);
  } catch (_) {
    return const _EmptyStoryRepository();
  }
}

CategoryRepository _resolveCategoryFallback(Ref ref) {
  if (!_isFirebaseAvailable()) {
    return const _EmptyCategoryRepository();
  }
  try {
    return ref.watch(firestoreCategoryRepositoryProvider);
  } catch (_) {
    return const _EmptyCategoryRepository();
  }
}

EducationalContentRepository _resolveContentFallback(Ref ref) {
  if (!_isFirebaseAvailable()) {
    return const _EmptyContentRepository();
  }
  try {
    return ref.watch(firestoreContentRepositoryProvider);
  } catch (_) {
    return const _EmptyContentRepository();
  }
}

dynamic _resolveUserDataFallback(Ref ref) {
  if (!_isFirebaseAvailable()) {
    return const _EmptyUserDataRepository();
  }
  try {
    return ref.watch(firestoreUserDataRepositoryProvider);
  } catch (_) {
    return const _EmptyUserDataRepository();
  }
}

/// Offline-first repositories exposed as default implementations of domain contracts.
/// Gracefully falls back to live Firestore repositories when local Isar storage is not yet open.
final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  final dbService = ref.watch(isarDatabaseServiceProvider);
  if (!dbService.isOpen) {
    return _resolveStoryFallback(ref);
  }
  return OfflineFirstStoryRepository(
    localRepo: ref.watch(localStoryRepositoryProvider),
    remoteRepo: ref.watch(firestoreStoryRepositoryProvider),
  );
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final dbService = ref.watch(isarDatabaseServiceProvider);
  if (!dbService.isOpen) {
    return _resolveCategoryFallback(ref);
  }
  return OfflineFirstCategoryRepository(
    localRepo: ref.watch(localCategoryRepositoryProvider),
    remoteRepo: ref.watch(firestoreCategoryRepositoryProvider),
  );
});

final offlineFirstContentRepositoryProvider =
    Provider<EducationalContentRepository>((ref) {
      final dbService = ref.watch(isarDatabaseServiceProvider);
      if (!dbService.isOpen) {
        return _resolveContentFallback(ref);
      }
      return OfflineFirstContentRepository(
        localRepo: ref.watch(localContentRepositoryProvider),
        remoteRepo: ref.watch(firestoreContentRepositoryProvider),
      );
    });

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  final dbService = ref.watch(isarDatabaseServiceProvider);
  if (!dbService.isOpen) {
    return _resolveUserDataFallback(ref);
  }
  return OfflineFirstUserDataRepository(
    localRepo: ref.watch(localUserDataRepositoryProvider),
    remoteRepo: ref.watch(firestoreUserDataRepositoryProvider),
    syncEngine: ref.watch(syncEngineProvider),
  );
});

final achievementRepositoryProvider = Provider<AchievementRepository>((ref) {
  final dbService = ref.watch(isarDatabaseServiceProvider);
  if (!dbService.isOpen) {
    return _resolveUserDataFallback(ref);
  }
  return OfflineFirstUserDataRepository(
    localRepo: ref.watch(localUserDataRepositoryProvider),
    remoteRepo: ref.watch(firestoreUserDataRepositoryProvider),
    syncEngine: ref.watch(syncEngineProvider),
  );
});

final learningCategoryRepositoryProvider =
    Provider<LearningCategoryRepository>((ref) {
      return ref.watch(firestoreLearningCategoryRepositoryProvider);
    });

final learningLessonRepositoryProvider =
    Provider<LearningLessonRepository>((ref) {
      return ref.watch(firestoreLearningLessonRepositoryProvider);
    });

final learningQuizRepositoryProvider =
    Provider<LearningQuizRepository>((ref) {
      return ref.watch(firestoreLearningQuizRepositoryProvider);
    });

final learningProgressRepositoryProvider =
    Provider<LearningProgressRepository>((ref) {
      final dbService = ref.watch(isarDatabaseServiceProvider);
      final local = ref.watch(localLearningProgressRepositoryProvider);
      if (!dbService.isOpen) {
        return local;
      }
      return OfflineFirstLearningProgressRepository(
        localRepo: local,
        remoteRepo: ref.watch(firestoreLearningProgressRepositoryProvider),
        syncEngine: ref.watch(syncEngineProvider),
      );
    });

class _EmptyStoryRepository implements StoryRepository {
  const _EmptyStoryRepository();

  @override
  Future<List<Story>> getPublishedStories({int? limit, int? offset}) async =>
      const [];

  @override
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  }) async => const [];

  @override
  Future<List<Story>> getStoriesByCategory(String categoryId) async => const [];

  @override
  Future<Story?> getStoryById(String idOrLegacy) async => null;

  @override
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  }) async => const [];

  @override
  Stream<List<Story>> watchPublishedStories() => Stream.value(const []);

  @override
  Stream<List<StorySummary>> watchPublishedStorySummaries() =>
      Stream.value(const []);
}

class _EmptyCategoryRepository implements CategoryRepository {
  const _EmptyCategoryRepository();

  @override
  Future<List<Category>> getActiveCategories() async => const [];

  @override
  Future<Category?> getCategoryById(String id) async => null;

  @override
  Stream<List<Category>> watchActiveCategories() => Stream.value(const []);
}

class _EmptyContentRepository implements OfflineFirstContentRepository {
  const _EmptyContentRepository();

  @override
  LocalContentRepository get localRepo =>
      throw UnsupportedError('Database not open');

  @override
  FirestoreContentRepository? get remoteRepo => null;

  @override
  Future<List<TimelineEvent>> getTimelineEvents() async => const [];

  @override
  Future<List<ReferenceWork>> getReferenceWorks() async => const [];

  @override
  Future<List<WisdomArticle>> getWisdomArticles() async => const [];

  @override
  Future<List<Quote>> getQuotes() async => const [];
}

class _EmptyUserDataRepository
    implements ProgressRepository, BookmarkRepository, AchievementRepository {
  const _EmptyUserDataRepository();

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async => null;

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async => const [];

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async => const [];

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {}

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(null);

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(const []);

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(const []);

  @override
  Future<bool> isBookmarked(String uid, String storyId) async => false;

  @override
  Future<List<UserBookmark>> getAllBookmarks(String uid) async => const [];

  @override
  Future<bool> toggleBookmark(String uid, String storyId) async => false;

  @override
  Future<void> removeBookmark(String uid, String storyId) async {}

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) =>
      Stream.value(const []);

  @override
  Future<List<Achievement>> getSystemAchievements() async =>
      SystemAchievements.all;

  @override
  Stream<List<Achievement>> watchAchievements() =>
      Stream.value(SystemAchievements.all);

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async =>
      const [];

  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement,
  ) async {}

  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) =>
      Stream.value(const []);
}
