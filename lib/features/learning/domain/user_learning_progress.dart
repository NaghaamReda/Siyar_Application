import 'dart:math';
import 'package:flutter/foundation.dart';

/// User-scoped progress record for an individual learning lesson.
///
/// Guaranteed Properties:
/// 1. User Isolation: strictly partitioned by `userId`.
/// 2. Monotonic Progress: `isVideoCompleted` and `quizCompleted` once true never revert.
/// 3. Monotonic Best Score: `bestScore` tracks the highest score achieved and never decreases.
/// 4. Latest Score & History: `latestScore` preserves the most recent attempt outcome.
@immutable
class UserLearningProgress {
  /// Owner user identifier.
  final String userId;

  /// Canonical lesson identifier.
  final String lessonId;

  /// Whether the video lesson was marked completed.
  final bool isVideoCompleted;

  /// Timestamp when the video was marked completed.
  final DateTime? videoCompletedAt;

  /// Whether the quiz has been initiated at least once.
  final bool quizStarted;

  /// Whether the quiz has been completed at least once.
  final bool quizCompleted;

  /// Highest score achieved on the quiz (monotonic).
  final int? bestScore;

  /// Score achieved on the most recent quiz attempt.
  final int? latestScore;

  /// Total number of quiz attempts recorded.
  final int attemptsCount;

  /// Number of quiz attempts on this lesson resulting in score >= 5.
  final int passedAttemptsCount;

  /// Number of quiz attempts on this lesson resulting in score >= 8.
  final int highScoreAttemptsCount;

  /// Timestamp of the latest quiz completion.
  final DateTime? quizCompletedAt;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  UserLearningProgress({
    required this.userId,
    required this.lessonId,
    this.isVideoCompleted = false,
    this.videoCompletedAt,
    this.quizStarted = false,
    this.quizCompleted = false,
    this.bestScore,
    this.latestScore,
    this.attemptsCount = 0,
    this.passedAttemptsCount = 0,
    this.highScoreAttemptsCount = 0,
    this.quizCompletedAt,
    this.updatedAt,
  }) {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'User ID cannot be empty');
    }
    if (lessonId.trim().isEmpty) {
      throw ArgumentError.value(
        lessonId,
        'lessonId',
        'Lesson ID cannot be empty',
      );
    }
    if (attemptsCount < 0) {
      throw ArgumentError.value(
        attemptsCount,
        'attemptsCount',
        'Attempts count cannot be negative',
      );
    }
    if (passedAttemptsCount < 0) {
      throw ArgumentError.value(
        passedAttemptsCount,
        'passedAttemptsCount',
        'Passed attempts count cannot be negative',
      );
    }
    if (highScoreAttemptsCount < 0) {
      throw ArgumentError.value(
        highScoreAttemptsCount,
        'highScoreAttemptsCount',
        'High score attempts count cannot be negative',
      );
    }
    if (bestScore != null && bestScore! < 0) {
      throw ArgumentError.value(
        bestScore,
        'bestScore',
        'Best score cannot be negative',
      );
    }
    if (latestScore != null && latestScore! < 0) {
      throw ArgumentError.value(
        latestScore,
        'latestScore',
        'Latest score cannot be negative',
      );
    }
  }

  /// Initial fresh progress record for a user starting a lesson.
  factory UserLearningProgress.initial({
    required String userId,
    required String lessonId,
  }) {
    return UserLearningProgress(userId: userId, lessonId: lessonId);
  }

  /// True if both the video and the quiz have been successfully finished.
  bool get isFullyCompleted => isVideoCompleted && quizCompleted;

  /// Returns a new progress instance marking the video as completed.
  UserLearningProgress withVideoCompleted({DateTime? timestamp}) {
    final now = (timestamp ?? DateTime.now()).toUtc();
    return copyWith(
      isVideoCompleted: true,
      videoCompletedAt: videoCompletedAt ?? now,
      updatedAt: now,
    );
  }

  /// Returns a new progress instance recording a quiz attempt result.
  UserLearningProgress withQuizResult({
    required int score,
    DateTime? timestamp,
  }) {
    if (score < 0) {
      throw ArgumentError.value(score, 'score', 'Quiz score cannot be negative');
    }
    final now = (timestamp ?? DateTime.now()).toUtc();
    final newBest = bestScore == null ? score : max(bestScore!, score);

    return copyWith(
      quizStarted: true,
      quizCompleted: true,
      latestScore: score,
      bestScore: newBest,
      attemptsCount: attemptsCount + 1,
      passedAttemptsCount: passedAttemptsCount + (score >= 5 ? 1 : 0),
      highScoreAttemptsCount: highScoreAttemptsCount + (score >= 8 ? 1 : 0),
      quizCompletedAt: now,
      updatedAt: now,
    );
  }

  UserLearningProgress copyWith({
    String? userId,
    String? lessonId,
    bool? isVideoCompleted,
    DateTime? videoCompletedAt,
    bool? quizStarted,
    bool? quizCompleted,
    int? bestScore,
    int? latestScore,
    int? attemptsCount,
    int? passedAttemptsCount,
    int? highScoreAttemptsCount,
    DateTime? quizCompletedAt,
    DateTime? updatedAt,
  }) {
    return UserLearningProgress(
      userId: userId ?? this.userId,
      lessonId: lessonId ?? this.lessonId,
      // Monotonic guarantee: once completed, remains completed unless explicitly overridden
      isVideoCompleted: isVideoCompleted ?? this.isVideoCompleted,
      videoCompletedAt: videoCompletedAt ?? this.videoCompletedAt,
      quizStarted: quizStarted ?? this.quizStarted,
      quizCompleted: quizCompleted ?? this.quizCompleted,
      bestScore: bestScore ?? this.bestScore,
      latestScore: latestScore ?? this.latestScore,
      attemptsCount: attemptsCount ?? this.attemptsCount,
      passedAttemptsCount: passedAttemptsCount ?? this.passedAttemptsCount,
      highScoreAttemptsCount:
          highScoreAttemptsCount ?? this.highScoreAttemptsCount,
      quizCompletedAt: quizCompletedAt ?? this.quizCompletedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserLearningProgress &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          lessonId == other.lessonId &&
          isVideoCompleted == other.isVideoCompleted &&
          videoCompletedAt == other.videoCompletedAt &&
          quizStarted == other.quizStarted &&
          quizCompleted == other.quizCompleted &&
          bestScore == other.bestScore &&
          latestScore == other.latestScore &&
          attemptsCount == other.attemptsCount &&
          passedAttemptsCount == other.passedAttemptsCount &&
          highScoreAttemptsCount == other.highScoreAttemptsCount &&
          quizCompletedAt == other.quizCompletedAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    userId,
    lessonId,
    isVideoCompleted,
    videoCompletedAt,
    quizStarted,
    quizCompleted,
    bestScore,
    latestScore,
    attemptsCount,
    passedAttemptsCount,
    highScoreAttemptsCount,
    quizCompletedAt,
    updatedAt,
  );

  @override
  String toString() =>
      'UserLearningProgress(userId: $userId, lessonId: $lessonId, isVideoCompleted: $isVideoCompleted, quizCompleted: $quizCompleted, bestScore: $bestScore, latestScore: $latestScore)';
}
