import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';

void main() {
  group('QuizQuestion Domain Tests', () {
    test('1. Valid construction and field access', () {
      final question = QuizQuestion(
        id: 'q-1',
        quizId: 'quiz-1',
        questionText: 'ما هي أول سورة في المصحف الشريف؟',
        choices: const ['البقرة', 'الفاتحة', 'الناس'],
        correctChoiceIndex: 1,
        explanation:
            'سورة الفاتحة هي فاتحة الكتاب وأول سورة في ترتيب المصحف الشريف.',
        sortOrder: 1,
      );

      expect(question.id, 'q-1');
      expect(question.quizId, 'quiz-1');
      expect(question.questionText, 'ما هي أول سورة في المصحف الشريف؟');
      expect(question.choices.length, 3);
      expect(question.correctChoiceIndex, 1);
      expect(question.correctChoiceText, 'الفاتحة');
      expect(question.explanation, contains('فاتحة الكتاب'));
      expect(question.sortOrder, 1);
    });

    test('2. Equality and copyWith', () {
      final q1 = QuizQuestion(
        id: 'q-1',
        quizId: 'quiz-1',
        questionText: 'السؤال',
        choices: const ['أ', 'ب'],
        correctChoiceIndex: 0,
      );
      final q2 = QuizQuestion(
        id: 'q-1',
        quizId: 'quiz-1',
        questionText: 'السؤال',
        choices: const ['أ', 'ب'],
        correctChoiceIndex: 0,
      );

      expect(q1, equals(q2));

      final updated = q1.copyWith(correctChoiceIndex: 1);
      expect(updated.correctChoiceIndex, 1);
      expect(q1.correctChoiceIndex, 0);
    });

    test('3. Validation: rejects empty id, quizId, or questionText', () {
      expect(
        () => QuizQuestion(
          id: '',
          quizId: 'quiz-1',
          questionText: 'سؤال',
          choices: const ['1', '2'],
          correctChoiceIndex: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => QuizQuestion(
          id: 'q-1',
          quizId: '',
          questionText: 'سؤال',
          choices: const ['1', '2'],
          correctChoiceIndex: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => QuizQuestion(
          id: 'q-1',
          quizId: 'quiz-1',
          questionText: '   ',
          choices: const ['1', '2'],
          correctChoiceIndex: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('4. Validation: choices count constraints', () {
      // Less than 2 choices is invalid
      expect(
        () => QuizQuestion(
          id: 'q-1',
          quizId: 'quiz-1',
          questionText: 'سؤال',
          choices: const ['خيار وحيد'],
          correctChoiceIndex: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Empty choice string is invalid
      expect(
        () => QuizQuestion(
          id: 'q-1',
          quizId: 'quiz-1',
          questionText: 'سؤال',
          choices: const ['خيار 1', '   '],
          correctChoiceIndex: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('5. Validation: correctChoiceIndex bounds checking', () {
      // Negative index
      expect(
        () => QuizQuestion(
          id: 'q-1',
          quizId: 'quiz-1',
          questionText: 'سؤال',
          choices: const ['خيار 1', 'خيار 2'],
          correctChoiceIndex: -1,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Index out of range
      expect(
        () => QuizQuestion(
          id: 'q-1',
          quizId: 'quiz-1',
          questionText: 'سؤال',
          choices: const ['خيار 1', 'خيار 2'],
          correctChoiceIndex: 2,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('6. Validation: sortOrder cannot be negative', () {
      expect(
        () => QuizQuestion(
          id: 'q-1',
          quizId: 'quiz-1',
          questionText: 'سؤال',
          choices: const ['خيار 1', 'خيار 2'],
          correctChoiceIndex: 0,
          sortOrder: -1,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test(
      '7. Public entity allows null correctChoiceIndex to protect answer keys',
      () {
        final publicQuestion = QuizQuestion(
          id: 'q-public',
          quizId: 'quiz-1',
          questionText: 'سؤال موجه للجمهور',
          choices: const ['خيار أ', 'خيار ب', 'خيار ج'],
        );

        expect(publicQuestion.correctChoiceIndex, isNull);
        expect(publicQuestion.correctChoiceText, isNull);
      },
    );
  });
}
