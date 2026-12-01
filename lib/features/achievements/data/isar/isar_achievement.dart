import 'package:isar/isar.dart';

import '../../domain/achievement.dart';
import '../../domain/user_achievement.dart';

part 'isar_achievement.g.dart';

/// Local offline persistence schema for system achievement badge definitions.
@Collection()
class IsarAchievement {
  Id id = Isar.autoIncrement;

  /// Unique canonical achievement identifier (e.g. `kholafa_complete`, `first_read`).
  @Index(unique: true)
  late String achievementId;

  late String titleAr;
  late String descriptionAr;
  late String badgeIcon;
  late int targetValue;

  @Index()
  late int sortOrder;

  /// Whether this achievement is active and eligible to be displayed in user catalog.
  @Index()
  bool isActive = true;

  DateTime? updatedAt;
}

/// Local offline persistence schema for user unlocked achievements.
@Collection()
class IsarUserAchievement {
  Id id = Isar.autoIncrement;

  /// User owner UID, with composite index on achievementId for uniqueness per user.
  @Index(composite: [CompositeIndex('achievementId')], unique: true)
  late String uid;

  late String achievementId;

  @Index()
  late bool isUnlocked;

  late int progressValue;

  late int targetValue;

  DateTime? unlockedAt;

  @Index()
  DateTime? updatedAt;
}

/// Mappers between Achievement domain models and Isar schemas.
class IsarAchievementMapper {
  static IsarAchievement toIsar(Achievement a, {DateTime? updatedAt}) {
    return IsarAchievement()
      ..achievementId = a.id
      ..titleAr = a.titleAr
      ..descriptionAr = a.descriptionAr
      ..badgeIcon = a.badgeIcon
      ..targetValue = a.targetValue
      ..sortOrder = a.sortOrder
      ..isActive = a.isActive
      ..updatedAt = updatedAt;
  }

  static Achievement toDomain(IsarAchievement a) {
    return Achievement(
      id: a.achievementId,
      titleAr: a.titleAr,
      descriptionAr: a.descriptionAr,
      badgeIcon: a.badgeIcon,
      targetValue: a.targetValue,
      sortOrder: a.sortOrder,
      isActive: a.isActive,
    );
  }

  static IsarUserAchievement toIsarUser(
    String uid,
    UserAchievement ua, {
    DateTime? updatedAt,
  }) {
    return IsarUserAchievement()
      ..uid = uid
      ..achievementId = ua.achievementId
      ..isUnlocked = ua.isUnlocked
      ..progressValue = ua.progressValue
      ..targetValue = ua.targetValue
      ..unlockedAt = ua.unlockedAt
      ..updatedAt = updatedAt ?? DateTime.now().toUtc();
  }

  static UserAchievement toDomainUser(IsarUserAchievement ua) {
    return UserAchievement(
      achievementId: ua.achievementId,
      isUnlocked: ua.isUnlocked,
      progressValue: ua.progressValue,
      targetValue: ua.targetValue,
      unlockedAt: ua.unlockedAt,
    );
  }
}
