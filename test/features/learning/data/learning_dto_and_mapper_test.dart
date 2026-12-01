import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/learning_category_dto.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/learning_lesson_dto.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/learning_quiz_dto.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/quiz_question_dto.dart';
import 'package:siyar_al_sahaba/features/learning/data/firestore/user_learning_progress_dto.dart';
import 'package:siyar_al_sahaba/features/learning/data/isar/isar_user_learning_progress.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';
import 'package:siyar_al_sahaba/features/learning/domain/user_learning_progress.dart';

void main() {
  group('Learning DTOs & Mappers Tests', () {
    test('1. LearningCategoryDto roundtrip', () {
      final category = LearningCategory(
        id: 'quran-stories',
        name: 'قصص القرآن',
        description: 'قصص وعبر للأطفال',
        sortOrder: 1,
        isActive: true,
        createdAt: DateTime.utc(2026, 9, 29, 10, 0, 0),
        updatedAt: DateTime.utc(2026, 9, 29, 11, 0, 0),
      );

      final map = LearningCategoryDto.toMap(category);
      expect(map['id'], 'quran-stories');
      expect(map['name'], 'قصص القرآن');
      expect(map['description'], 'قصص وعبر للأطفال');
      expect(map['sortOrder'], 1);
      expect(map['isActive'], isTrue);
      expect(map['createdAt'], isA<Timestamp>());

      final restored = LearningCategoryDto.fromMap(map, 'quran-stories');
      expect(restored.id, category.id);
      expect(restored.name, category.name);
      expect(restored.description, category.description);
      expect(restored.sortOrder, category.sortOrder);
      expect(restored.isActive, category.isActive);
      expect(restored.createdAt, category.createdAt);
    });

    test('2. LearningLessonDto roundtrip', () {
      final lesson = LearningLesson(
        id: 'lesson-1',
        title: 'مولد الهدى',
        description: 'قصة مولد النبي',
        categoryId: 'prophet-biography',
        ageMin: 5,
        ageMax: 10,
        youtubeVideoId: 'dQw4w9WgXcQ',
        youtubeUrl: 'https://youtu.be/dQw4w9WgXcQ',
        thumbnailUrl: 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
        durationSeconds: 420,
        sortOrder: 2,
        isPublished: true,
        quizId: 'quiz-1',
        createdAt: DateTime.utc(2026, 9, 29, 10, 0, 0),
        updatedAt: DateTime.utc(2026, 9, 29, 11, 0, 0),
      );

      final map = LearningLessonDto.toMap(lesson);
      expect(map['id'], 'lesson-1');
      expect(map['title'], 'مولد الهدى');
      expect(map['categoryId'], 'prophet-biography');
      expect(map['ageMin'], 5);
      expect(map['ageMax'], 10);
      expect(map['youtubeVideoId'], 'dQw4w9WgXcQ');
      expect(map['isPublished'], isTrue);
      expect(map['quizId'], 'quiz-1');

      final restored = LearningLessonDto.fromMap(map, 'lesson-1');
      expect(restored.id, lesson.id);
      expect(restored.title, lesson.title);
      expect(restored.description, lesson.description);
      expect(restored.categoryId, lesson.categoryId);
      expect(restored.ageMin, lesson.ageMin);
      expect(restored.ageMax, lesson.ageMax);
      expect(restored.youtubeVideoId, lesson.youtubeVideoId);
      expect(restored.isPublished, lesson.isPublished);
      expect(restored.quizId, lesson.quizId);
    });

    test('3. LearningQuizDto roundtrip', () {
      final quiz = LearningQuiz(
        id: 'quiz-1',
        lessonId: 'lesson-1',
        title: 'اختبار الدرس الأول',
        passingScore: 8,
        createdAt: DateTime.utc(2026, 9, 29, 10, 0, 0),
        updatedAt: DateTime.utc(2026, 9, 29, 11, 0, 0),
      );

      final map = LearningQuizDto.toMap(quiz);
      expect(map['id'], 'quiz-1');
      expect(map['lessonId'], 'lesson-1');
      expect(map['title'], 'اختبار الدرس الأول');
      expect(map['passingScore'], 8);

      final restored = LearningQuizDto.fromMap(map, 'quiz-1');
      expect(restored.id, quiz.id);
      expect(restored.lessonId, quiz.lessonId);
      expect(restored.title, quiz.title);
      expect(restored.passingScore, quiz.passingScore);
    });

    test(
      '4. QuizQuestionDto serialization strictly omits correctChoiceIndex',
      () {
        final question = QuizQuestion(
          id: 'q-1',
          quizId: 'quiz-1',
          questionText: 'أين ولد النبي صلى الله عليه وسلم؟',
          choices: const ['مكة المكرمة', 'المدينة المنورة', 'الطائف'],
          correctChoiceIndex: 0,
          explanation:
              'ولد النبي صلى الله عليه وسلم في مكة المكرمة في عام الفيل.',
          sortOrder: 1,
        );

        final map = QuizQuestionDto.toMap(question);
        expect(map['id'], 'q-1');
        expect(map['quizId'], 'quiz-1');
        expect(map['questionText'], contains('أين ولد'));
        expect(
          map['choices'],
          equals(['مكة المكرمة', 'المدينة المنورة', 'الطائف']),
        );
        // CRITICAL SECURITY ASSERTION: correctChoiceIndex MUST NOT be present in public map
        expect(map.containsKey('correctChoiceIndex'), false);
        expect(map['correctChoiceIndex'], isNull);
        expect(map['explanation'], contains('عام الفيل'));
        expect(map['sortOrder'], 1);

        // Deserializing public map produces entity with null correctChoiceIndex
        final publicRestored = QuizQuestionDto.fromMap(map, 'q-1');
        expect(publicRestored.id, question.id);
        expect(publicRestored.questionText, question.questionText);
        expect(publicRestored.choices, question.choices);
        expect(publicRestored.correctChoiceIndex, isNull);
        expect(publicRestored.correctChoiceText, isNull);
        expect(publicRestored.explanation, question.explanation);

        // Deserializing admin map with correctChoiceIndex preserves answer
        final adminMap = Map<String, dynamic>.from(map);
        adminMap['correctChoiceIndex'] = 0;
        final adminRestored = QuizQuestionDto.fromMap(adminMap, 'q-1');
        expect(adminRestored.correctChoiceIndex, 0);
        expect(adminRestored.correctChoiceText, 'مكة المكرمة');
      },
    );

    test('5. UserLearningProgressDto roundtrip', () {
      final progress = UserLearningProgress(
        userId: 'u-1',
        lessonId: 'l-1',
        isVideoCompleted: true,
        videoCompletedAt: DateTime.utc(2026, 9, 29, 10, 0, 0),
        quizStarted: true,
        quizCompleted: true,
        bestScore: 10,
        latestScore: 9,
        attemptsCount: 2,
        quizCompletedAt: DateTime.utc(2026, 9, 29, 11, 0, 0),
        updatedAt: DateTime.utc(2026, 9, 29, 11, 0, 0),
      );

      final map = UserLearningProgressDto.toMap(progress);
      expect(map['userId'], 'u-1');
      expect(map['lessonId'], 'l-1');
      expect(map['isVideoCompleted'], isTrue);
      expect(map['quizCompleted'], isTrue);
      expect(map['bestScore'], 10);
      expect(map['latestScore'], 9);
      expect(map['attemptsCount'], 2);

      final restored = UserLearningProgressDto.fromMap(map, 'l-1');
      expect(restored.userId, progress.userId);
      expect(restored.lessonId, progress.lessonId);
      expect(restored.isVideoCompleted, isTrue);
      expect(restored.quizCompleted, isTrue);
      expect(restored.bestScore, 10);
      expect(restored.latestScore, 9);
      expect(restored.attemptsCount, 2);
    });

    test('6. IsarUserLearningProgressMapper roundtrip', () {
      final progress = UserLearningProgress(
        userId: 'uid-test',
        lessonId: 'lesson-test',
        isVideoCompleted: true,
        videoCompletedAt: DateTime.utc(2026, 9, 29, 10, 0, 0),
        quizStarted: true,
        quizCompleted: true,
        bestScore: 9,
        latestScore: 9,
        attemptsCount: 1,
        quizCompletedAt: DateTime.utc(2026, 9, 29, 10, 30, 0),
        updatedAt: DateTime.utc(2026, 9, 29, 10, 30, 0),
      );

      final isarEntity = IsarUserLearningProgressMapper.toIsar(
        'uid-test',
        progress,
      );
      expect(isarEntity.uid, 'uid-test');
      expect(isarEntity.lessonId, 'lesson-test');
      expect(isarEntity.isVideoCompleted, isTrue);
      expect(isarEntity.isQuizCompleted, isTrue);
      expect(isarEntity.bestScore, 9);
      expect(isarEntity.latestScore, 9);
      expect(isarEntity.attemptsCount, 1);

      final domain = IsarUserLearningProgressMapper.toDomain(isarEntity);
      expect(domain.userId, progress.userId);
      expect(domain.lessonId, progress.lessonId);
      expect(domain.isVideoCompleted, progress.isVideoCompleted);
      expect(domain.quizCompleted, progress.quizCompleted);
      expect(domain.bestScore, progress.bestScore);
      expect(domain.latestScore, progress.latestScore);
      expect(domain.attemptsCount, progress.attemptsCount);
      expect(domain.isFullyCompleted, isTrue);
    });
  });
}
