import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/canonical_id_resolver.dart';
import '../../domain/story.dart';
import '../../domain/story_citation.dart';
import '../../domain/story_section.dart';

/// Firestore Data Transfer Object (DTO) for [Story].
///
/// Handles Firestore mapping, server timestamp conversions, safe null handling,
/// and canonical/legacy identifier preservation.
class StoryDto {
  static Map<String, dynamic> toMap(Story story, {bool isNew = false}) {
    final map = <String, dynamic>{
      'id': story.id,
      'legacyId': story.legacyId,
      'name': story.name,
      'normalizedName': story.normalizedName,
      'searchKeywords': story.searchKeywords,
      'laqab': story.laqab,
      'medallion': story.medallion,
      'teaser': story.teaser,
      'categoryIds': story.categoryIds,
      'summary': story.summary,
      'sections': story.sections
          .map((s) => {'title': s.title, 'body': s.body})
          .toList(),
      'citations': story.citations
          .map(
            (c) => {
              'rawText': c.rawText,
              if (c.workTitle != null) 'workTitle': c.workTitle,
              if (c.author != null) 'author': c.author,
              if (c.context != null) 'context': c.context,
              if (c.refId != null) 'refId': c.refId,
            },
          )
          .toList(),
      'sortOrder': story.sortOrder,
      'isPublished': story.isPublished,
      'version': story.version,
      if (story.audioUrl != null) 'audioUrl': story.audioUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (isNew) {
      map['createdAt'] = FieldValue.serverTimestamp();
    } else if (story.createdAt != null) {
      map['createdAt'] = Timestamp.fromDate(story.createdAt!);
    }

    return map;
  }

  static Story fromMap(Map<String, dynamic> data, String docId) {
    final canonicalId = CanonicalIdResolver.toCanonicalId(
      data['id'] as String? ?? docId,
    );
    final legacyId =
        data['legacyId'] as String? ??
        CanonicalIdResolver.getLegacyIdOrSelf(canonicalId);

    final rawSections = data['sections'] as List<dynamic>? ?? const [];
    final sections = rawSections
        .map((s) {
          if (s is Map) {
            return StorySection(
              title: s['title'] as String? ?? '',
              body: s['body'] as String? ?? '',
            );
          }
          return null;
        })
        .whereType<StorySection>()
        .toList();

    final rawCitations = data['citations'] as List<dynamic>? ?? const [];
    final citations = rawCitations
        .map((c) {
          if (c is Map) {
            return StoryCitation(
              rawText: c['rawText'] as String? ?? '',
              workTitle: c['workTitle'] as String?,
              author: c['author'] as String?,
              context: c['context'] as String?,
              refId: c['refId'] as String?,
            );
          } else if (c is String) {
            // Backward compatibility fallback if raw string array exists
            return StoryCitation(rawText: c);
          }
          return null;
        })
        .whereType<StoryCitation>()
        .toList();

    return Story(
      id: canonicalId,
      legacyId: legacyId,
      name: data['name'] as String? ?? '',
      normalizedName: data['normalizedName'] as String? ?? '',
      searchKeywords:
          (data['searchKeywords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      laqab: data['laqab'] as String?,
      medallion: data['medallion'] as String? ?? '',
      teaser: data['teaser'] as String? ?? '',
      categoryIds:
          (data['categoryIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      summary: data['summary'] as String? ?? '',
      sections: sections,
      citations: citations,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      isPublished: data['isPublished'] as bool? ?? true,
      version: (data['version'] as num?)?.toInt() ?? 1,
      audioUrl: data['audioUrl'] as String?,
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static Story fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return fromMap(data, snapshot.id);
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) {
      return value.toDate().toUtc();
    }
    if (value is String) {
      return DateTime.tryParse(value)?.toUtc();
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    return null;
  }
}
