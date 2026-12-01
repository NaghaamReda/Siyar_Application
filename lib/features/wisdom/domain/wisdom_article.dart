import 'package:flutter/foundation.dart';

/// Wisdom and lesson article from the 3 core curated reflections.
@immutable
class WisdomArticle {
  /// Canonical identifier (`wisdom-01` to `wisdom-03`).
  final String id;

  /// Arabic numeral badge (e.g. `١`, `٢`, `٣`).
  final String numberBadge;

  /// Reflection title (e.g. `الثباتُ على الحق`, `العدلُ والرحمة`, `الوفاءُ والبذل`).
  final String title;

  /// Content prose of the lesson.
  final String body;

  /// Display sequence (1 to 3).
  final int sortOrder;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  const WisdomArticle({
    required this.id,
    required this.numberBadge,
    required this.title,
    required this.body,
    required this.sortOrder,
    this.updatedAt,
  });

  WisdomArticle copyWith({
    String? id,
    String? numberBadge,
    String? title,
    String? body,
    int? sortOrder,
    DateTime? updatedAt,
  }) {
    return WisdomArticle(
      id: id ?? this.id,
      numberBadge: numberBadge ?? this.numberBadge,
      title: title ?? this.title,
      body: body ?? this.body,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WisdomArticle &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          numberBadge == other.numberBadge &&
          title == other.title &&
          body == other.body &&
          sortOrder == other.sortOrder &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, numberBadge, title, body, sortOrder, updatedAt);

  @override
  String toString() =>
      'WisdomArticle(id: $id, numberBadge: $numberBadge, title: $title)';
}
