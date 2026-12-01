import 'dart:async';

import '../../quotes/domain/quote.dart';
import '../../quotes/domain/quote_repository.dart';
import '../../references/domain/reference_repository.dart';
import '../../references/domain/reference_work.dart';
import '../../timeline/domain/timeline_event.dart';
import '../../timeline/domain/timeline_repository.dart';
import '../../wisdom/domain/wisdom_article.dart';
import '../../wisdom/domain/wisdom_repository.dart';
import '../domain/educational_content_repository.dart';
import 'firestore/firestore_content_repository.dart';
import 'isar/local_content_repository.dart';

/// Offline-first implementation for static educational content:
/// Timeline events, Reference works, Wisdom articles, and Quotes.
class OfflineFirstContentRepository
    implements
        EducationalContentRepository,
        TimelineRepository,
        ReferenceRepository,
        WisdomRepository,
        QuoteRepository {
  final LocalContentRepository localRepo;
  final FirestoreContentRepository? remoteRepo;

  OfflineFirstContentRepository({required this.localRepo, this.remoteRepo});

  @override
  Future<List<TimelineEvent>> getTimelineEvents() async {
    final local = await localRepo.getTimelineEvents();
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local.isEmpty) {
      try {
        final events = await remote.getTimelineEvents();
        if (events.isNotEmpty) await localRepo.saveTimelineEvents(events);
        return events;
      } catch (_) {}
      return local;
    } else {
      unawaited(_refreshTimeline(remote));
      return local;
    }
  }

  Future<void> _refreshTimeline(FirestoreContentRepository remote) async {
    try {
      final events = await remote.getTimelineEvents();
      if (events.isNotEmpty) await localRepo.saveTimelineEvents(events);
    } catch (_) {}
  }

  @override
  Future<List<ReferenceWork>> getReferenceWorks() async {
    final local = await localRepo.getReferenceWorks();
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local.isEmpty) {
      try {
        final refs = await remote.getReferenceWorks();
        if (refs.isNotEmpty) await localRepo.saveReferenceWorks(refs);
        return refs;
      } catch (_) {}
      return local;
    } else {
      unawaited(_refreshReferences(remote));
      return local;
    }
  }

  Future<void> _refreshReferences(FirestoreContentRepository remote) async {
    try {
      final refs = await remote.getReferenceWorks();
      if (refs.isNotEmpty) await localRepo.saveReferenceWorks(refs);
    } catch (_) {}
  }

  @override
  Future<List<WisdomArticle>> getWisdomArticles() async {
    final local = await localRepo.getWisdomArticles();
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local.isEmpty) {
      try {
        final articles = await remote.getWisdomArticles();
        if (articles.isNotEmpty) await localRepo.saveWisdomArticles(articles);
        return articles;
      } catch (_) {}
      return local;
    } else {
      unawaited(_refreshWisdom(remote));
      return local;
    }
  }

  Future<void> _refreshWisdom(FirestoreContentRepository remote) async {
    try {
      final articles = await remote.getWisdomArticles();
      if (articles.isNotEmpty) await localRepo.saveWisdomArticles(articles);
    } catch (_) {}
  }

  @override
  Future<List<Quote>> getQuotes() async {
    final local = await localRepo.getQuotes();
    final remote = remoteRepo;
    if (remote == null) return local;

    if (local.isEmpty) {
      try {
        final quotes = await remote.getQuotes();
        if (quotes.isNotEmpty) await localRepo.saveQuotes(quotes);
        return quotes;
      } catch (_) {}
      return local;
    } else {
      unawaited(_refreshQuotes(remote));
      return local;
    }
  }

  Future<void> _refreshQuotes(FirestoreContentRepository remote) async {
    try {
      final quotes = await remote.getQuotes();
      if (quotes.isNotEmpty) await localRepo.saveQuotes(quotes);
    } catch (_) {}
  }
}
