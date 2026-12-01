import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/user_learning_progress.dart';

/// Firestore Data Transfer Object for [UserLearningProgress].
///
/// Path: `users/{uid}/learning_progress/{lessonId}`
class UserLearningProgressDto {
  const UserLearningProgressDto._();

  static Map<String, dynamic> toMap(UserLearningProgress progress) {
    return {
      'userId': progress.userId,
      'lessonId': progress.lessonId,
      'isVideoCompleted': progress.isVideoCompleted,
      if (progress.videoCompletedAt != null)
        'videoCompletedAt': Timestamp.fromDate(progress.videoCompletedAt!),
      'quizStarted': progress.quizStarted,
      'quizCompleted': progress.quizCompleted,
      if (progress.bestScore != null) 'bestScore': progress.bestScore,
      if (progress.latestScore != null) 'latestScore': progress.latestScore,
      'attemptsCount': progress.attemptsCount,
      'passedAttemptsCount': progress.passedAttemptsCount,
      'highScoreAttemptsCount': progress.highScoreAttemptsCount,
      if (progress.quizCompletedAt != null)
        'quizCompletedAt': Timestamp.fromDate(progress.quizCompletedAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static UserLearningProgress fromMap(
    Map<String, dynamic> data,
    String lessonId, {
    String? fallbackUserId,
  }) {
    final bestScore = (data['bestScore'] as num?)?.toInt();
    final quizCompleted = data['quizCompleted'] as bool? ?? false;
    final defaultPassed = quizCompleted && (bestScore ?? 0) >= 5 ? 1 : 0;
    final defaultHigh = quizCompleted && (bestScore ?? 0) >= 8 ? 1 : 0;

    return UserLearningProgress(
      userId: data['userId'] as String? ?? fallbackUserId ?? '',
      lessonId: data['lessonId'] as String? ?? lessonId,
      isVideoCompleted: data['isVideoCompleted'] as bool? ?? false,
      videoCompletedAt: _parseDateTime(data['videoCompletedAt']),
      quizStarted: data['quizStarted'] as bool? ?? false,
      quizCompleted: quizCompleted,
      bestScore: bestScore,
      latestScore: (data['latestScore'] as num?)?.toInt(),
      attemptsCount: (data['attemptsCount'] as num?)?.toInt() ?? 0,
      passedAttemptsCount:
          (data['passedAttemptsCount'] as num?)?.toInt() ?? defaultPassed,
      highScoreAttemptsCount:
          (data['highScoreAttemptsCount'] as num?)?.toInt() ?? defaultHigh,
      quizCompletedAt: _parseDateTime(data['quizCompletedAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  static UserLearningProgress fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot, {
    String? fallbackUserId,
  }) {
    return fromMap(
      snapshot.data() ?? {},
      snapshot.id,
      fallbackUserId: fallbackUserId,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }
}
