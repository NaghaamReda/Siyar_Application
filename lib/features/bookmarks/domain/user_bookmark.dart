import 'package:flutter/foundation.dart';

/// User saved bookmark for quick biography access.
@immutable
class UserBookmark {
  /// Canonical identifier of the bookmarked story.
  final String storyId;

  /// Timestamp when the bookmark was created.
  final DateTime createdAt;

  const UserBookmark({required this.storyId, required this.createdAt});

  UserBookmark copyWith({String? storyId, DateTime? createdAt}) {
    return UserBookmark(
      storyId: storyId ?? this.storyId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserBookmark &&
          runtimeType == other.runtimeType &&
          storyId == other.storyId &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(storyId, createdAt);

  @override
  String toString() => 'UserBookmark(storyId: $storyId, createdAt: $createdAt)';
}
