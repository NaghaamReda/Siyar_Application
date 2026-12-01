import 'package:flutter/foundation.dart';

/// Phase indicator for the synchronization pipeline.
enum SyncPhase {
  idle,
  hydrating,
  hydratingCategories,
  hydratingReferences,
  hydratingTimeline,
  hydratingWisdom,
  hydratingQuotes,
  hydratingAchievements,
  hydratingStories,
  deltaSyncing,
  syncingDownstream,
  syncingUpstream,
  drainingQueue,
  reconciling,
  error,
}

/// Comprehensive state snapshot of the offline synchronization engine.
@immutable
class SyncStatus {
  final SyncPhase phase;
  final bool isInitialHydrationComplete;
  final int pendingQueueCount;
  final DateTime? lastSyncedAt;
  final String? lastError;

  const SyncStatus({
    this.phase = SyncPhase.idle,
    this.isInitialHydrationComplete = false,
    this.pendingQueueCount = 0,
    this.lastSyncedAt,
    String? errorMessage,
    String? lastError,
  }) : lastError = errorMessage ?? lastError;

  String? get errorMessage => lastError;

  bool get isSyncing => phase != SyncPhase.idle && phase != SyncPhase.error;

  SyncStatus copyWith({
    SyncPhase? phase,
    bool? isInitialHydrationComplete,
    int? pendingQueueCount,
    DateTime? lastSyncedAt,
    String? lastError,
  }) {
    return SyncStatus(
      phase: phase ?? this.phase,
      isInitialHydrationComplete:
          isInitialHydrationComplete ?? this.isInitialHydrationComplete,
      pendingQueueCount: pendingQueueCount ?? this.pendingQueueCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncStatus &&
          runtimeType == other.runtimeType &&
          phase == other.phase &&
          isInitialHydrationComplete == other.isInitialHydrationComplete &&
          pendingQueueCount == other.pendingQueueCount &&
          lastSyncedAt == other.lastSyncedAt &&
          lastError == other.lastError;

  @override
  int get hashCode => Object.hash(
    phase,
    isInitialHydrationComplete,
    pendingQueueCount,
    lastSyncedAt,
    lastError,
  );

  @override
  String toString() =>
      'SyncStatus(phase: $phase, hydrated: $isInitialHydrationComplete, queue: $pendingQueueCount, error: $lastError)';
}
