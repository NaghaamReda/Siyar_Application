import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';

void main() {
  group('LearningLesson Domain Tests', () {
    test('1. Valid construction and default fields', () {
      final lesson = LearningLesson(
        id: 'lesson-1',
        title: 'مولد النبي صلى الله عليه وسلم',
        categoryId: 'prophet-biography',
        ageMin: 6,
        ageMax: 10,
        youtubeVideoId: 'dQw4w9WgXcQ',
      );

      expect(lesson.id, 'lesson-1');
      expect(lesson.title, 'مولد النبي صلى الله عليه وسلم');
      expect(lesson.categoryId, 'prophet-biography');
      expect(lesson.ageMin, 6);
      expect(lesson.ageMax, 10);
      expect(lesson.youtubeVideoId, 'dQw4w9WgXcQ');
      expect(lesson.sortOrder, 0);
      expect(lesson.isPublished, isFalse, reason: 'New lessons default to draft');
      expect(lesson.quizId, isNull);
    });

    test('2. Equality and copyWith', () {
      final l1 = LearningLesson(
        id: 'lesson-1',
        title: 'الدرس الأول',
        categoryId: 'cat-1',
        ageMin: 5,
        ageMax: 12,
        youtubeVideoId: 'abcdefghijk',
      );
      final l2 = LearningLesson(
        id: 'lesson-1',
        title: 'الدرس الأول',
        categoryId: 'cat-1',
        ageMin: 5,
        ageMax: 12,
        youtubeVideoId: 'abcdefghijk',
      );

      expect(l1, equals(l2));

      final published = l1.copyWith(isPublished: true, quizId: 'quiz-1');
      expect(published.isPublished, isTrue);
      expect(published.quizId, 'quiz-1');
      expect(l1.isPublished, isFalse);
    });

    test('3. Validation: rejects empty id, title, categoryId, youtubeVideoId', () {
      expect(
        () => LearningLesson(
          id: '',
          title: 'عنوان',
          categoryId: 'cat',
          ageMin: 5,
          ageMax: 10,
          youtubeVideoId: 'abc12345678',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => LearningLesson(
          id: 'l-1',
          title: '',
          categoryId: 'cat',
          ageMin: 5,
          ageMax: 10,
          youtubeVideoId: 'abc12345678',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => LearningLesson(
          id: 'l-1',
          title: 'عنوان',
          categoryId: '',
          ageMin: 5,
          ageMax: 10,
          youtubeVideoId: 'abc12345678',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => LearningLesson(
          id: 'l-1',
          title: 'عنوان',
          categoryId: 'cat',
          ageMin: 5,
          ageMax: 10,
          youtubeVideoId: '',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('4. Validation: age range constraints', () {
      // ageMin <= 0 is invalid
      expect(
        () => LearningLesson(
          id: 'l-1',
          title: 'عنوان',
          categoryId: 'cat',
          ageMin: 0,
          ageMax: 10,
          youtubeVideoId: 'abc12345678',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // ageMax < ageMin is invalid
      expect(
        () => LearningLesson(
          id: 'l-1',
          title: 'عنوان',
          categoryId: 'cat',
          ageMin: 10,
          ageMax: 5,
          youtubeVideoId: 'abc12345678',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // ageMin == ageMax is valid (specific single age target)
      final specificAgeLesson = LearningLesson(
        id: 'l-1',
        title: 'عنوان',
        categoryId: 'cat',
        ageMin: 7,
        ageMax: 7,
        youtubeVideoId: 'abc12345678',
      );
      expect(specificAgeLesson.ageMin, 7);
      expect(specificAgeLesson.ageMax, 7);
    });

    test('5. Validation: duration and sortOrder cannot be negative', () {
      expect(
        () => LearningLesson(
          id: 'l-1',
          title: 'عنوان',
          categoryId: 'cat',
          ageMin: 5,
          ageMax: 10,
          youtubeVideoId: 'abc12345678',
          sortOrder: -1,
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => LearningLesson(
          id: 'l-1',
          title: 'عنوان',
          categoryId: 'cat',
          ageMin: 5,
          ageMax: 10,
          youtubeVideoId: 'abc12345678',
          durationSeconds: -5,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
