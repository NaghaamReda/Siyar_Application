import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';

void main() {
  group('LearningQuiz Domain Tests', () {
    test('1. Valid construction and field access', () {
      final quiz = LearningQuiz(
        id: 'quiz-surah-fatiha',
        lessonId: 'lesson-surah-fatiha',
        title: 'اختبار فهم سورة الفاتحة',
        passingScore: 8,
      );

      expect(quiz.id, 'quiz-surah-fatiha');
      expect(quiz.lessonId, 'lesson-surah-fatiha');
      expect(quiz.title, 'اختبار فهم سورة الفاتحة');
      expect(quiz.passingScore, 8);
    });

    test('2. Equality and copyWith', () {
      final q1 = LearningQuiz(
        id: 'q-1',
        lessonId: 'l-1',
        title: 'اختبار تجريبي',
      );
      final q2 = LearningQuiz(
        id: 'q-1',
        lessonId: 'l-1',
        title: 'اختبار تجريبي',
      );

      expect(q1, equals(q2));

      final updated = q1.copyWith(passingScore: 7);
      expect(updated.passingScore, 7);
      expect(q1.passingScore, isNull);
    });

    test('3. Validation: rejects empty id, lessonId, or title', () {
      expect(
        () => LearningQuiz(id: '', lessonId: 'l-1', title: 'عنوان'),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => LearningQuiz(id: 'q-1', lessonId: '', title: 'عنوان'),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => LearningQuiz(id: 'q-1', lessonId: 'l-1', title: ''),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('4. Validation: passingScore cannot be negative', () {
      expect(
        () => LearningQuiz(
          id: 'q-1',
          lessonId: 'l-1',
          title: 'عنوان',
          passingScore: -1,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
