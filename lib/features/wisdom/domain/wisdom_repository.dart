import 'wisdom_article.dart';

/// Abstract contract for retrieving curated wisdom lessons.
abstract class WisdomRepository {
  /// Fetches all 3 wisdom lessons ordered by [WisdomArticle.sortOrder].
  Future<List<WisdomArticle>> getWisdomArticles();
}
