import 'package:flutter/foundation.dart';

/// Curated categorization tag for biographies.
///
/// NOTE on `storyCount`:
/// In Phase 04, `storyCount` represents curated catalog metadata reflecting the total
/// verified companion biographies classified under this token (e.g. `kholafa`: 4, `muhajir`: 61,
/// `ansar`: 42, `qadah`: 43, `ulama`: 40, `nisaa`: 27). It is NOT a real-time distributed counter.
@immutable
class Category {
  /// Canonical category token (e.g. `kholafa`, `ulama`, `qadah`, `muhajir`, `ansar`, `nisaa`).
  final String id;

  /// Classical Arabic title (e.g. `الخلفاء الراشدون`).
  final String nameAr;

  /// Explanatory description of this category cohort.
  final String descriptionAr;

  /// Presentation order (1 to 6).
  final int sortOrder;

  /// Curated catalog story count for UI badges and overview stats.
  final int storyCount;

  /// Status flag for filtering active categories.
  final bool isActive;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  const Category({
    required this.id,
    required this.nameAr,
    required this.descriptionAr,
    required this.sortOrder,
    required this.storyCount,
    this.isActive = true,
    this.updatedAt,
  });

  /// Canonical Arabic names for known category IDs.
  static const Map<String, String> canonicalArabicNames = {
    'kholafa': 'الخلفاء الراشدون',
    'muhajir': 'المهاجرون',
    'ansar': 'الأنصار',
    'qadah': 'القادة والفرسان',
    'ulama': 'العلماء والفقهاء',
    'nisaa': 'الصحابيات الجليلات',
  };

  /// Returns the Arabic name for a category ID with canonical fallback.
  static String getArabicName(String id, {String? defaultName}) {
    return canonicalArabicNames[id] ?? defaultName ?? id;
  }

  Category copyWith({
    String? id,
    String? nameAr,
    String? descriptionAr,
    int? sortOrder,
    int? storyCount,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Category(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      descriptionAr: descriptionAr ?? this.descriptionAr,
      sortOrder: sortOrder ?? this.sortOrder,
      storyCount: storyCount ?? this.storyCount,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          nameAr == other.nameAr &&
          descriptionAr == other.descriptionAr &&
          sortOrder == other.sortOrder &&
          storyCount == other.storyCount &&
          isActive == other.isActive &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    nameAr,
    descriptionAr,
    sortOrder,
    storyCount,
    isActive,
    updatedAt,
  );

  @override
  String toString() =>
      'Category(id: $id, nameAr: $nameAr, storyCount: $storyCount, sortOrder: $sortOrder)';
}
