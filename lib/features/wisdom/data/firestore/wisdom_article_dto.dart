import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/wisdom_article.dart';

/// Firestore DTO for [WisdomArticle].
class WisdomArticleDto {
  static Map<String, dynamic> toMap(WisdomArticle article) {
    return {
      'id': article.id,
      'numberBadge': article.numberBadge,
      'title': article.title,
      'body': article.body,
      'sortOrder': article.sortOrder,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static WisdomArticle fromMap(Map<String, dynamic> data, String docId) {
    return WisdomArticle(
      id: data['id'] as String? ?? docId,
      numberBadge: data['numberBadge'] as String? ?? '',
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static WisdomArticle fromSnapshot(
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
