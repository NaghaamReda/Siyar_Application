import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/user_progress.dart';

/// Firestore DTO for [UserProgress].
///
/// Path: `users/{uid}/progress/{storyId}`
class UserProgressDto {
  static Map<String, dynamic> toMap(UserProgress progress) {
    return {
      'storyId': progress.storyId,
      'isStarted': progress.isStarted,
      'isCompleted': progress.isCompleted,
      'scrollPercent': progress.scrollPercent,
      if (progress.lastReadAt != null)
        'lastReadAt': Timestamp.fromDate(progress.lastReadAt!),
      if (progress.completedAt != null)
        'completedAt': Timestamp.fromDate(progress.completedAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static UserProgress fromMap(Map<String, dynamic> data, String storyId) {
    return UserProgress(
      storyId: data['storyId'] as String? ?? storyId,
      isStarted: data['isStarted'] as bool? ?? true,
      isCompleted: data['isCompleted'] as bool? ?? false,
      scrollPercent: (data['scrollPercent'] as num?)?.toDouble() ?? 0.0,
      lastReadAt: _parseDateTime(data['lastReadAt']),
      completedAt: _parseDateTime(data['completedAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static UserProgress fromSnapshot(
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
