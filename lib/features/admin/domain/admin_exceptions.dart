/// Base exception for admin operation failures.
class AdminOperationException implements Exception {
  final String message;
  final String? code;

  const AdminOperationException(this.message, {this.code});

  @override
  String toString() => 'AdminOperationException: $message (code: $code)';
}

/// Thrown when an administrative action violates referential integrity.
/// E.g. deleting a Category or Reference Work that is referenced by active stories or citations.
class ReferentialIntegrityException extends AdminOperationException {
  final String entityType;
  final String entityId;
  final int referencingCount;
  final List<String> referencingStoryIds;

  ReferentialIntegrityException({
    required String message,
    required this.entityType,
    required this.entityId,
    required this.referencingCount,
    this.referencingStoryIds = const [],
  }) : super(message, code: 'referential_integrity_violation');
}

/// Thrown when attempting to modify migrated historical prose without explicit protection bypass.
class HistoricalProseProtectedException extends AdminOperationException {
  final String storyId;
  final String legacyId;

  HistoricalProseProtectedException({
    required String message,
    required this.storyId,
    required this.legacyId,
  }) : super(message, code: 'historical_prose_protected');
}

/// Thrown when user lookup fails or user is not found.
class AdminUserLookupException extends AdminOperationException {
  AdminUserLookupException(super.message, {super.code = 'user_lookup_failed'});
}
