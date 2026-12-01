import 'package:flutter/foundation.dart';

/// User reading progress for an individual biography.
@immutable
class UserProgress {
  /// Canonical identifier of the biography (e.g. `bura-a`, `abu-bakr`).
  final String storyId;

  /// Whether the user has opened/started reading this biography.
  final bool isStarted;

  /// Whether the user has completed reading this biography (monotonic: once true, never reverts to false).
  final bool isCompleted;

  /// Reading scroll depth percentage (0.0 to 1.0).
  final double scrollPercent;

  /// Timestamp of the latest reading session.
  final DateTime? lastReadAt;

  /// Timestamp when the biography was marked complete.
  final DateTime? completedAt;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  const UserProgress({
    required this.storyId,
    this.isStarted = true,
    this.isCompleted = false,
    this.scrollPercent = 0.0,
    this.lastReadAt,
    this.completedAt,
    this.updatedAt,
  });

  UserProgress copyWith({
    String? storyId,
    bool? isStarted,
    bool? isCompleted,
    double? scrollPercent,
    DateTime? lastReadAt,
    DateTime? completedAt,
    DateTime? updatedAt,
  }) {
    return UserProgress(
      storyId: storyId ?? this.storyId,
      isStarted: isStarted ?? this.isStarted,
      // Monotonic guarantee: once isCompleted is true, it remains true unless explicitly requested
      isCompleted: isCompleted ?? this.isCompleted,
      scrollPercent: scrollPercent ?? this.scrollPercent,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProgress &&
          runtimeType == other.runtimeType &&
          storyId == other.storyId &&
          isStarted == other.isStarted &&
          isCompleted == other.isCompleted &&
          (scrollPercent - other.scrollPercent).abs() < 0.0001 &&
          lastReadAt == other.lastReadAt &&
          completedAt == other.completedAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    storyId,
    isStarted,
    isCompleted,
    scrollPercent,
    lastReadAt,
    completedAt,
    updatedAt,
  );

  @override
  String toString() =>
      'UserProgress(storyId: $storyId, isCompleted: $isCompleted, scrollPercent: $scrollPercent)';
}
