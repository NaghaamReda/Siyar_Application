import 'package:flutter/foundation.dart';

import 'story_citation.dart';
import 'story_section.dart';

/// Complete biography domain entity representing one of the 127 companions.
///
/// Designed around the approved embedded-sections architecture:
/// full sections and citations are embedded to ensure O(1) single-document reads.
@immutable
class Story {
  /// Canonical URL-safe kebab-case identifier (e.g. `bura-a`, `abu-bakr`).
  final String id;

  /// Original source identifier preserving legacy compatibility (e.g. `bura'a`).
  final String legacyId;

  /// Authentic Arabic display name faithful to source (e.g. `أبو بكرٍ الصِّدِّيق`).
  final String name;

  /// Derived normalized name for accent-insensitive search queries.
  final String normalizedName;

  /// Derived token keywords for array-contains search indexing.
  final List<String> searchKeywords;

  /// Classical honorific title / laqab (e.g. `أمينُ هذه الأمة`).
  final String? laqab;

  /// Classical calligraphy medallion initial letter (e.g. `أ`).
  final String medallion;

  /// Intro teaser sentence displayed on the biography card.
  final String teaser;

  /// Canonical category IDs this companion belongs to (e.g. `['kholafa', 'muhajir']`).
  final List<String> categoryIds;

  /// Opening summary paragraph displayed in the sheet before expanding.
  final String summary;

  /// Embedded detailed biography sections (e.g. Islam, Caliphate, Passing).
  final List<StorySection> sections;

  /// Verified source citations (preserving verbatim citation text and reference links).
  final List<StoryCitation> citations;

  /// Curated presentation sequence (1 to 127).
  final int sortOrder;

  /// Publishing visibility flag (for public read access vs draft status).
  final bool isPublished;

  /// Document schema/content version number.
  final int version;

  /// Optional audio narration URL (reserved in schema without current MVP implementation).
  final String? audioUrl;

  /// Document creation timestamp.
  final DateTime? createdAt;

  /// Last modification timestamp (used for delta synchronization).
  final DateTime? updatedAt;

  const Story({
    required this.id,
    required this.legacyId,
    required this.name,
    required this.normalizedName,
    required this.searchKeywords,
    this.laqab,
    required this.medallion,
    required this.teaser,
    required this.categoryIds,
    required this.summary,
    required this.sections,
    required this.citations,
    required this.sortOrder,
    this.isPublished = true,
    this.version = 1,
    this.audioUrl,
    this.createdAt,
    this.updatedAt,
  });

  Story copyWith({
    String? id,
    String? legacyId,
    String? name,
    String? normalizedName,
    List<String>? searchKeywords,
    String? laqab,
    String? medallion,
    String? teaser,
    List<String>? categoryIds,
    String? summary,
    List<StorySection>? sections,
    List<StoryCitation>? citations,
    int? sortOrder,
    bool? isPublished,
    int? version,
    String? audioUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Story(
      id: id ?? this.id,
      legacyId: legacyId ?? this.legacyId,
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      searchKeywords: searchKeywords ?? this.searchKeywords,
      laqab: laqab ?? this.laqab,
      medallion: medallion ?? this.medallion,
      teaser: teaser ?? this.teaser,
      categoryIds: categoryIds ?? this.categoryIds,
      summary: summary ?? this.summary,
      sections: sections ?? this.sections,
      citations: citations ?? this.citations,
      sortOrder: sortOrder ?? this.sortOrder,
      isPublished: isPublished ?? this.isPublished,
      version: version ?? this.version,
      audioUrl: audioUrl ?? this.audioUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Story &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          legacyId == other.legacyId &&
          name == other.name &&
          normalizedName == other.normalizedName &&
          listEquals(searchKeywords, other.searchKeywords) &&
          laqab == other.laqab &&
          medallion == other.medallion &&
          teaser == other.teaser &&
          listEquals(categoryIds, other.categoryIds) &&
          summary == other.summary &&
          listEquals(sections, other.sections) &&
          listEquals(citations, other.citations) &&
          sortOrder == other.sortOrder &&
          isPublished == other.isPublished &&
          version == other.version &&
          audioUrl == other.audioUrl &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hashAll([
    id,
    legacyId,
    name,
    normalizedName,
    Object.hashAll(searchKeywords),
    laqab,
    medallion,
    teaser,
    Object.hashAll(categoryIds),
    summary,
    Object.hashAll(sections),
    Object.hashAll(citations),
    sortOrder,
    isPublished,
    version,
    audioUrl,
    createdAt,
    updatedAt,
  ]);

  @override
  String toString() =>
      'Story(id: $id, legacyId: $legacyId, name: $name, sortOrder: $sortOrder, sections: ${sections.length}, citations: ${citations.length})';
}
