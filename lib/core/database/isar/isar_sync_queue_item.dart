import 'package:isar/isar.dart';

part 'isar_sync_queue_item.g.dart';

/// Durable offline mutation queue record stored in Isar.
///
/// Guaranteed to be committed in the same atomic transaction as the local entity update,
/// surviving process termination, memory reclaim, and unexpected crashes.
@Collection()
class IsarSyncQueueItem {
  Id id = Isar.autoIncrement;

  /// User owner UID ensuring strict session isolation.
  @Index()
  late String uid;

  /// Entity classification: `'progress'` | `'bookmark'` | `'user_achievement'`.
  @Index()
  late String entityType;

  /// Targeted identifier: `storyId` or `achievementId`.
  late String entityId;

  /// Operation classification: `'upsert'` | `'delete'`.
  late String operationType;

  /// Serialized mutation payload.
  late String payloadJson;

  /// Chronological creation timestamp for FIFO queue processing.
  @Index()
  late DateTime createdAt;

  /// Count of failed synchronization attempts.
  late int retryCount;

  /// Timestamp of the last dispatch attempt.
  DateTime? lastAttemptedAt;

  /// Error message or code from the last dispatch failure.
  String? lastError;
}
