import 'package:flutter/foundation.dart';

/// Quote or prophetic hadith from the 3 hero carousel slides.
@immutable
class Quote {
  /// Canonical identifier (`quote-01` to `quote-03`).
  final String id;

  /// Full text of the hadith or ayah.
  final String text;

  /// Scholarly source or attribution (e.g. `متفق عليه — البخاري ومسلم`, `[البينة: ٨]`).
  final String source;

  /// Carousel display sequence (1 to 3).
  final int sortOrder;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  const Quote({
    required this.id,
    required this.text,
    required this.source,
    required this.sortOrder,
    this.updatedAt,
  });

  Quote copyWith({
    String? id,
    String? text,
    String? source,
    int? sortOrder,
    DateTime? updatedAt,
  }) {
    return Quote(
      id: id ?? this.id,
      text: text ?? this.text,
      source: source ?? this.source,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Quote &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          text == other.text &&
          source == other.source &&
          sortOrder == other.sortOrder &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(id, text, source, sortOrder, updatedAt);

  @override
  String toString() => 'Quote(id: $id, source: $source, sortOrder: $sortOrder)';
}
