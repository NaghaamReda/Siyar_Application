import 'package:flutter/foundation.dart';

import 'learning_category.dart';
import 'learning_lesson.dart';
import 'learning_quiz.dart';
import 'quiz_question.dart';
import '../data/youtube_parser.dart';

/// Item in the publish-readiness checklist.
@immutable
class PublishChecklistItem {
  final String key;
  final String labelAr;
  final bool isSatisfied;
  final String? failureMessageAr;

  const PublishChecklistItem({
    required this.key,
    required this.labelAr,
    required this.isSatisfied,
    this.failureMessageAr,
  });
}

/// Structured outcome of validating a [LearningLesson] and its linked quiz for publication.
@immutable
class LessonPublishValidationResult {
  final bool canPublish;
  final List<PublishChecklistItem> checklist;
  final List<String> errorMessages;

  const LessonPublishValidationResult({
    required this.canPublish,
    required this.checklist,
    required this.errorMessages,
  });

  bool get isValid => canPublish;

  int get satisfiedCount => checklist.where((c) => c.isSatisfied).length;
  int get totalCount => checklist.length;
}

/// Centralized authoritative validator enforcing business rules for publishing educational lessons.
///
/// Current Product Publishing Invariants:
/// 1. Lesson title must exist and be non-blank.
/// 2. Category must exist and be an active educational category.
/// 3. Valid explicit age range must be set (ageMin > 0, ageMax >= ageMin).
/// 4. Valid 11-char YouTube Video ID must exist and parse successfully.
/// 5. Linked quiz must exist.
/// 6. Linked quiz must contain EXACTLY 10 multiple-choice questions.
/// 7. Every question must have non-empty prompt text.
/// 8. Every question must have EXACTLY 4 non-empty candidate choices.
/// 9. Choices within the same question must be unique (no duplicates).
/// 10. Every question must have a valid `correctChoiceIndex` within bounds (0..3).
class LessonPublishValidator {
  const LessonPublishValidator();

  static const int requiredQuestionsCount = 10;
  static const int requiredChoicesPerQuestion = 4;

  LessonPublishValidationResult validate({
    required LearningLesson lesson,
    LearningCategory? category,
    LearningQuiz? quiz,
    List<QuizQuestion>? questions,
  }) {
    final checklist = <PublishChecklistItem>[];
    final errors = <String>[];

    // 1. Title validation
    final hasTitle = lesson.title.trim().isNotEmpty;
    checklist.add(
      PublishChecklistItem(
        key: 'title',
        labelAr: 'عنوان الدرس',
        isSatisfied: hasTitle,
        failureMessageAr: hasTitle
            ? null
            : 'عنوان الدرس مطلوب ولا يمكن أن يكون فارغاً',
      ),
    );
    if (!hasTitle) errors.add('عنوان الدرس مطلوب');

    // 2. Category validation
    final hasCategory =
        lesson.categoryId.trim().isNotEmpty &&
        (category == null || category.isActive);
    checklist.add(
      PublishChecklistItem(
        key: 'category',
        labelAr: 'التصنيف التعليمي',
        isSatisfied: hasCategory,
        failureMessageAr: hasCategory
            ? null
            : 'يجب تحديد تصنيف تعليمي نشط للدرس',
      ),
    );
    if (!hasCategory) errors.add('يجب اختيار تصنيف تعليمي متاح ونشط');

    // 3. Age Range validation
    final hasAge =
        lesson.ageMin > 0 &&
        lesson.ageMax >= lesson.ageMin &&
        lesson.ageMax <= 18;
    checklist.add(
      PublishChecklistItem(
        key: 'age_range',
        labelAr: 'الفئة العمرية المناسبة',
        isSatisfied: hasAge,
        failureMessageAr: hasAge
            ? null
            : 'الفئة العمرية غير صالحة (الحد الأدنى ${lesson.ageMin}، الحد الأقصى ${lesson.ageMax})',
      ),
    );
    if (!hasAge) errors.add('الفئة العمرية غير صالحة');

    // 4. YouTube Video ID validation
    final isYouTubeValid = YouTubeParser.isValidVideoId(lesson.youtubeVideoId);
    checklist.add(
      PublishChecklistItem(
        key: 'youtube_id',
        labelAr: 'معرف فيديو يوتيوب',
        isSatisfied: isYouTubeValid,
        failureMessageAr: isYouTubeValid
            ? null
            : 'معرف فيديو يوتيوب غير صالح (يجب أن يتكون من 11 خانة معتمدة)',
      ),
    );
    if (!isYouTubeValid) errors.add('رابط يوتيوب غير صالح أو غير معتمد');

    // 5. Quiz Presence validation
    final hasQuiz = quiz != null;
    checklist.add(
      PublishChecklistItem(
        key: 'quiz_presence',
        labelAr: 'وجود اختبار مرتبط',
        isSatisfied: hasQuiz,
        failureMessageAr: hasQuiz
            ? null
            : 'يجب إنشاء اختبار تعليمي وربطه بالدرس قبل النشر',
      ),
    );
    if (!hasQuiz) errors.add('لا يوجد اختبار مرتبط بالدرس');

    // 6. Exactly 10 questions validation
    final qList = questions ?? const [];
    final hasExact10 = qList.length == requiredQuestionsCount;
    checklist.add(
      PublishChecklistItem(
        key: 'questions_count',
        labelAr: 'اكتمال الأسئلة ($requiredQuestionsCount أسئلة)',
        isSatisfied: hasExact10,
        failureMessageAr: hasExact10
            ? null
            : 'يتطلب النشر وجود $requiredQuestionsCount أسئلة بالضبط (الحالي: ${qList.length})',
      ),
    );
    if (!hasExact10) {
      errors.add(
        'عدد أسئلة الاختبار (${qList.length}) لا يطابق المطلوب ($requiredQuestionsCount أسئلة)',
      );
    }

    // 7. Questions integrity validation
    bool allQuestionsValid = true;
    for (int i = 0; i < qList.length; i++) {
      final q = qList[i];
      final qIndex = i + 1;

      // Check text
      if (q.questionText.trim().isEmpty) {
        allQuestionsValid = false;
        errors.add('نص السؤال رقم $qIndex فارغ');
      }

      // Check choices count
      if (q.choices.length != requiredChoicesPerQuestion) {
        allQuestionsValid = false;
        errors.add(
          'السؤال $qIndex يجب أن يحتوي على $requiredChoicesPerQuestion خيارات بالضبط (الحالي: ${q.choices.length})',
        );
      }

      // Check choices non-empty
      for (int c = 0; c < q.choices.length; c++) {
        if (q.choices[c].trim().isEmpty) {
          allQuestionsValid = false;
          errors.add('الخيار ${c + 1} في السؤال $qIndex فارغ');
        }
      }

      // Check duplicate choices
      final uniqueChoices = q.choices.map((c) => c.trim()).toSet();
      if (uniqueChoices.length != q.choices.length) {
        allQuestionsValid = false;
        errors.add('يوجد تكرار في خيارات السؤال رقم $qIndex');
      }

      // Check correct choice index
      if (q.correctChoiceIndex == null ||
          q.correctChoiceIndex! < 0 ||
          q.correctChoiceIndex! >= q.choices.length) {
        allQuestionsValid = false;
        errors.add('لم يتم تحديد إجابة صحيحة صالحة للسؤال رقم $qIndex');
      }
    }

    checklist.add(
      PublishChecklistItem(
        key: 'questions_quality',
        labelAr: 'صحة بنية جميع الأسئلة والخيارات',
        isSatisfied: allQuestionsValid && qList.isNotEmpty,
        failureMessageAr: allQuestionsValid && qList.isNotEmpty ? null : 'توجد أسئلة غير مكتملة أو تحتوي على أخطاء في الخيارات والإجابة الصحيحة',
      ),
    );

    final canPublish = errors.isEmpty;

    return LessonPublishValidationResult(
      canPublish: canPublish,
      checklist: checklist,
      errorMessages: errors,
    );
  }
}
