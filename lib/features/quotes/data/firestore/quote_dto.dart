import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/quote.dart';

/// Firestore DTO for [Quote].
class QuoteDto {
  static Map<String, dynamic> toMap(Quote quote) {
    return {
      'id': quote.id,
      'text': quote.text,
      'source': quote.source,
      'sortOrder': quote.sortOrder,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Quote fromMap(Map<String, dynamic> data, String docId) {
    return Quote(
      id: data['id'] as String? ?? docId,
      text: data['text'] as String? ?? '',
      source: data['source'] as String? ?? '',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static Quote fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    return fromMap(snapshot.data() ?? {}, snapshot.id);
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }
}
