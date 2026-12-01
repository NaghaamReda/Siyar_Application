import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';

void main() {
  group('UserLearningProgress Domain Tests', () {
    test('1. Initial fresh state creation', () {
      final p = UserLearningProgress.initial(
        userId: 'user-123',
        lessonId: 'lesson-456',
      );

      expect(p.userId, 'user-123');
      expect(p.lessonId, 'lesson-456');
      expect(p.isVideoCompleted, isFalse);
      expect(p.videoCompletedAt, isNull);
      expect(p.quizStarted, isFalse);
      expect(p.quizCompleted, isFalse);
      expect(p.bestScore, isNull);
      expect(p.latestScore, isNull);
      expect(p.attemptsCount, 0);
      expect(p.isFullyCompleted, isFalse);
    });

    test('2. Video completion mutation and timestamp recording', () {
      final initial = UserLearningProgress.initial(
        userId: 'user-123',
        lessonId: 'lesson-456',
      );
      final fixedTime = DateTime.utc(2026, 9, 29, 12, 0, 0);

      final completed = initial.withVideoCompleted(timestamp: fixedTime);
      expect(completed.isVideoCompleted, isTrue);
      expect(completed.videoCompletedAt, fixedTime);
      expect(completed.updatedAt, fixedTime);
      expect(completed.quizCompleted, isFalse);
      expect(completed.isFullyCompleted, isFalse);

      // Repeated video completion preserves original completion timestamp
      final laterTime = DateTime.utc(2026, 9, 29, 14, 0, 0);
      final repeated = completed.withVideoCompleted(timestamp: laterTime);
      expect(repeated.isVideoCompleted, isTrue);
      expect(repeated.videoCompletedAt, fixedTime, reason: 'Original videoCompletedAt must be preserved');
      expect(repeated.updatedAt, laterTime);
    });

    test('3. Quiz result recording: monotonic bestScore, latestScore, and attempts', () {
      final p0 = UserLearningProgress.initial(
        userId: 'user-123',
        lessonId: 'lesson-456',
      );

      // Attempt 1: score 7/10
      final t1 = DateTime.utc(2026, 9, 29, 10, 0, 0);
      final p1 = p0.withQuizResult(score: 7, timestamp: t1);
      expect(p1.quizStarted, isTrue);
      expect(p1.quizCompleted, isTrue);
      expect(p1.latestScore, 7);
      expect(p1.bestScore, 7);
      expect(p1.attemptsCount, 1);
      expect(p1.quizCompletedAt, t1);

      // Attempt 2: score 10/10 (improvement)
      final t2 = DateTime.utc(2026, 9, 29, 11, 0, 0);
      final p2 = p1.withQuizResult(score: 10, timestamp: t2);
      expect(p2.latestScore, 10);
      expect(p2.bestScore, 10);
      expect(p2.attemptsCount, 2);
      expect(p2.quizCompletedAt, t2);

      // Attempt 3: score 8/10 (lower score -> bestScore must remain 10!)
      final t3 = DateTime.utc(2026, 9, 29, 12, 0, 0);
      final p3 = p2.withQuizResult(score: 8, timestamp: t3);
      expect(p3.latestScore, 8, reason: 'latestScore reflects most recent attempt');
      expect(p3.bestScore, 10, reason: 'bestScore must NEVER decrease (monotonic guarantee)');
      expect(p3.attemptsCount, 3);
    });

    test('4. Full completion requires both video and quiz completion', () {
      var p = UserLearningProgress.initial(
        userId: 'user-1',
        lessonId: 'lesson-1',
      );
      expect(p.isFullyCompleted, isFalse);

      p = p.withVideoCompleted();
      expect(p.isVideoCompleted, isTrue);
      expect(p.isFullyCompleted, isFalse);

      p = p.withQuizResult(score: 9);
      expect(p.quizCompleted, isTrue);
      expect(p.isFullyCompleted, isTrue);
    });

    test('5. Validation: rejects empty userId, lessonId, or negative numbers', () {
      expect(
        () => UserLearningProgress(userId: '', lessonId: 'l-1'),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => UserLearningProgress(userId: 'u-1', lessonId: ''),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => UserLearningProgress(userId: 'u-1', lessonId: 'l-1', attemptsCount: -1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => UserLearningProgress(userId: 'u-1', lessonId: 'l-1', bestScore: -5),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => UserLearningProgress(userId: 'u-1', lessonId: 'l-1', latestScore: -1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => UserLearningProgress.initial(userId: 'u', lessonId: 'l').withQuizResult(score: -1),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
