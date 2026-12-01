import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/lesson_publish_validator.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';

void main() {
  group('LessonPublishValidator Invariants & Business Logic', () {
    const validator = LessonPublishValidator();

    final testCategory = LearningCategory(
      id: 'cat-quran',
      name: 'قصص القرآن',
      description: 'قصص وعبر',
      sortOrder: 1,
      isActive: true,
    );

    final validLesson = LearningLesson(
      id: 'lesson-elephant',
      title: 'قصة أصحاب الفيل',
      description: 'قصة ممتعة ومفيدة',
      categoryId: 'cat-quran',
      ageMin: 6,
      ageMax: 10,
      youtubeVideoId: 'dQw4w9WgXcQ',
      sortOrder: 1,
      isPublished: false,
      quizId: 'quiz-elephant',
    );

    final testQuiz = LearningQuiz(
      id: 'quiz-elephant',
      lessonId: 'lesson-elephant',
      title: 'اختبار قصة أصحاب الفيل',
      passingScore: 70,
    );

    List<QuizQuestion> generateQuestions(int count) {
      return List.generate(count, (i) {
        return QuizQuestion(
          id: 'q-${i + 1}',
          quizId: 'quiz-elephant',
          questionText: 'السؤال رقم ${i + 1}؟',
          choices: ['الخيار أ', 'الخيار ب', 'الخيار ج', 'الخيار د'],
          correctChoiceIndex: 0,
          explanation: 'توضيح السؤال ${i + 1}',
          sortOrder: i + 1,
        );
      });
    }

    test('1. Valid lesson with active category, quiz, and exactly 10 valid questions -> CAN PUBLISH', () {
      final questions = generateQuestions(10);
      final result = validator.validate(
        lesson: validLesson,
        category: testCategory,
        quiz: testQuiz,
        questions: questions,
      );

      expect(result.canPublish, isTrue);
      expect(result.errorMessages, isEmpty);
      expect(result.checklist.every((c) => c.isSatisfied), isTrue);
    });

    test('2. 9 questions rejected (below required 10)', () {
      final questions = generateQuestions(9);
      final result = validator.validate(
        lesson: validLesson,
        category: testCategory,
        quiz: testQuiz,
        questions: questions,
      );

      expect(result.canPublish, isFalse);
      expect(
        result.errorMessages.any((msg) => msg.contains('لا يطابق المطلوب')),
        isTrue,
      );
    });

    test('3. 11 questions rejected (exceeding required 10)', () {
      final questions = generateQuestions(11);
      final result = validator.validate(
        lesson: validLesson,
        category: testCategory,
        quiz: testQuiz,
        questions: questions,
      );

      expect(result.canPublish, isFalse);
      expect(
        result.errorMessages.any((msg) => msg.contains('لا يطابق المطلوب')),
        isTrue,
      );
    });

    test('4. Missing quiz rejected', () {
      final result = validator.validate(
        lesson: validLesson,
        category: testCategory,
        quiz: null,
        questions: null,
      );

      expect(result.canPublish, isFalse);
      expect(
        result.errorMessages.any((msg) => msg.contains('لا يوجد اختبار')),
        isTrue,
      );
    });

    test('5. Inactive category rejected', () {
      final inactiveCategory = testCategory.copyWith(isActive: false);
      final questions = generateQuestions(10);
      final result = validator.validate(
        lesson: validLesson,
        category: inactiveCategory,
        quiz: testQuiz,
        questions: questions,
      );

      expect(result.canPublish, isFalse);
      expect(
        result.errorMessages.any((msg) => msg.contains('تصنيف تعليمي متاح ونشط')),
        isTrue,
      );
    });

    test('6. Invalid YouTube ID rejected', () {
      final invalidLesson = LearningLesson(
        id: 'lesson-1',
        title: 'درس',
        categoryId: 'cat-quran',
        ageMin: 5,
        ageMax: 10,
        youtubeVideoId: 'bad_id', // Not 11 chars
      );
      final questions = generateQuestions(10);
      final result = validator.validate(
        lesson: invalidLesson,
        category: testCategory,
        quiz: testQuiz,
        questions: questions,
      );

      expect(result.canPublish, isFalse);
      expect(
        result.errorMessages.any((msg) => msg.contains('رابط يوتيوب غير صالح')),
        isTrue,
      );
    });

    test('7. Duplicate choices in a question rejected', () {
      final questions = generateQuestions(10);
      // Introduce duplicate choices into question 3
      questions[2] = QuizQuestion(
        id: 'q-3',
        quizId: 'quiz-elephant',
        questionText: 'سؤال مكرر الخيارات',
        choices: ['الخيار أ', 'الخيار ب', 'الخيار أ', 'الخيار د'], // Duplicate!
        correctChoiceIndex: 0,
        sortOrder: 3,
      );

      final result = validator.validate(
        lesson: validLesson,
        category: testCategory,
        quiz: testQuiz,
        questions: questions,
      );

      expect(result.canPublish, isFalse);
      expect(
        result.errorMessages.any((msg) => msg.contains('تكرار في خيارات السؤال رقم 3')),
        isTrue,
      );
    });

    test('8. Missing/invalid correctChoiceIndex rejected at domain and validator boundaries', () {
      expect(
        () => QuizQuestion(
          id: 'q-5',
          quizId: 'quiz-elephant',
          questionText: 'سؤال بفهرس إجابة خاطئ',
          choices: ['أ', 'ب', 'ج', 'د'],
          correctChoiceIndex: 5, // Out of bounds!
          sortOrder: 5,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('9. Question with fewer than 4 choices rejected', () {
      final questions = generateQuestions(10);
      questions[0] = QuizQuestion(
        id: 'q-1',
        quizId: 'quiz-elephant',
        questionText: 'سؤال بثلاثة خيارات فقط',
        choices: ['أ', 'ب', 'ج'], // Only 3 choices!
        correctChoiceIndex: 0,
        sortOrder: 1,
      );

      final result = validator.validate(
        lesson: validLesson,
        category: testCategory,
        quiz: testQuiz,
        questions: questions,
      );

      expect(result.canPublish, isFalse);
      expect(
        result.errorMessages.any((msg) => msg.contains('يجب أن يحتوي على 4 خيارات بالضبط')),
        isTrue,
      );
    });
  });
}
