import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/educational_content_repository.dart';
import '../../../quotes/data/firestore/quote_dto.dart';
import '../../../quotes/domain/quote.dart';
import '../../../quotes/domain/quote_repository.dart';
import '../../../references/data/firestore/reference_work_dto.dart';
import '../../../references/domain/reference_repository.dart';
import '../../../references/domain/reference_work.dart';
import '../../../timeline/data/firestore/timeline_event_dto.dart';
import '../../../timeline/domain/timeline_event.dart';
import '../../../timeline/domain/timeline_repository.dart';
import '../../../wisdom/data/firestore/wisdom_article_dto.dart';
import '../../../wisdom/domain/wisdom_article.dart';
import '../../../wisdom/domain/wisdom_repository.dart';

/// Concrete Firestore implementation for static historical and curated content.
class FirestoreContentRepository
    implements
        EducationalContentRepository,
        TimelineRepository,
        ReferenceRepository,
        WisdomRepository,
        QuoteRepository {
  final FirebaseFirestore _firestore;

  FirestoreContentRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<TimelineEvent>> getTimelineEvents() async {
    var snapshot = await _firestore
        .collection('timeline')
        .orderBy('sortOrder', descending: false)
        .get();

    if (snapshot.docs.isEmpty) {
      snapshot = await _firestore
          .collection('timeline_events')
          .orderBy('sortOrder', descending: false)
          .get();
    }

    return snapshot.docs.map(TimelineEventDto.fromSnapshot).toList();
  }

  @override
  Future<List<ReferenceWork>> getReferenceWorks() async {
    var snapshot = await _firestore
        .collection('references')
        .orderBy('sortOrder', descending: false)
        .get();

    if (snapshot.docs.isEmpty) {
      snapshot = await _firestore
          .collection('reference_works')
          .orderBy('sortOrder', descending: false)
          .get();
    }

    return snapshot.docs.map(ReferenceWorkDto.fromSnapshot).toList();
  }

  @override
  Future<List<WisdomArticle>> getWisdomArticles() async {
    var snapshot = await _firestore
        .collection('wisdom')
        .orderBy('sortOrder', descending: false)
        .get();

    if (snapshot.docs.isEmpty) {
      snapshot = await _firestore
          .collection('wisdom_articles')
          .orderBy('sortOrder', descending: false)
          .get();
    }

    return snapshot.docs.map(WisdomArticleDto.fromSnapshot).toList();
  }

  @override
  Future<List<Quote>> getQuotes() async {
    final snapshot = await _firestore
        .collection('quotes')
        .orderBy('sortOrder', descending: false)
        .get();

    return snapshot.docs.map(QuoteDto.fromSnapshot).toList();
  }
}
