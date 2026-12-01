import '../../quotes/domain/quote.dart';
import '../../references/domain/reference_work.dart';
import '../../timeline/domain/timeline_event.dart';
import '../../wisdom/domain/wisdom_article.dart';

/// Aggregated domain contract for static educational content:
/// Timeline events, Reference works, Wisdom articles, and Quotes.
abstract class EducationalContentRepository {
  Future<List<TimelineEvent>> getTimelineEvents();
  Future<List<ReferenceWork>> getReferenceWorks();
  Future<List<WisdomArticle>> getWisdomArticles();
  Future<List<Quote>> getQuotes();
}
