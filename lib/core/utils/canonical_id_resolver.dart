/// Deterministic resolver for canonical document IDs and legacy source aliases.
///
/// Implements ADR-03:
/// - Canonical ID: URL-safe kebab-case ASCII slug (e.g. `bura-a`).
/// - Legacy ID: Original source identifier (e.g. `bura'a` from Phase 00 Card #41).
/// - Preserves 100% backward compatibility without breaking external links or bookmarks.
class CanonicalIdResolver {
  CanonicalIdResolver._();

  /// Known legacy aliases mapped to their canonical document IDs.
  static const Map<String, String> _legacyToCanonical = {
    "bura'a": 'bura-a',
    // Reserved for any other verified historical slug variances
  };

  /// Reverse mapping: canonical ID to original legacy source slug.
  static final Map<String, String> _canonicalToLegacy = {
    for (final entry in _legacyToCanonical.entries) entry.value: entry.key,
  };

  /// Resolves an identifier to its canonical URL-safe document ID.
  static String toCanonicalId(String identifier) {
    final trimmed = identifier.trim();
    if (_legacyToCanonical.containsKey(trimmed)) {
      return _legacyToCanonical[trimmed]!;
    }
    return trimmed;
  }

  /// Retrieves the legacy source identifier if one exists, otherwise returns the canonical ID.
  static String getLegacyIdOrSelf(String canonicalId) {
    final trimmed = canonicalId.trim();
    if (_canonicalToLegacy.containsKey(trimmed)) {
      return _canonicalToLegacy[trimmed]!;
    }
    return trimmed;
  }

  /// Indicates whether the given identifier matches a recognized legacy alias.
  static bool isLegacyAlias(String identifier) {
    return _legacyToCanonical.containsKey(identifier.trim());
  }
}
