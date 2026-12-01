import 'package:isar/isar.dart';

import '../../domain/user_progress.dart';

part 'isar_user_progress.g.dart';

/// Local offline persistence schema for user reading progress.
///
/// Query patterns:
/// - (uid, storyId) unique lookup
/// - All progress for a specific user (`uid == uid`)
/// - Completed progress for a specific user (`uid == uid && isCompleted == true`)
@Collection()
class IsarUserProgress {
  Id id = Isar.autoIncrement;

  /// User owner UID, with composite index on storyId ensuring uniqueness per user.
  @Index(composite: [CompositeIndex('storyId')], unique: true)
  late String uid;

  late String storyId;

  late bool isStarted;

  @Index()
  late bool isCompleted;

  late double scrollPercent;

  DateTime? lastReadAt;
  DateTime? completedAt;

  @Index()
  DateTime? updatedAt;
}

class IsarUserProgressMapper {
  static IsarUserProgress toIsar(String uid, UserProgress p) {
    return IsarUserProgress()
      ..uid = uid
      ..storyId = p.storyId
      ..isStarted = p.isStarted
      ..isCompleted = p.isCompleted
      ..scrollPercent = p.scrollPercent
      ..lastReadAt = p.lastReadAt
      ..completedAt = p.completedAt
      ..updatedAt = p.updatedAt;
  }

  static UserProgress toDomain(IsarUserProgress p) {
    return UserProgress(
      storyId: p.storyId,
      isStarted: p.isStarted,
      isCompleted: p.isCompleted,
      scrollPercent: p.scrollPercent,
      lastReadAt: p.lastReadAt,
      completedAt: p.completedAt,
      updatedAt: p.updatedAt,
    );
  }
}
