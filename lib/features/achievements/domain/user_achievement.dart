import 'package:flutter/foundation.dart';

/// User-specific unlocked achievement state and progress.
@immutable
class UserAchievement {
  /// Reference to system [Achievement] id.
  final String achievementId;

  /// Whether this badge has been unlocked by the user.
  final bool isUnlocked;

  /// Timestamp when the badge was earned.
  final DateTime? unlockedAt;

  /// Current progress counter towards the target threshold.
  final int progressValue;

  /// Target threshold copied for standalone offline presentation.
  final int targetValue;

  const UserAchievement({
    required this.achievementId,
    this.isUnlocked = false,
    this.unlockedAt,
    this.progressValue = 0,
    required this.targetValue,
  });

  UserAchievement copyWith({
    String? achievementId,
    bool? isUnlocked,
    DateTime? unlockedAt,
    int? progressValue,
    int? targetValue,
  }) {
    return UserAchievement(
      achievementId: achievementId ?? this.achievementId,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      progressValue: progressValue ?? this.progressValue,
      targetValue: targetValue ?? this.targetValue,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserAchievement &&
          runtimeType == other.runtimeType &&
          achievementId == other.achievementId &&
          isUnlocked == other.isUnlocked &&
          unlockedAt == other.unlockedAt &&
          progressValue == other.progressValue &&
          targetValue == other.targetValue;

  @override
  int get hashCode => Object.hash(
    achievementId,
    isUnlocked,
    unlockedAt,
    progressValue,
    targetValue,
  );

  @override
  String toString() =>
      'UserAchievement(id: $achievementId, unlocked: $isUnlocked, progress: $progressValue/$targetValue)';
}
