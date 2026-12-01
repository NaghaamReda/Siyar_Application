import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/achievement.dart';
import '../../domain/achievement_condition.dart';
import '../../domain/system_achievements.dart';
import '../../domain/user_achievement.dart';

/// Firestore DTO for [Achievement] definitions.
class AchievementDto {
  static Map<String, dynamic> toMap(Achievement a) {
    return {
      'id': a.id,
      'titleAr': a.titleAr,
      'descriptionAr': a.descriptionAr,
      'badgeIcon': a.badgeIcon,
      'targetValue': a.targetValue,
      'sortOrder': a.sortOrder,
      'group': a.group,
      'condition': a.effectiveCondition.toMap(),
      'isSystem': a.isSystem,
      'isActive': a.isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Achievement fromMap(Map<String, dynamic> data, String id) {
    final rawId = data['id'] as String? ?? id;
    final group = data['group'] as String? ?? Achievement.groupGeneral;
    final targetValue = (data['targetValue'] as num?)?.toInt() ?? 1;

    AchievementCondition? condition;
    if (data['condition'] != null && data['condition'] is Map) {
      try {
        condition = AchievementCondition.fromMap(
          Map<String, dynamic>.from(data['condition'] as Map),
        );
      } catch (_) {
        condition = null;
      }
    }
    condition ??= AchievementCondition.fromLegacy(
      id: rawId,
      group: group,
      targetValue: targetValue,
    );

    final isSystem =
        data['isSystem'] as bool? ?? SystemAchievements.byId.containsKey(rawId);
    final isActive = data['isActive'] as bool? ?? true;

    return Achievement(
      id: rawId,
      titleAr: data['titleAr'] as String? ?? '',
      descriptionAr: data['descriptionAr'] as String? ?? '',
      badgeIcon: data['badgeIcon'] as String? ?? '',
      targetValue: targetValue,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      group: group,
      condition: condition,
      isSystem: isSystem,
      isActive: isActive,
    );
  }

  static Achievement fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    return fromMap(snapshot.data() ?? {}, snapshot.id);
  }
}

/// Firestore DTO for [UserAchievement] progress.
///
/// Path: `users/{uid}/achievements/{achievementId}`
class UserAchievementDto {
  static Map<String, dynamic> toMap(UserAchievement ua) {
    return {
      'achievementId': ua.achievementId,
      'isUnlocked': ua.isUnlocked,
      if (ua.unlockedAt != null)
        'unlockedAt': Timestamp.fromDate(ua.unlockedAt!),
      'progressValue': ua.progressValue,
      'targetValue': ua.targetValue,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static UserAchievement fromMap(
    Map<String, dynamic> data,
    String achievementId,
  ) {
    return UserAchievement(
      achievementId: data['achievementId'] as String? ?? achievementId,
      isUnlocked: data['isUnlocked'] as bool? ?? false,
      unlockedAt: _parseDateTime(data['unlockedAt']),
      progressValue: (data['progressValue'] as num?)?.toInt() ?? 0,
      targetValue: (data['targetValue'] as num?)?.toInt() ?? 1,
    );
  }

  static UserAchievement fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    return fromMap(snapshot.data() ?? {}, snapshot.id);
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }
}
