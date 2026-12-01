import 'package:isar/isar.dart';

import '../../domain/user_learning_progress.dart';

part 'isar_user_learning_progress.g.dart';

/// Local offline persistence schema for user learning progress.
///
/// Query patterns:
/// - (uid, lessonId) unique lookup
/// - All progress for a specific user (`uid == uid`)
/// - Completed lessons for a specific user (`uid == uid && isVideoCompleted == true && isQuizCompleted == true`)
@Collection()
class IsarUserLearningProgress {
  Id id = Isar.autoIncrement;

  /// User owner UID, with composite index on lessonId ensuring uniqueness per user.
  @Index(composite: [CompositeIndex('lessonId')], unique: true)
  late String uid;

  late String lessonId;

  @Index()
  late bool isVideoCompleted;

  DateTime? videoCompletedAt;

  late bool quizStarted;

  @Index()
  late bool isQuizCompleted;

  int? bestScore;
  int? latestScore;
  late int attemptsCount;

  DateTime? quizCompletedAt;

  @Index()
  DateTime? updatedAt;
}

/// Mapper between [IsarUserLearningProgress] and domain [UserLearningProgress].
class IsarUserLearningProgressMapper {
  const IsarUserLearningProgressMapper._();

  static IsarUserLearningProgress toIsar(String uid, UserLearningProgress p) {
    return IsarUserLearningProgress()
      ..uid = uid
      ..lessonId = p.lessonId
      ..isVideoCompleted = p.isVideoCompleted
      ..videoCompletedAt = p.videoCompletedAt
      ..quizStarted = p.quizStarted
      ..isQuizCompleted = p.quizCompleted
      ..bestScore = p.bestScore
      ..latestScore = p.latestScore
      ..attemptsCount = p.attemptsCount
      ..quizCompletedAt = p.quizCompletedAt
      ..updatedAt = p.updatedAt;
  }

  static UserLearningProgress toDomain(IsarUserLearningProgress p) {
    final best = p.bestScore;
    final isDone = p.isQuizCompleted;
    return UserLearningProgress(
      userId: p.uid,
      lessonId: p.lessonId,
      isVideoCompleted: p.isVideoCompleted,
      videoCompletedAt: p.videoCompletedAt,
      quizStarted: p.quizStarted,
      quizCompleted: isDone,
      bestScore: best,
      latestScore: p.latestScore,
      attemptsCount: p.attemptsCount,
      passedAttemptsCount: isDone && (best ?? 0) >= 5 ? 1 : 0,
      highScoreAttemptsCount: isDone && (best ?? 0) >= 8 ? 1 : 0,
      quizCompletedAt: p.quizCompletedAt,
      updatedAt: p.updatedAt,
    );
  }
}
