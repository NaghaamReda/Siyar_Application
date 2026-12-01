import 'package:flutter/foundation.dart';

/// Lightweight discovery projection / read model for companion biographies on the Home Screen.
///
/// Contains strictly and exclusively the fields required for discovery cards, search,
/// and category filtering, eliminating the deserialization and memory overhead of
/// complete biography prose, all 425 sections, and 344 citations.
///
/// Invariant Protections:
/// - Authoritative complete biography remains in [Story].
/// - [StoryDetailScreen] continues to load the full [Story] via `getStoryById()`.
/// - Historical prose ([name], [laqab], [teaser]) is strictly verbatim with zero modification.
/// - Unsaved or draft biographies ([isPublished] == false) are excluded.
@immutable
class StorySummary {
  /// Unique canonical slug (e.g. `bura-a`, `abu-bakr`).
  final String id;

  /// Original source identifier preserving legacy lookups (e.g. `bura'a`).
  final String legacyId;

  /// Full Arabic display name verbatim from historical sources.
  final String name;

  /// Pre-normalized search name (vowels/diacritics stripped) for fast Arabic matching.
  final String normalizedName;

  /// Curated search keywords.
  final List<String> searchKeywords;

  /// Honorific title or laqab verbatim from historical sources (nullable).
  final String? laqab;

  /// Single calligraphic letter / medallion initial.
  final String medallion;

  /// Authentic opening teaser sentence verbatim from source prose.
  final String teaser;

  /// Canonical category identifiers assigned to this companion biography.
  final List<String> categoryIds;

  /// Curated classical sequence order (1 to 127).
  final int sortOrder;

  /// Publication status flag.
  final bool isPublished;

  const StorySummary({
    required this.id,
    required this.legacyId,
    required this.name,
    required this.normalizedName,
    required this.searchKeywords,
    this.laqab,
    required this.medallion,
    required this.teaser,
    required this.categoryIds,
    required this.sortOrder,
    required this.isPublished,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StorySummary &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          sortOrder == other.sortOrder &&
          isPublished == other.isPublished;

  @override
  int get hashCode => Object.hash(id, sortOrder, isPublished);
}
