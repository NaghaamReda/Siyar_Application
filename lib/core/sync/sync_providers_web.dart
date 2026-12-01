import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/achievements/domain/achievement_repository.dart';
import '../../features/categories/data/firestore/firestore_category_repository.dart';
import '../../features/categories/domain/category_repository.dart';
import '../../features/content/data/firestore/firestore_content_repository.dart';
import '../../features/content/domain/educational_content_repository.dart';
import '../../features/learning/data/firestore/firestore_learning_category_repository.dart';
import '../../features/learning/data/firestore/firestore_learning_lesson_repository.dart';
import '../../features/learning/data/firestore/firestore_learning_progress_repository.dart';
import '../../features/learning/data/firestore/firestore_learning_quiz_repository.dart';
import '../../features/learning/domain/learning_category_repository.dart';
import '../../features/learning/domain/learning_lesson_repository.dart';
import '../../features/learning/domain/learning_progress_repository.dart';
import '../../features/learning/domain/learning_quiz_repository.dart';
import '../../features/progress/data/firestore/firestore_user_data_repository.dart';
import '../../features/progress/domain/progress_repository.dart';
import '../../features/stories/data/firestore/firestore_story_repository.dart';
import '../../features/stories/domain/story_repository.dart';
import '../database/isar_database_service.dart';
import '../network/connectivity_service.dart';
import 'sync_status.dart';

/// Provider for [IsarDatabaseService] (Web stub).
final isarDatabaseServiceProvider = Provider<IsarDatabaseService>((ref) {
  return IsarDatabaseService();
});

/// Provider for [ConnectivityService].
final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityService();
  ref.onDispose(() => service.dispose());
  return service;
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

/// Web stub for [SyncEngine] provider (sync engine is native-only).
final syncEngineProvider = Provider<dynamic>((ref) => null);

/// Web stream provider for [SyncStatus] (always idle since sync engine is native-only).
final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  return Stream.value(const SyncStatus(phase: SyncPhase.idle));
});

/// Web repositories exposed as implementations of domain contracts.
/// Directly wired to remote Firestore repositories (no local Isar persistence on Web).
final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  return ref.watch(firestoreStoryRepositoryProvider);
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return ref.watch(firestoreCategoryRepositoryProvider);
});

final offlineFirstContentRepositoryProvider =
    Provider<EducationalContentRepository>((ref) {
      return ref.watch(firestoreContentRepositoryProvider);
    });

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ref.watch(firestoreUserDataRepositoryProvider);
});

final achievementRepositoryProvider = Provider<AchievementRepository>((ref) {
  return ref.watch(firestoreUserDataRepositoryProvider);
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
      return ref.watch(firestoreLearningProgressRepositoryProvider);
    });
