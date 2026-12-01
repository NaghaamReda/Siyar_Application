import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/learning_category.dart';

/// Firestore Data Transfer Object for [LearningCategory].
///
/// Path: `learning_categories/{categoryId}`
class LearningCategoryDto {
  const LearningCategoryDto._();

  static Map<String, dynamic> toMap(LearningCategory category) {
    return {
      'id': category.id,
      'name': category.name,
      if (category.description != null) 'description': category.description,
      'sortOrder': category.sortOrder,
      'isActive': category.isActive,
      if (category.createdAt != null)
        'createdAt': Timestamp.fromDate(category.createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static LearningCategory fromMap(
    Map<String, dynamic> data,
    String documentId,
  ) {
    return LearningCategory(
      id: (data['id'] as String?)?.trim().isNotEmpty == true
          ? data['id'] as String
          : documentId,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: data['isActive'] as bool? ?? true,
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static LearningCategory fromSnapshot(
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
