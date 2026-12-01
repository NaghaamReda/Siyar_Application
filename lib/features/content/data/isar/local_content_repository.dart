import 'package:isar/isar.dart';

import '../../../quotes/domain/quote.dart';
import '../../../quotes/domain/quote_repository.dart';
import '../../../references/domain/reference_repository.dart';
import '../../../references/domain/reference_work.dart';
import '../../../timeline/domain/timeline_event.dart';
import '../../../timeline/domain/timeline_repository.dart';
import '../../../wisdom/domain/wisdom_article.dart';
import '../../../wisdom/domain/wisdom_repository.dart';
import 'isar_content_models.dart';

/// Local Isar repository for static educational content.
class LocalContentRepository
    implements
        TimelineRepository,
        ReferenceRepository,
        WisdomRepository,
        QuoteRepository {
  final Isar _isar;

  LocalContentRepository(this._isar);

  @override
  Future<List<TimelineEvent>> getTimelineEvents() async {
    final results = await _isar.isarTimelineEvents
        .filter()
        .sortOrderGreaterThan(0)
        .sortBySortOrder()
        .findAll();

    return results.map(IsarContentMappers.toDomainTimeline).toList();
  }

  @override
  Future<List<ReferenceWork>> getReferenceWorks() async {
    final results = await _isar.isarReferenceWorks
        .filter()
        .sortOrderGreaterThan(0)
        .sortBySortOrder()
        .findAll();

    return results.map(IsarContentMappers.toDomainReference).toList();
  }

  @override
  Future<List<WisdomArticle>> getWisdomArticles() async {
    final results = await _isar.isarWisdomArticles
        .filter()
        .sortOrderGreaterThan(0)
        .sortBySortOrder()
        .findAll();

    return results.map(IsarContentMappers.toDomainWisdom).toList();
  }

  @override
  Future<List<Quote>> getQuotes() async {
    final results = await _isar.isarQuotes
        .filter()
        .sortOrderGreaterThan(0)
        .sortBySortOrder()
        .findAll();

    return results.map(IsarContentMappers.toDomainQuote).toList();
  }

  /// Bulk seed/save methods for offline static content
  Future<void> saveTimelineEvents(List<TimelineEvent> events) async {
    await _isar.writeTxn(() async {
      for (final event in events) {
        final existing = await _isar.isarTimelineEvents
            .filter()
            .eventIdEqualTo(event.id)
            .findFirst();

        final isarModel = IsarContentMappers.toIsarTimeline(event);
        if (existing != null) isarModel.id = existing.id;
        await _isar.isarTimelineEvents.put(isarModel);
      }
    });
  }

  Future<void> saveReferenceWorks(List<ReferenceWork> refs) async {
    await _isar.writeTxn(() async {
      for (final ref in refs) {
        final existing = await _isar.isarReferenceWorks
            .filter()
            .refIdEqualTo(ref.id)
            .findFirst();

        final isarModel = IsarContentMappers.toIsarReference(ref);
        if (existing != null) isarModel.id = existing.id;
        await _isar.isarReferenceWorks.put(isarModel);
      }
    });
  }

  Future<void> saveWisdomArticles(List<WisdomArticle> articles) async {
    await _isar.writeTxn(() async {
      for (final art in articles) {
        final existing = await _isar.isarWisdomArticles
            .filter()
            .articleIdEqualTo(art.id)
            .findFirst();

        final isarModel = IsarContentMappers.toIsarWisdom(art);
        if (existing != null) isarModel.id = existing.id;
        await _isar.isarWisdomArticles.put(isarModel);
      }
    });
  }

  Future<void> saveQuotes(List<Quote> quotes) async {
    await _isar.writeTxn(() async {
      for (final q in quotes) {
        final existing = await _isar.isarQuotes
            .filter()
            .quoteIdEqualTo(q.id)
            .findFirst();

        final isarModel = IsarContentMappers.toIsarQuote(q);
        if (existing != null) isarModel.id = existing.id;
        await _isar.isarQuotes.put(isarModel);
      }
    });
  }
}
