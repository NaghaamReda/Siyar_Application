import 'package:isar/isar.dart';

part 'isar_sync_metadata.g.dart';

/// Local synchronization checkpoint metadata stored in Isar.
///
/// Tracks the authoritative server-returned `updatedAt` and compound cursor `docId`
/// to guarantee deterministic resumption and tie-breaking across sync executions.
@Collection()
class IsarSyncMetadata {
  Id id = Isar.autoIncrement;

  /// Unique collection identifier (e.g. `'stories'`, `'categories'`, `'timeline'`).
  @Index(unique: true)
  late String collectionKey;

  /// Server-authoritative timestamp of the last successfully processed document.
  late DateTime lastSyncedAt;

  /// Document ID cursor for tie-breaking identical timestamps during pagination.
  String? lastSyncedDocId;

  /// Indicates whether the initial multi-phase hydration has fully completed.
  late bool isInitialSyncComplete;

  /// Cached count of records in this collection.
  int? recordCount;
}
