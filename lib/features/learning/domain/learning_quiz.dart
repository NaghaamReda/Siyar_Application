import 'package:flutter/foundation.dart';

/// Interactive educational quiz entity attached to a [LearningLesson].
@immutable
class LearningQuiz {
  /// Canonical quiz identifier.
  final String id;

  /// Foreign key linking this quiz to its parent [LearningLesson.id].
  final String lessonId;

  /// Title of the quiz (e.g. `اختبار سورة الفاتحة`).
  final String title;

  /// Optional passing score threshold (not strictly enforced by default).
  final int? passingScore;

  /// Creation timestamp.
  final DateTime? createdAt;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  LearningQuiz({
    required this.id,
    required this.lessonId,
    required this.title,
    this.passingScore,
    this.createdAt,
    this.updatedAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Quiz ID cannot be empty');
    }
    if (lessonId.trim().isEmpty) {
      throw ArgumentError.value(
        lessonId,
        'lessonId',
        'Lesson ID cannot be empty',
      );
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'Quiz title cannot be empty');
    }
    if (passingScore != null && passingScore! < 0) {
      throw ArgumentError.value(
        passingScore,
        'passingScore',
        'Passing score cannot be negative',
      );
    }
  }

  LearningQuiz copyWith({
    String? id,
    String? lessonId,
    String? title,
    int? passingScore,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LearningQuiz(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      title: title ?? this.title,
      passingScore: passingScore ?? this.passingScore,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LearningQuiz &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          lessonId == other.lessonId &&
          title == other.title &&
          passingScore == other.passingScore &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    lessonId,
    title,
    passingScore,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'LearningQuiz(id: $id, lessonId: $lessonId, title: $title, passingScore: $passingScore)';
}
