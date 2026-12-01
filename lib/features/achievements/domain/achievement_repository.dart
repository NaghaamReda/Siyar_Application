import 'achievement.dart';
import 'user_achievement.dart';

/// Abstract contract for reading achievement definitions and user progress.
///
/// NOTE (Constraint 7): Phase 04 defines persistence and data contracts only.
/// Achievement unlocking and progression engine belongs strictly to Phase 10.
abstract class AchievementRepository {
  /// Fetches system achievement definitions.
  Future<List<Achievement>> getSystemAchievements();

  /// Stream of all achievement definitions (canonical + custom) for reactive catalog synchronization.
  Stream<List<Achievement>> watchAchievements();

  /// Fetches user achievement progress records.
  Future<List<UserAchievement>> getUserAchievements(String uid);

  /// Saves or updates a user achievement record.
  Future<void> saveUserAchievement(String uid, UserAchievement achievement);

  /// Stream of user achievements for reactive UI.
  Stream<List<UserAchievement>> watchUserAchievements(String uid);
}

