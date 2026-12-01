import 'package:flutter/foundation.dart';

/// Historical milestone along the Prophetic & Early Caliphate timeline (14 milestones).
@immutable
class TimelineEvent {
  /// Canonical identifier (`event-01` to `event-14`).
  final String id;

  /// Common Era Gregorian year (e.g. 610, 622, 632).
  final int yearCE;

  /// Hijri year if applicable (e.g. 1, 11, 40).
  final int? yearAH;

  /// Display badge string in Arabic numerals (e.g. `٦١٠م`, `١هـ / ٦٢٢م`).
  final String badge;

  /// Machine-readable datetime tag attribute (e.g. `0610`, `0622`).
  final String datetimeTag;

  /// Milestone title (e.g. `نزولُ الوحي`, `الهجرةُ النبوية`).
  final String title;

  /// Descriptive historical narrative of the milestone.
  final String description;

  /// Chronological sequence (1 to 14).
  final int sortOrder;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  const TimelineEvent({
    required this.id,
    required this.yearCE,
    this.yearAH,
    required this.badge,
    required this.datetimeTag,
    required this.title,
    required this.description,
    required this.sortOrder,
    this.updatedAt,
  });

  TimelineEvent copyWith({
    String? id,
    int? yearCE,
    int? yearAH,
    String? badge,
    String? datetimeTag,
    String? title,
    String? description,
    int? sortOrder,
    DateTime? updatedAt,
  }) {
    return TimelineEvent(
      id: id ?? this.id,
      yearCE: yearCE ?? this.yearCE,
      yearAH: yearAH ?? this.yearAH,
      badge: badge ?? this.badge,
      datetimeTag: datetimeTag ?? this.datetimeTag,
      title: title ?? this.title,
      description: description ?? this.description,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineEvent &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          yearCE == other.yearCE &&
          yearAH == other.yearAH &&
          badge == other.badge &&
          datetimeTag == other.datetimeTag &&
          title == other.title &&
          description == other.description &&
          sortOrder == other.sortOrder &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    yearCE,
    yearAH,
    badge,
    datetimeTag,
    title,
    description,
    sortOrder,
    updatedAt,
  );

  @override
  String toString() =>
      'TimelineEvent(id: $id, badge: $badge, title: $title, sortOrder: $sortOrder)';
}
