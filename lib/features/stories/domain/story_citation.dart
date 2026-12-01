import 'package:flutter/foundation.dart';

/// Semantic representation of a verified source citation associated with a story.
///
/// Preserves the exact source citation text discovered in Phase 00 (344 citations across 127 stories).
/// Does not invent unsupported attributes (such as page or volume numbers that were not present in source).
@immutable
class StoryCitation {
  /// The exact verbatim citation string from the original source HTML `<li>` tag.
  final String rawText;

  /// The title of the cited reference work or book, if identified (e.g. `السيرة النبوية`, `صحيح البخاري`).
  final String? workTitle;

  /// The author or scholar cited, if present in citation text (e.g. `ابن هشام`, `ابن كثير`, `الذهبي`).
  final String? author;

  /// Contextual narrative or chapter description cited (e.g. `قصة الغار والهجرة`, `ترجمته الكاملة`).
  final String? context;

  /// Optional canonical ID linking to one of the 10 canonical [ReferenceWork] entities (e.g. `ref-01`).
  final String? refId;

  const StoryCitation({
    required this.rawText,
    this.workTitle,
    this.author,
    this.context,
    this.refId,
  });

  StoryCitation copyWith({
    String? rawText,
    String? workTitle,
    String? author,
    String? context,
    String? refId,
  }) {
    return StoryCitation(
      rawText: rawText ?? this.rawText,
      workTitle: workTitle ?? this.workTitle,
      author: author ?? this.author,
      context: context ?? this.context,
      refId: refId ?? this.refId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoryCitation &&
          runtimeType == other.runtimeType &&
          rawText == other.rawText &&
          workTitle == other.workTitle &&
          author == other.author &&
          context == other.context &&
          refId == other.refId;

  @override
  int get hashCode => Object.hash(rawText, workTitle, author, context, refId);

  @override
  String toString() =>
      'StoryCitation(rawText: $rawText, workTitle: $workTitle, author: $author, context: $context, refId: $refId)';
}
