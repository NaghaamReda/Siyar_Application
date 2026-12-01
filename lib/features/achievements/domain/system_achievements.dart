import 'achievement.dart';
import 'achievement_condition.dart';

/// Authoritative canonical catalog of system achievements for Siyar Al-Sahaba.
///
/// Every achievement is computable strictly and deterministically from existing
/// progress data: completed stories, category assignments, bookmarks, and learning metrics.
class SystemAchievements {
  const SystemAchievements._();

  static const Achievement firstStory = Achievement(
    id: 'first_story',
    titleAr: 'الخطوة الأولى',
    descriptionAr: 'إتمام قراءة أول سيرة كاملة لأحد الصحابة.',
    badgeIcon: 'first_story',
    targetValue: 1,
    sortOrder: 1,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCompletedStories,
      op: AchievementCondition.opGte,
      targetValue: 1,
      filter: 'all',
    ),
  );

  static const Achievement stories5 = Achievement(
    id: 'stories_5',
    titleAr: 'طالب الأثر',
    descriptionAr: 'إتمام قراءة ٥ سير كاملة من سير الصحابة.',
    badgeIcon: 'stories_5',
    targetValue: 5,
    sortOrder: 2,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCompletedStories,
      op: AchievementCondition.opGte,
      targetValue: 5,
      filter: 'all',
    ),
  );

  static const Achievement stories10 = Achievement(
    id: 'stories_10',
    titleAr: 'روضة الصالحين',
    descriptionAr: 'إتمام قراءة ١٠ سير كاملة من سير الصحابة.',
    badgeIcon: 'stories_10',
    targetValue: 10,
    sortOrder: 3,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCompletedStories,
      op: AchievementCondition.opGte,
      targetValue: 10,
      filter: 'all',
    ),
  );

  static const Achievement stories25 = Achievement(
    id: 'stories_25',
    titleAr: 'منهل السير',
    descriptionAr: 'إتمام قراءة ٢٥ سيرة كاملة من سير الصحابة.',
    badgeIcon: 'stories_25',
    targetValue: 25,
    sortOrder: 4,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCompletedStories,
      op: AchievementCondition.opGte,
      targetValue: 25,
      filter: 'all',
    ),
  );

  static const Achievement stories50 = Achievement(
    id: 'stories_50',
    titleAr: 'حافظ العهد',
    descriptionAr: 'إتمام قراءة ٥٠ سيرة كاملة من سير الصحابة.',
    badgeIcon: 'stories_50',
    targetValue: 50,
    sortOrder: 5,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCompletedStories,
      op: AchievementCondition.opGte,
      targetValue: 50,
      filter: 'all',
    ),
  );

  static const Achievement allStories = Achievement(
    id: 'all_stories',
    titleAr: 'جامع السير',
    descriptionAr: 'إتمام قراءة جميع سير الصحابة الـ ١٢٧ كاملة.',
    badgeIcon: 'all_stories',
    targetValue: 127,
    sortOrder: 6,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCompletedStories,
      op: AchievementCondition.opGte,
      targetValue: 127,
      filter: 'all',
    ),
  );

  static const Achievement kholafaComplete = Achievement(
    id: 'kholafa_complete',
    titleAr: 'خلفاء الهدى',
    descriptionAr:
        'إتمام قراءة سير الخلفاء الراشدين الأربعة رضي الله عنهم كاملة.',
    badgeIcon: 'kholafa_complete',
    targetValue: 4,
    sortOrder: 7,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCategoryCompletion,
      op: AchievementCondition.opGte,
      targetValue: 4,
      filter: 'kholafa',
    ),
  );

  static const Achievement categoryExplorer = Achievement(
    id: 'category_explorer',
    titleAr: 'مستكشف الأبواب',
    descriptionAr:
        'إتمام قراءة سيرة واحدة على الأقل من كل باب من الأبواب الستة.',
    badgeIcon: 'category_explorer',
    targetValue: 6,
    sortOrder: 8,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCategoryExplorer,
      op: AchievementCondition.opGte,
      targetValue: 6,
    ),
  );

  static const Achievement sahabiyatReader = Achievement(
    id: 'sahabiyat_reader',
    titleAr: 'أمهات المؤمنين والصحابيات',
    descriptionAr: 'إتمام قراءة ٥ سير من باب النساء.',
    badgeIcon: 'sahabiyat_reader',
    targetValue: 5,
    sortOrder: 9,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCategoryCompletion,
      op: AchievementCondition.opGte,
      targetValue: 5,
      filter: 'nisaa',
    ),
  );

  static const Achievement ansarReader = Achievement(
    id: 'ansar_reader',
    titleAr: 'أنصار الله ورسوله',
    descriptionAr: 'إتمام قراءة ٥ سير من باب الأنصار.',
    badgeIcon: 'ansar_reader',
    targetValue: 5,
    sortOrder: 10,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCategoryCompletion,
      op: AchievementCondition.opGte,
      targetValue: 5,
      filter: 'ansar',
    ),
  );

  static const Achievement muhajirReader = Achievement(
    id: 'muhajir_reader',
    titleAr: 'السابقون الأولون',
    descriptionAr: 'إتمام قراءة ٥ سير من باب المهاجرين.',
    badgeIcon: 'muhajir_reader',
    targetValue: 5,
    sortOrder: 11,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCategoryCompletion,
      op: AchievementCondition.opGte,
      targetValue: 5,
      filter: 'muhajir',
    ),
  );

  static const Achievement qadahReader = Achievement(
    id: 'qadah_reader',
    titleAr: 'فرسان الإسلام',
    descriptionAr: 'إتمام قراءة ٥ سير من باب القادة والفرسان.',
    badgeIcon: 'qadah_reader',
    targetValue: 5,
    sortOrder: 12,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCategoryCompletion,
      op: AchievementCondition.opGte,
      targetValue: 5,
      filter: 'qadah',
    ),
  );

  static const Achievement ulamaReader = Achievement(
    id: 'ulama_reader',
    titleAr: 'فقهاء الأمة',
    descriptionAr: 'إتمام قراءة ٥ سير من باب العلماء والحفاظ.',
    badgeIcon: 'ulama_reader',
    targetValue: 5,
    sortOrder: 13,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricCategoryCompletion,
      op: AchievementCondition.opGte,
      targetValue: 5,
      filter: 'ulama',
    ),
  );

  static const Achievement firstBookmark = Achievement(
    id: 'first_bookmark',
    titleAr: 'شغف الحفظ',
    descriptionAr: 'حفظ أول سيرة في قائمة المحفوظات للرجوع إليها.',
    badgeIcon: 'first_bookmark',
    targetValue: 1,
    sortOrder: 14,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainGeneral,
      metric: AchievementCondition.metricBookmarkedStories,
      op: AchievementCondition.opGte,
      targetValue: 1,
    ),
  );

  // ==================== Children's Learning Achievements (إنجازات التعلم) ====================

  static const Achievement learningLessonFirst = Achievement(
    id: 'learning_lesson_first',
    titleAr: 'أول خطوة',
    descriptionAr: 'أكمل أول درس من دروس تعلم الأطفال',
    badgeIcon: 'learning_lesson_first',
    targetValue: 1,
    sortOrder: 15,
    group: Achievement.groupLearning,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainLearning,
      metric: AchievementCondition.metricCompletedLessons,
      op: AchievementCondition.opGte,
      targetValue: 1,
      filter: 'all',
    ),
  );

  static const Achievement learningLessons3 = Achievement(
    id: 'learning_lessons_3',
    titleAr: 'متعلم صغير',
    descriptionAr: 'أكمل 3 دروس من دروس تعلم الأطفال',
    badgeIcon: 'learning_lessons_3',
    targetValue: 3,
    sortOrder: 16,
    group: Achievement.groupLearning,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainLearning,
      metric: AchievementCondition.metricCompletedLessons,
      op: AchievementCondition.opGte,
      targetValue: 3,
      filter: 'all',
    ),
  );

  static const Achievement learningLessons5 = Achievement(
    id: 'learning_lessons_5',
    titleAr: 'محب العلم',
    descriptionAr: 'أكمل 5 دروس من دروس تعلم الأطفال',
    badgeIcon: 'learning_lessons_5',
    targetValue: 5,
    sortOrder: 17,
    group: Achievement.groupLearning,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainLearning,
      metric: AchievementCondition.metricCompletedLessons,
      op: AchievementCondition.opGte,
      targetValue: 5,
      filter: 'all',
    ),
  );

  static const Achievement learningLessons10 = Achievement(
    id: 'learning_lessons_10',
    titleAr: 'نجم التعلم',
    descriptionAr: 'أكمل 10 دروس من دروس تعلم الأطفال',
    badgeIcon: 'learning_lessons_10',
    targetValue: 10,
    sortOrder: 18,
    group: Achievement.groupLearning,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainLearning,
      metric: AchievementCondition.metricCompletedLessons,
      op: AchievementCondition.opGte,
      targetValue: 10,
      filter: 'all',
    ),
  );

  static const Achievement learningQuizzesPassed5 = Achievement(
    id: 'learning_quizzes_passed_5',
    titleAr: 'بطل الاختبارات',
    descriptionAr: 'اجتز 5 اختبارات في دروس تعلم الأطفال',
    badgeIcon: 'learning_quizzes_passed_5',
    targetValue: 5,
    sortOrder: 19,
    group: Achievement.groupLearning,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainLearning,
      metric: AchievementCondition.metricPassedQuizzes,
      op: AchievementCondition.opGte,
      targetValue: 5,
    ),
  );

  static const Achievement learningQuizPerfectScore = Achievement(
    id: 'learning_quiz_perfect_score',
    titleAr: 'درجة كاملة',
    descriptionAr: 'حقق درجة كاملة 10/10 في أحد اختبارات تعلم الأطفال',
    badgeIcon: 'learning_quiz_perfect_score',
    targetValue: 1,
    sortOrder: 20,
    group: Achievement.groupLearning,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainLearning,
      metric: AchievementCondition.metricPerfectQuizzes,
      op: AchievementCondition.opGte,
      targetValue: 1,
    ),
  );

  static const Achievement learningQuizHighScores5 = Achievement(
    id: 'learning_quiz_high_scores_5',
    titleAr: 'متعلم متميز',
    descriptionAr: 'حقق درجة 8/10 أو أعلى في 5 اختبارات من دروس تعلم الأطفال',
    badgeIcon: 'learning_quiz_high_scores_5',
    targetValue: 5,
    sortOrder: 21,
    group: Achievement.groupLearning,
    isSystem: true,
    isActive: true,
    condition: AchievementCondition(
      domain: AchievementCondition.domainLearning,
      metric: AchievementCondition.metricHighScoreQuizzes,
      op: AchievementCondition.opGte,
      targetValue: 5,
    ),
  );

  /// Complete list of all system achievements ordered by [Achievement.sortOrder].
  static const List<Achievement> all = [
    firstStory,
    stories5,
    stories10,
    stories25,
    stories50,
    allStories,
    kholafaComplete,
    categoryExplorer,
    sahabiyatReader,
    ansarReader,
    muhajirReader,
    qadahReader,
    ulamaReader,
    firstBookmark,
    learningLessonFirst,
    learningLessons3,
    learningLessons5,
    learningLessons10,
    learningQuizzesPassed5,
    learningQuizPerfectScore,
    learningQuizHighScores5,
  ];

  /// Fast index map by canonical achievement id.
  static final Map<String, Achievement> byId = {for (final a in all) a.id: a};

  /// General stories reading achievements.
  static List<Achievement> get generalAchievements =>
      all.where((a) => a.group == Achievement.groupGeneral).toList();

  /// Children's learning achievements.
  static List<Achievement> get learningAchievements =>
      all.where((a) => a.group == Achievement.groupLearning).toList();
}
