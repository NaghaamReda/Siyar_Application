import 'package:flutter/foundation.dart';

import 'achievement_condition.dart';

/// System or custom defined achievement badge definition.
@immutable
class Achievement {
  /// Category group keys.
  static const String groupGeneral = 'general';
  static const String groupLearning = 'learning';

  /// Canonical identifier (e.g. `kholafa_complete`, `first_read`, `century_scholar`).
  final String id;

  /// Classical Arabic badge title.
  final String titleAr;

  /// Detailed unlocking requirement description in Arabic.
  final String descriptionAr;

  /// Badge glyph or icon key identifier.
  final String badgeIcon;

  /// Target numeric threshold required to earn this badge.
  final int targetValue;

  /// Display sequence in the achievements shelf.
  final int sortOrder;

  /// Logical group category (e.g. [groupGeneral], [groupLearning]).
  final String group;

  /// Structured unlocking condition.
  final AchievementCondition? condition;

  /// Indicates whether this achievement is a canonical system-defined achievement.
  /// System achievements are protected against destructive deletion.
  final bool isSystem;

  /// Whether this achievement is currently active in evaluations and visible.
  final bool isActive;

  const Achievement({
    required this.id,
    required this.titleAr,
    required this.descriptionAr,
    required this.badgeIcon,
    required this.targetValue,
    required this.sortOrder,
    this.group = groupGeneral,
    this.condition,
    this.isSystem = false,
    this.isActive = true,
  });

  /// Resolves the authoritative condition, constructing a fallback if missing.
  AchievementCondition get effectiveCondition =>
      condition ??
      AchievementCondition.fromLegacy(
        id: id,
        group: group,
        targetValue: targetValue,
      );

  Achievement copyWith({
    String? id,
    String? titleAr,
    String? descriptionAr,
    String? badgeIcon,
    int? targetValue,
    int? sortOrder,
    String? group,
    AchievementCondition? condition,
    bool? isSystem,
    bool? isActive,
  }) {
    return Achievement(
      id: id ?? this.id,
      titleAr: titleAr ?? this.titleAr,
      descriptionAr: descriptionAr ?? this.descriptionAr,
      badgeIcon: badgeIcon ?? this.badgeIcon,
      targetValue: targetValue ?? this.targetValue,
      sortOrder: sortOrder ?? this.sortOrder,
      group: group ?? this.group,
      condition: condition ?? this.condition,
      isSystem: isSystem ?? this.isSystem,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Achievement &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          titleAr == other.titleAr &&
          descriptionAr == other.descriptionAr &&
          badgeIcon == other.badgeIcon &&
          targetValue == other.targetValue &&
          sortOrder == other.sortOrder &&
          group == other.group &&
          condition == other.condition &&
          isSystem == other.isSystem &&
          isActive == other.isActive;

  @override
  int get hashCode => Object.hash(
    id,
    titleAr,
    descriptionAr,
    badgeIcon,
    targetValue,
    sortOrder,
    group,
    condition,
    isSystem,
    isActive,
  );

  @override
  String toString() =>
      'Achievement(id: $id, title: $titleAr, target: $targetValue, group: $group, isSystem: $isSystem, isActive: $isActive)';
}
