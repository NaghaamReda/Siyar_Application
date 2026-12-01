import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/local_learning_progress_repository.dart';

void main() {
  group('LocalLearningProgressRepository Tests', () {
    late LocalLearningProgressRepository repository;

    setUp(() {
      repository = LocalLearningProgressRepository();
    });

    tearDown(() {
      repository.dispose();
    });

    test('1. Initial read returns null for unknown user or lesson', () async {
      final progress = await repository.getProgress('user-1', 'lesson-1');
      expect(progress, isNull);

      final all = await repository.getAllProgress('user-1');
      expect(all, isEmpty);
    });

    test('2. User isolation: data partitioned strictly by userId', () async {
      await repository.markVideoCompleted('user-1', 'lesson-1');
      await repository.recordQuizResult('user-2', 'lesson-1', score: 9);

      final p1 = await repository.getProgress('user-1', 'lesson-1');
      final p2 = await repository.getProgress('user-2', 'lesson-1');

      expect(p1, isNotNull);
      expect(p1!.userId, 'user-1');
      expect(p1.isVideoCompleted, isTrue);
      expect(p1.quizCompleted, isFalse);

      expect(p2, isNotNull);
      expect(p2!.userId, 'user-2');
      expect(p2.isVideoCompleted, isFalse);
      expect(p2.quizCompleted, isTrue);
      expect(p2.bestScore, 9);
    });

    test('3. Monotonic video completion and quiz score accumulation', () async {
      // Step A: Mark video completed
      await repository.markVideoCompleted('child-1', 'lesson-quran-1');
      var p = await repository.getProgress('child-1', 'lesson-quran-1');
      expect(p!.isVideoCompleted, isTrue);
      expect(p.quizCompleted, isFalse);
      expect(p.isFullyCompleted, isFalse);

      // Step B: First quiz attempt - score 6
      await repository.recordQuizResult('child-1', 'lesson-quran-1', score: 6);
      p = await repository.getProgress('child-1', 'lesson-quran-1');
      expect(p!.isVideoCompleted, isTrue, reason: 'Video completion must not revert');
      expect(p.quizCompleted, isTrue);
      expect(p.latestScore, 6);
      expect(p.bestScore, 6);
      expect(p.attemptsCount, 1);
      expect(p.isFullyCompleted, isTrue);

      // Step C: Second attempt with higher score 10
      await repository.recordQuizResult('child-1', 'lesson-quran-1', score: 10);
      p = await repository.getProgress('child-1', 'lesson-quran-1');
      expect(p!.latestScore, 10);
      expect(p.bestScore, 10);
      expect(p.attemptsCount, 2);

      // Step D: Third attempt with lower score 8 (bestScore must stay 10)
      await repository.recordQuizResult('child-1', 'lesson-quran-1', score: 8);
      p = await repository.getProgress('child-1', 'lesson-quran-1');
      expect(p!.latestScore, 8);
      expect(p.bestScore, 10, reason: 'bestScore must remain 10');
      expect(p.attemptsCount, 3);
    });

    test('4. getCompletedProgress filters strictly for fully completed lessons', () async {
      // Lesson 1: video only
      await repository.markVideoCompleted('user-1', 'l-1');

      // Lesson 2: quiz only
      await repository.recordQuizResult('user-1', 'l-2', score: 10);

      // Lesson 3: video + quiz
      await repository.markVideoCompleted('user-1', 'l-3');
      await repository.recordQuizResult('user-1', 'l-3', score: 8);

      final completed = await repository.getCompletedProgress('user-1');
      expect(completed.length, 1);
      expect(completed.first.lessonId, 'l-3');
    });

    test('5. Reactive streams: watchProgress emits on mutation', () async {
      final stream = repository.watchProgress('user-stream', 'lesson-stream');
      final emissions = <dynamic>[];

      final subscription = stream.listen((p) {
        emissions.add(p);
      });

      // Allow initial yield
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(emissions.length, 1);
      expect(emissions.last, isNull);

      // Mutation 1: video completed
      await repository.markVideoCompleted('user-stream', 'lesson-stream');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(emissions.length, 2);
      expect(emissions.last?.isVideoCompleted, isTrue);

      // Mutation 2: quiz result
      await repository.recordQuizResult(
        'user-stream',
        'lesson-stream',
        score: 10,
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(emissions.length, 3);
      expect(emissions.last?.bestScore, 10);

      await subscription.cancel();
    });

    test('6. Reactive streams: watchAllProgress emits list updates', () async {
      final stream = repository.watchAllProgress('user-all');
      final emissions = <int>[];

      final sub = stream.listen((list) {
        emissions.add(list.length);
      });

      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(emissions.last, 0);

      await repository.markVideoCompleted('user-all', 'lesson-A');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(emissions.last, 1);

      await repository.markVideoCompleted('user-all', 'lesson-B');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(emissions.last, 2);

      await sub.cancel();
    });
  });
}
