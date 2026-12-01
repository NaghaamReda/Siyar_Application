import 'quote.dart';

/// Abstract contract for retrieving hadith and Quran carousel quotes.
abstract class QuoteRepository {
  /// Fetches all 3 quotes ordered by [Quote.sortOrder].
  Future<List<Quote>> getQuotes();
}
