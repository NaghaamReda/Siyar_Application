/// Arabic text normalization utility for derived search and indexing.
///
/// Strictly mirrors the algorithm from Phase 00 (`js/main.js`):
/// - Strips Arabic diacritics / harakat and tatweel (`[\u064B-\u065F\u0670\u0640]`).
/// - Unifies Alef variants (`[أإآٱ]` -> `ا`).
/// - Unifies Taa Marbuta (`ة` -> `ه`).
/// - Unifies Yaa / Alef Maqsura (`ى` -> `ي`).
/// - Collapses multiple spaces and trims.
///
/// NOTE: Normalized text and keywords are DERIVED search indexes and must
/// NEVER replace or overwrite authoritative historical source prose.
class ArabicSearchNormalizer {
  ArabicSearchNormalizer._();

  static final RegExp _diacriticsRegex = RegExp(r'[\u064B-\u065F\u0670\u0640]');
  static final RegExp _alefVariantsRegex = RegExp(r'[أإآٱ]');
  static final RegExp _multipleSpacesRegex = RegExp(r'\s+');

  /// Normalizes Arabic text for token search and index matching.
  static String normalize(String? text) {
    if (text == null || text.isEmpty) return '';

    return text
        .replaceAll(_diacriticsRegex, '')
        .replaceAll(_alefVariantsRegex, 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(_multipleSpacesRegex, ' ')
        .trim()
        .toLowerCase();
  }

  /// Extracts unique search keywords for Firestore array token indexing.
  static List<String> extractKeywords(String text) {
    final normalized = normalize(text);
    if (normalized.isEmpty) return const [];

    final tokens = normalized
        .split(' ')
        .map((t) => t.trim())
        .where((t) => t.length > 1) // exclude single letter fragments
        .toSet()
        .toList();

    return tokens;
  }
}
