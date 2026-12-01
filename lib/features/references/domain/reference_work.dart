import 'package:flutter/foundation.dart';

/// Primary classical reference work from the 10 bibliography books cited.
@immutable
class ReferenceWork {
  /// Canonical identifier (`ref-01` to `ref-10`).
  final String id;

  /// Book title (e.g. `السِّيرة النبوية`, `صحيح البخاري`).
  final String title;

  /// Author / scholar (e.g. `ابن هشام عبد الملك`, `الإمام البخاري`).
  final String author;

  /// Display string of author's death year (e.g. `ت ٢١٨هـ`).
  final String deathYear;

  /// Numeric Hijri death year for sorting (e.g. 218).
  final int deathYearAH;

  /// Bibliography sequence (1 to 10).
  final int sortOrder;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  const ReferenceWork({
    required this.id,
    required this.title,
    required this.author,
    required this.deathYear,
    required this.deathYearAH,
    required this.sortOrder,
    this.updatedAt,
  });

  ReferenceWork copyWith({
    String? id,
    String? title,
    String? author,
    String? deathYear,
    int? deathYearAH,
    int? sortOrder,
    DateTime? updatedAt,
  }) {
    return ReferenceWork(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      deathYear: deathYear ?? this.deathYear,
      deathYearAH: deathYearAH ?? this.deathYearAH,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceWork &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          author == other.author &&
          deathYear == other.deathYear &&
          deathYearAH == other.deathYearAH &&
          sortOrder == other.sortOrder &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    author,
    deathYear,
    deathYearAH,
    sortOrder,
    updatedAt,
  );

  @override
  String toString() =>
      'ReferenceWork(id: $id, title: $title, author: $author, sortOrder: $sortOrder)';
}
