import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/category.dart';

/// Firestore DTO for [Category].
class CategoryDto {
  static Map<String, dynamic> toMap(Category category) {
    return {
      'id': category.id,
      'nameAr': category.nameAr,
      'descriptionAr': category.descriptionAr,
      'sortOrder': category.sortOrder,
      'storyCount': category.storyCount,
      'isActive': category.isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static Category fromMap(Map<String, dynamic> data, String docId) {
    return Category(
      id: data['id'] as String? ?? docId,
      nameAr: data['nameAr'] as String? ?? '',
      descriptionAr: data['descriptionAr'] as String? ?? '',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      storyCount: (data['storyCount'] as num?)?.toInt() ?? 0,
      isActive: data['isActive'] as bool? ?? true,
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static Category fromSnapshot(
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
