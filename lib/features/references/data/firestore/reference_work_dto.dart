import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/reference_work.dart';

/// Firestore DTO for [ReferenceWork].
class ReferenceWorkDto {
  static Map<String, dynamic> toMap(ReferenceWork ref) {
    return {
      'id': ref.id,
      'title': ref.title,
      'author': ref.author,
      'deathYear': ref.deathYear,
      'deathYearAH': ref.deathYearAH,
      'sortOrder': ref.sortOrder,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static ReferenceWork fromMap(Map<String, dynamic> data, String docId) {
    return ReferenceWork(
      id: data['id'] as String? ?? docId,
      title: data['title'] as String? ?? '',
      author: data['author'] as String? ?? '',
      deathYear: data['deathYear'] as String? ?? '',
      deathYearAH: (data['deathYearAH'] as num?)?.toInt() ?? 0,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static ReferenceWork fromSnapshot(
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
