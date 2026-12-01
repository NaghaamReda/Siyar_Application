import 'package:isar/isar.dart';

import '../../domain/story.dart';
import '../../domain/story_citation.dart';
import '../../domain/story_section.dart';
import '../../domain/story_summary.dart';

part 'isar_story.g.dart';

/// Local offline persistence schema for biography stories in Isar.
@Collection()
class IsarStory {
  Id id = Isar.autoIncrement;

  /// Unique canonical slug (e.g. `bura-a`, `abu-bakr`).
  @Index(unique: true)
  late String canonicalId;

  /// Original source identifier preserving legacy lookups (e.g. `bura'a`).
  @Index()
  String? legacyId;

  late String name;
  late String normalizedName;
  late List<String> searchKeywords;
  String? laqab;
  late String medallion;
  late String teaser;
  late List<String> categoryIds;
  late String summary;

  late List<IsarStorySection> sections;
  late List<IsarStoryCitation> citations;

  @Index()
  late int sortOrder;

  @Index()
  late bool isPublished;

  late int version;
  String? audioUrl;
  DateTime? createdAt;

  @Index()
  DateTime? updatedAt;
}

@Embedded()
class IsarStorySection {
  String? title;
  String? body;
}

@Embedded()
class IsarStoryCitation {
  String? rawText;
  String? workTitle;
  String? author;
  String? context;
  String? refId;
}

/// Mapper between [Story] domain model and [IsarStory] local schema.
class IsarStoryMapper {
  static IsarStory toIsar(Story story) {
    return IsarStory()
      ..canonicalId = story.id
      ..legacyId = story.legacyId
      ..name = story.name
      ..normalizedName = story.normalizedName
      ..searchKeywords = story.searchKeywords
      ..laqab = story.laqab
      ..medallion = story.medallion
      ..teaser = story.teaser
      ..categoryIds = story.categoryIds
      ..summary = story.summary
      ..sections = story.sections
          .map(
            (s) => IsarStorySection()
              ..title = s.title
              ..body = s.body,
          )
          .toList()
      ..citations = story.citations
          .map(
            (c) => IsarStoryCitation()
              ..rawText = c.rawText
              ..workTitle = c.workTitle
              ..author = c.author
              ..context = c.context
              ..refId = c.refId,
          )
          .toList()
      ..sortOrder = story.sortOrder
      ..isPublished = story.isPublished
      ..version = story.version
      ..audioUrl = story.audioUrl
      ..createdAt = story.createdAt
      ..updatedAt = story.updatedAt;
  }

  static Story toDomain(IsarStory isarStory) {
    return Story(
      id: isarStory.canonicalId,
      legacyId: isarStory.legacyId ?? isarStory.canonicalId,
      name: isarStory.name,
      normalizedName: isarStory.normalizedName,
      searchKeywords: isarStory.searchKeywords,
      laqab: isarStory.laqab,
      medallion: isarStory.medallion,
      teaser: isarStory.teaser,
      categoryIds: isarStory.categoryIds,
      summary: isarStory.summary,
      sections: isarStory.sections
          .map((s) => StorySection(title: s.title ?? '', body: s.body ?? ''))
          .toList(),
      citations: isarStory.citations
          .map(
            (c) => StoryCitation(
              rawText: c.rawText ?? '',
              workTitle: c.workTitle,
              author: c.author,
              context: c.context,
              refId: c.refId,
            ),
          )
          .toList(),
      sortOrder: isarStory.sortOrder,
      isPublished: isarStory.isPublished,
      version: isarStory.version,
      audioUrl: isarStory.audioUrl,
      createdAt: isarStory.createdAt,
      updatedAt: isarStory.updatedAt,
    );
  }

  static StorySummary toSummary(IsarStory isarStory) {
    return StorySummary(
      id: isarStory.canonicalId,
      legacyId: isarStory.legacyId ?? isarStory.canonicalId,
      name: isarStory.name,
      normalizedName: isarStory.normalizedName,
      searchKeywords: isarStory.searchKeywords,
      laqab: isarStory.laqab,
      medallion: isarStory.medallion,
      teaser: isarStory.teaser,
      categoryIds: isarStory.categoryIds,
      sortOrder: isarStory.sortOrder,
      isPublished: isarStory.isPublished,
    );
  }
}
