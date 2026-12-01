import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/learning_quiz.dart';

/// Firestore Data Transfer Object for [LearningQuiz].
///
/// Path: `learning_quizzes/{quizId}`
class LearningQuizDto {
  const LearningQuizDto._();

  static Map<String, dynamic> toMap(LearningQuiz quiz) {
    return {
      'id': quiz.id,
      'lessonId': quiz.lessonId,
      'title': quiz.title,
      if (quiz.passingScore != null) 'passingScore': quiz.passingScore,
      if (quiz.createdAt != null)
        'createdAt': Timestamp.fromDate(quiz.createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static LearningQuiz fromMap(Map<String, dynamic> data, String documentId) {
    return LearningQuiz(
      id: (data['id'] as String?)?.trim().isNotEmpty == true
          ? data['id'] as String
          : documentId,
      lessonId: data['lessonId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      passingScore: (data['passingScore'] as num?)?.toInt(),
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static LearningQuiz fromSnapshot(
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
