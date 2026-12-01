import 'package:flutter/foundation.dart';

/// Multiple-choice question entity belonging to a [LearningQuiz].
@immutable
class QuizQuestion {
  /// Canonical question identifier.
  final String id;

  /// Foreign key linking question to [LearningQuiz.id].
  final String quizId;

  /// Arabic prompt of the question.
  final String questionText;

  /// Ordered list of candidate answers (minimum 2).
  final List<String> choices;

  /// Zero-based index into [choices] indicating the correct answer.
  /// Null for public quiz question entities to protect answer keys from client exposure.
  final int? correctChoiceIndex;

  /// Optional educational feedback explaining the correct answer to the child.
  final String? explanation;

  /// Presentation order within the quiz.
  final int sortOrder;

  QuizQuestion({
    required this.id,
    required this.quizId,
    required this.questionText,
    required List<String> choices,
    this.correctChoiceIndex,
    this.explanation,
    this.sortOrder = 0,
  }) : choices = List.unmodifiable(choices) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Question ID cannot be empty');
    }
    if (quizId.trim().isEmpty) {
      throw ArgumentError.value(quizId, 'quizId', 'Quiz ID cannot be empty');
    }
    if (questionText.trim().isEmpty) {
      throw ArgumentError.value(
        questionText,
        'questionText',
        'Question text cannot be empty',
      );
    }
    if (choices.length < 2) {
      throw ArgumentError.value(
        choices.length,
        'choices',
        'A question must have at least 2 choices',
      );
    }
    for (int i = 0; i < choices.length; i++) {
      if (choices[i].trim().isEmpty) {
        throw ArgumentError.value(
          choices[i],
          'choices[$i]',
          'Choice at index $i cannot be empty',
        );
      }
    }
    if (correctChoiceIndex != null &&
        (correctChoiceIndex! < 0 || correctChoiceIndex! >= choices.length)) {
      throw ArgumentError.value(
        correctChoiceIndex,
        'correctChoiceIndex',
        'Correct choice index ($correctChoiceIndex) must be between 0 and ${choices.length - 1}',
      );
    }
    if (sortOrder < 0) {
      throw ArgumentError.value(
        sortOrder,
        'sortOrder',
        'Sort order cannot be negative',
      );
    }
  }

  /// Convenience getter for the correct answer text (null if answer is protected).
  String? get correctChoiceText =>
      correctChoiceIndex != null ? choices[correctChoiceIndex!] : null;

  QuizQuestion copyWith({
    String? id,
    String? quizId,
    String? questionText,
    List<String>? choices,
    int? correctChoiceIndex,
    String? explanation,
    int? sortOrder,
  }) {
    return QuizQuestion(
      id: id ?? this.id,
      quizId: quizId ?? this.quizId,
      questionText: questionText ?? this.questionText,
      choices: choices ?? this.choices,
      correctChoiceIndex: correctChoiceIndex ?? this.correctChoiceIndex,
      explanation: explanation ?? this.explanation,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuizQuestion &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          quizId == other.quizId &&
          questionText == other.questionText &&
          listEquals(choices, other.choices) &&
          correctChoiceIndex == other.correctChoiceIndex &&
          explanation == other.explanation &&
          sortOrder == other.sortOrder;

  @override
  int get hashCode => Object.hash(
    id,
    quizId,
    questionText,
    Object.hashAll(choices),
    correctChoiceIndex,
    explanation,
    sortOrder,
  );

  @override
  String toString() =>
      'QuizQuestion(id: $id, quizId: $quizId, sortOrder: $sortOrder, choices: ${choices.length})';
}
