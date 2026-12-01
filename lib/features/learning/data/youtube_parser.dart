/// Utility for validating, normalizing, and extracting canonical YouTube video IDs.
class YouTubeParser {
  const YouTubeParser._();

  /// Canonical 11-character regex for YouTube IDs.
  static final RegExp _canonicalIdRegex = RegExp(r'^[a-zA-Z0-9_-]{11}$');

  /// URL matching regex for common YouTube formats.
  static final RegExp _urlRegex = RegExp(
    r'(?:https?:\/\/)?(?:www\.|m\.)?(?:youtube\.com\/(?:watch\?(?:.*&)?v=|embed\/|v\/|shorts\/)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
    caseSensitive: false,
  );

  /// Checks whether a given string is a valid 11-character YouTube video ID.
  static bool isValidVideoId(String? id) {
    if (id == null) return false;
    return _canonicalIdRegex.hasMatch(id.trim());
  }

  /// Extracts the canonical 11-character YouTube video ID from either a raw ID or a URL.
  ///
  /// Returns `null` if the input cannot be resolved to a valid 11-character ID.
  static String? extractVideoId(String? input) {
    if (input == null) return null;
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    // 1. Direct canonical ID check
    if (_canonicalIdRegex.hasMatch(trimmed)) {
      return trimmed;
    }

    // 2. URL parsing check
    final match = _urlRegex.firstMatch(trimmed);
    if (match != null && match.groupCount >= 1) {
      final candidate = match.group(1);
      if (candidate != null && _canonicalIdRegex.hasMatch(candidate)) {
        return candidate;
      }
    }

    // 3. Fallback Uri query parameter check for edge cases (e.g. URI query param v)
    try {
      final uri = Uri.tryParse(trimmed);
      if (uri != null && uri.queryParameters.containsKey('v')) {
        final v = uri.queryParameters['v'];
        if (v != null && _canonicalIdRegex.hasMatch(v)) {
          return v;
        }
      }
    } catch (_) {
      // Ignore parse exceptions
    }

    return null;
  }

  /// Builds a canonical standard watch URL from a video ID.
  static String buildWatchUrl(String videoId) {
    return 'https://www.youtube.com/watch?v=$videoId';
  }

  /// Generates a standard YouTube thumbnail URL from a video ID.
  /// Supported qualities: `hqdefault`, `mqdefault`, `sddefault`, `maxresdefault`.
  static String buildThumbnailUrl(
    String videoId, {
    String quality = 'hqdefault',
  }) {
    return 'https://img.youtube.com/vi/$videoId/$quality.jpg';
  }
}
