import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/user_bookmark.dart';

/// Firestore DTO for [UserBookmark].
///
/// Path: `users/{uid}/bookmarks/{storyId}`
class BookmarkDto {
  static Map<String, dynamic> toMap(UserBookmark bookmark) {
    return {
      'storyId': bookmark.storyId,
      'createdAt': Timestamp.fromDate(bookmark.createdAt),
    };
  }

  static UserBookmark fromMap(Map<String, dynamic> data, String storyId) {
    final parsedCreatedAt = _parseDateTime(data['createdAt']) ?? DateTime.now();
    return UserBookmark(
      storyId: data['storyId'] as String? ?? storyId,
      createdAt: parsedCreatedAt,
    );
  }

  static UserBookmark fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    return fromMap(snapshot.data() ?? {}, snapshot.id);
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }
}
