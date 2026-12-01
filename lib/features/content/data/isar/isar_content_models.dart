import 'package:isar/isar.dart';

import '../../../quotes/domain/quote.dart';
import '../../../references/domain/reference_work.dart';
import '../../../timeline/domain/timeline_event.dart';
import '../../../wisdom/domain/wisdom_article.dart';

part 'isar_content_models.g.dart';

@Collection()
class IsarTimelineEvent {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String eventId;

  @Index()
  late int yearCE;

  int? yearAH;
  late String badge;
  late String datetimeTag;
  late String title;
  late String description;

  @Index()
  late int sortOrder;

  DateTime? updatedAt;
}

@Collection()
class IsarReferenceWork {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String refId;

  late String title;
  late String author;
  late String deathYear;
  late int deathYearAH;

  @Index()
  late int sortOrder;

  DateTime? updatedAt;
}

@Collection()
class IsarWisdomArticle {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String articleId;

  late String numberBadge;
  late String title;
  late String body;

  @Index()
  late int sortOrder;

  DateTime? updatedAt;
}

@Collection()
class IsarQuote {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String quoteId;

  late String text;
  late String source;

  @Index()
  late int sortOrder;

  DateTime? updatedAt;
}

/// Mappers for offline static content
class IsarContentMappers {
  static IsarTimelineEvent toIsarTimeline(TimelineEvent event) {
    return IsarTimelineEvent()
      ..eventId = event.id
      ..yearCE = event.yearCE
      ..yearAH = event.yearAH
      ..badge = event.badge
      ..datetimeTag = event.datetimeTag
      ..title = event.title
      ..description = event.description
      ..sortOrder = event.sortOrder
      ..updatedAt = event.updatedAt;
  }

  static TimelineEvent toDomainTimeline(IsarTimelineEvent e) {
    return TimelineEvent(
      id: e.eventId,
      yearCE: e.yearCE,
      yearAH: e.yearAH,
      badge: e.badge,
      datetimeTag: e.datetimeTag,
      title: e.title,
      description: e.description,
      sortOrder: e.sortOrder,
      updatedAt: e.updatedAt,
    );
  }

  static IsarReferenceWork toIsarReference(ReferenceWork ref) {
    return IsarReferenceWork()
      ..refId = ref.id
      ..title = ref.title
      ..author = ref.author
      ..deathYear = ref.deathYear
      ..deathYearAH = ref.deathYearAH
      ..sortOrder = ref.sortOrder
      ..updatedAt = ref.updatedAt;
  }

  static ReferenceWork toDomainReference(IsarReferenceWork r) {
    return ReferenceWork(
      id: r.refId,
      title: r.title,
      author: r.author,
      deathYear: r.deathYear,
      deathYearAH: r.deathYearAH,
      sortOrder: r.sortOrder,
      updatedAt: r.updatedAt,
    );
  }

  static IsarWisdomArticle toIsarWisdom(WisdomArticle w) {
    return IsarWisdomArticle()
      ..articleId = w.id
      ..numberBadge = w.numberBadge
      ..title = w.title
      ..body = w.body
      ..sortOrder = w.sortOrder
      ..updatedAt = w.updatedAt;
  }

  static WisdomArticle toDomainWisdom(IsarWisdomArticle w) {
    return WisdomArticle(
      id: w.articleId,
      numberBadge: w.numberBadge,
      title: w.title,
      body: w.body,
      sortOrder: w.sortOrder,
      updatedAt: w.updatedAt,
    );
  }

  static IsarQuote toIsarQuote(Quote q) {
    return IsarQuote()
      ..quoteId = q.id
      ..text = q.text
      ..source = q.source
      ..sortOrder = q.sortOrder
      ..updatedAt = q.updatedAt;
  }

  static Quote toDomainQuote(IsarQuote q) {
    return Quote(
      id: q.quoteId,
      text: q.text,
      source: q.source,
      sortOrder: q.sortOrder,
      updatedAt: q.updatedAt,
    );
  }
}
