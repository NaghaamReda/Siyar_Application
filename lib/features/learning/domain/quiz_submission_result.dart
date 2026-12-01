import 'package:flutter/foundation.dart';

/// Represents the individual evaluation result for a single question returned
/// authoritatively by the backend scoring function.
@immutable
class QuestionEvaluation {
  final String questionId;
  final int? userChoiceIndex;
  final bool isCorrect;
  final String? explanation;

  const QuestionEvaluation({
    required this.questionId,
    required this.userChoiceIndex,
    required this.isCorrect,
    this.explanation,
  });

  factory QuestionEvaluation.fromMap(Map<String, dynamic> map) {
    return QuestionEvaluation(
      questionId: map['questionId'] as String? ?? '',
      userChoiceIndex: (map['userChoiceIndex'] as num?)?.toInt(),
      isCorrect: map['isCorrect'] as bool? ?? false,
      explanation: map['explanation'] as String?,
    );
  }
}

/// Authoritative result object returned by the server-side `submitQuizAnswers` callable function.
@immutable
class QuizSubmissionResult {
  final int score;
  final int totalQuestions;
  final int percentage;
  final bool isPassed;
  final int bestScore;
  final int attemptsCount;
  final List<QuestionEvaluation> results;

  const QuizSubmissionResult({
    required this.score,
    required this.totalQuestions,
    required this.percentage,
    required this.isPassed,
    required this.bestScore,
    required this.attemptsCount,
    this.results = const [],
  });

  factory QuizSubmissionResult.fromMap(Map<String, dynamic> map) {
    final rawResults = map['results'];
    final parsedResults = <QuestionEvaluation>[];
    if (rawResults is List) {
      for (final item in rawResults) {
        if (item is Map) {
          parsedResults.add(
            QuestionEvaluation.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return QuizSubmissionResult(
      score: (map['score'] as num?)?.toInt() ?? 0,
      totalQuestions: (map['totalQuestions'] as num?)?.toInt() ?? 0,
      percentage: (map['percentage'] as num?)?.toInt() ?? 0,
      isPassed: map['isPassed'] as bool? ?? true,
      bestScore: (map['bestScore'] as num?)?.toInt() ?? 0,
      attemptsCount: (map['attemptsCount'] as num?)?.toInt() ?? 1,
      results: List.unmodifiable(parsedResults),
    );
  }

  /// Returns encouraging Arabic feedback message tailored for children based on score.
  String get feedbackMessage {
    if (totalQuestions <= 0) return 'أحسنت على المحاولة! 🌟';
    // If scaled to standard 10 questions:
    // 10: ممتاز جدًا! 🌟
    // 8-9: أحسنت! استمر 👏
    // 6-7: جيد جدًا! حاول أن تتذكر بعض النقاط مرة أخرى 😊
    // 4-5: بداية جميلة! شاهد الدرس مرة أخرى وحاول مجددًا 💪
    // 0-3: لا بأس! أعد مشاهدة الدرس وحاول مرة أخرى 🌱
    final normalizedScore = (score / totalQuestions) * 10;
    if (normalizedScore >= 9.5) {
      return 'ممتاز جدًا! 🌟';
    } else if (normalizedScore >= 7.5) {
      return 'أحسنت! استمر 👏';
    } else if (normalizedScore >= 5.5) {
      return 'جيد جدًا! حاول أن تتذكر بعض النقاط مرة أخرى 😊';
    } else if (normalizedScore >= 3.5) {
      return 'بداية جميلة! شاهد الدرس مرة أخرى وحاول مجددًا 💪';
    } else {
      return 'لا بأس! أعد مشاهدة الدرس وحاول مرة أخرى 🌱';
    }
  }
}
