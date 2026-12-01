import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/timeline_event.dart';

/// Firestore DTO for [TimelineEvent].
class TimelineEventDto {
  static Map<String, dynamic> toMap(TimelineEvent event) {
    return {
      'id': event.id,
      'yearCE': event.yearCE,
      if (event.yearAH != null) 'yearAH': event.yearAH,
      'badge': event.badge,
      'datetimeTag': event.datetimeTag,
      'title': event.title,
      'description': event.description,
      'sortOrder': event.sortOrder,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static TimelineEvent fromMap(Map<String, dynamic> data, String docId) {
    return TimelineEvent(
      id: data['id'] as String? ?? docId,
      yearCE: (data['yearCE'] as num?)?.toInt() ?? 0,
      yearAH: (data['yearAH'] as num?)?.toInt(),
      badge: data['badge'] as String? ?? '',
      datetimeTag: data['datetimeTag'] as String? ?? '',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static TimelineEvent fromSnapshot(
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
