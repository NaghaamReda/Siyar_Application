import 'user_progress.dart';

/// Abstract contract for managing user reading progress.
abstract class ProgressRepository {
  /// Fetches reading progress for a specific biography under the user's account.
  Future<UserProgress?> getProgress(String uid, String storyId);

  /// Fetches all reading progress records for the specified user.
  Future<List<UserProgress>> getAllProgress(String uid);

  /// Fetches completed reading progress records for the specified user.
  Future<List<UserProgress>> getCompletedProgress(String uid);

  /// Saves or updates the reading progress for a specific biography.
  Future<void> saveProgress(String uid, UserProgress progress);

  /// Stream of reading progress updates for a specific story.
  Stream<UserProgress?> watchProgress(String uid, String storyId);

  /// Reactive stream of all reading progress records for the specified user.
  Stream<List<UserProgress>> watchAllProgress(String uid);

  /// Reactive stream of completed reading progress records for the specified user.
  Stream<List<UserProgress>> watchCompletedProgress(String uid);
}
