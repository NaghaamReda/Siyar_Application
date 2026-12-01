import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/learning_lesson.dart';

/// Firestore Data Transfer Object for [LearningLesson].
///
/// Path: `learning_lessons/{lessonId}`
class LearningLessonDto {
  const LearningLessonDto._();

  static Map<String, dynamic> toMap(LearningLesson lesson) {
    return {
      'id': lesson.id,
      'title': lesson.title,
      if (lesson.description != null) 'description': lesson.description,
      'categoryId': lesson.categoryId,
      'ageMin': lesson.ageMin,
      'ageMax': lesson.ageMax,
      'youtubeVideoId': lesson.youtubeVideoId,
      if (lesson.youtubeUrl != null) 'youtubeUrl': lesson.youtubeUrl,
      if (lesson.thumbnailUrl != null) 'thumbnailUrl': lesson.thumbnailUrl,
      if (lesson.durationSeconds != null)
        'durationSeconds': lesson.durationSeconds,
      'sortOrder': lesson.sortOrder,
      'isPublished': lesson.isPublished,
      if (lesson.quizId != null) 'quizId': lesson.quizId,
      if (lesson.createdAt != null)
        'createdAt': Timestamp.fromDate(lesson.createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static LearningLesson fromMap(Map<String, dynamic> data, String documentId) {
    return LearningLesson(
      id: (data['id'] as String?)?.trim().isNotEmpty == true
          ? data['id'] as String
          : documentId,
      title: data['title'] as String? ?? '',
      description: data['description'] as String?,
      categoryId: data['categoryId'] as String? ?? '',
      ageMin: (data['ageMin'] as num?)?.toInt() ?? 5,
      ageMax: (data['ageMax'] as num?)?.toInt() ?? 12,
      youtubeVideoId: data['youtubeVideoId'] as String? ?? '',
      youtubeUrl: data['youtubeUrl'] as String?,
      thumbnailUrl: data['thumbnailUrl'] as String?,
      durationSeconds: (data['durationSeconds'] as num?)?.toInt(),
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      isPublished: data['isPublished'] as bool? ?? false,
      quizId: data['quizId'] as String?,
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static LearningLesson fromSnapshot(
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
