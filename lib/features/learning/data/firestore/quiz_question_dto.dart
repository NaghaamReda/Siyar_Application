import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/quiz_question.dart';

/// Firestore Data Transfer Object for [QuizQuestion].
///
/// Path: `learning_quizzes/{quizId}/questions/{questionId}`
class QuizQuestionDto {
  const QuizQuestionDto._();

  /// Serializes a [QuizQuestion] entity into a participant-safe map for public Firestore documents.
  /// Strictly omits [QuizQuestion.correctChoiceIndex] to prevent answer-key exposure.
  static Map<String, dynamic> toMap(QuizQuestion question) {
    return {
      'id': question.id,
      'quizId': question.quizId,
      'questionText': question.questionText,
      'choices': question.choices,
      if (question.explanation != null) 'explanation': question.explanation,
      'sortOrder': question.sortOrder,
    };
  }

  /// Explicit alias for public question document serialization.
  static Map<String, dynamic> toPublicMap(QuizQuestion question) =>
      toMap(question);

  static QuizQuestion fromMap(Map<String, dynamic> data, String documentId) {
    final rawChoices = data['choices'];
    final choices = <String>[];
    if (rawChoices is List) {
      for (final item in rawChoices) {
        choices.add(item?.toString() ?? '');
      }
    }

    return QuizQuestion(
      id: (data['id'] as String?)?.trim().isNotEmpty == true
          ? data['id'] as String
          : documentId,
      quizId: data['quizId'] as String? ?? '',
      questionText: data['questionText'] as String? ?? '',
      choices: choices.isNotEmpty ? choices : const ['خيار 1', 'خيار 2'],
      correctChoiceIndex: (data['correctChoiceIndex'] as num?)?.toInt(),
      explanation: data['explanation'] as String?,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  static QuizQuestion fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    return fromMap(snapshot.data() ?? {}, snapshot.id);
  }
}
