import 'package:flutter/foundation.dart';

/// Structured, condition-driven definition for unlocking an [Achievement].
///
/// Follows the pipeline:
/// Domain -> Metric -> Optional Filter -> Operator -> Target Value.
@immutable
class AchievementCondition {
  // Domain constants
  static const String domainGeneral = 'general';
  static const String domainLearning = 'learning';

  // General / Story Metrics
  static const String metricCompletedStories = 'completed_stories';
  static const String metricCategoryCompletion = 'category_completion';
  static const String metricCategoryExplorer = 'category_explorer';
  static const String metricBookmarkedStories = 'bookmarked_stories';

  // Learning Metrics
  static const String metricCompletedLessons = 'completed_lessons';
  static const String metricPassedQuizzes = 'passed_quizzes';
  static const String metricPerfectQuizzes = 'perfect_quizzes';
  static const String metricHighScoreQuizzes = 'high_score_quizzes';

  // Operator constants
  static const String opGte = '>=';
  static const String opEq = '==';

  /// Canonical categories map for human-readable labels.
  static const Map<String, String> categoryLabels = {
    'kholafa': 'الخلفاء الراشدون',
    'nisaa': 'أمهات المؤمنين والصحابيات',
    'ansar': 'الأنصار',
    'muhajir': 'المهاجرون',
    'qadah': 'القادة والفرسان',
    'ulama': 'العلماء والحفاظ',
  };

  /// Domain area: [domainGeneral] or [domainLearning].
  final String domain;

  /// Concrete evaluation metric.
  final String metric;

  /// Comparison operator (e.g. [opGte], [opEq]).
  final String op;

  /// Numeric threshold to unlock.
  final int targetValue;

  /// Optional scoping filter (e.g. category id or 'all').
  final String? filter;

  const AchievementCondition({
    required this.domain,
    required this.metric,
    this.op = opGte,
    required this.targetValue,
    this.filter,
  });

  /// Derives condition deterministically for legacy canonical achievements.
  factory AchievementCondition.fromLegacy({
    required String id,
    required String group,
    required int targetValue,
  }) {
    switch (id) {
      // General stories milestones
      case 'first_story':
      case 'stories_5':
      case 'stories_10':
      case 'stories_25':
      case 'stories_50':
      case 'all_stories':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCompletedStories,
          op: opGte,
          targetValue: targetValue,
          filter: 'all',
        );

      // Category completion
      case 'kholafa_complete':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCategoryCompletion,
          op: opGte,
          targetValue: targetValue,
          filter: 'kholafa',
        );

      case 'sahabiyat_reader':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCategoryCompletion,
          op: opGte,
          targetValue: targetValue,
          filter: 'nisaa',
        );

      case 'ansar_reader':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCategoryCompletion,
          op: opGte,
          targetValue: targetValue,
          filter: 'ansar',
        );

      case 'muhajir_reader':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCategoryCompletion,
          op: opGte,
          targetValue: targetValue,
          filter: 'muhajir',
        );

      case 'qadah_reader':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCategoryCompletion,
          op: opGte,
          targetValue: targetValue,
          filter: 'qadah',
        );

      case 'ulama_reader':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCategoryCompletion,
          op: opGte,
          targetValue: targetValue,
          filter: 'ulama',
        );

      // Category exploration
      case 'category_explorer':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricCategoryExplorer,
          op: opGte,
          targetValue: targetValue,
        );

      // Bookmarks
      case 'first_bookmark':
        return AchievementCondition(
          domain: domainGeneral,
          metric: metricBookmarkedStories,
          op: opGte,
          targetValue: targetValue,
        );

      // Learning lessons
      case 'learning_lesson_first':
      case 'learning_lessons_3':
      case 'learning_lessons_5':
      case 'learning_lessons_10':
        return AchievementCondition(
          domain: domainLearning,
          metric: metricCompletedLessons,
          op: opGte,
          targetValue: targetValue,
          filter: 'all',
        );

      // Learning quizzes
      case 'learning_quizzes_passed_5':
        return AchievementCondition(
          domain: domainLearning,
          metric: metricPassedQuizzes,
          op: opGte,
          targetValue: targetValue,
        );

      case 'learning_quiz_perfect_score':
        return AchievementCondition(
          domain: domainLearning,
          metric: metricPerfectQuizzes,
          op: opGte,
          targetValue: targetValue,
        );

      case 'learning_quiz_high_scores_5':
        return AchievementCondition(
          domain: domainLearning,
          metric: metricHighScoreQuizzes,
          op: opGte,
          targetValue: targetValue,
        );

      default:
        final isLearning = group == domainLearning;
        return AchievementCondition(
          domain: isLearning ? domainLearning : domainGeneral,
          metric: isLearning ? metricCompletedLessons : metricCompletedStories,
          op: opGte,
          targetValue: targetValue,
        );
    }
  }

  /// Human-readable explanation in Arabic for Admin preview and validation.
  String toHumanReadableText() {
    final opText = op == opEq ? 'تماماً' : 'على الأقل';
    final filterCatName = filter != null && categoryLabels.containsKey(filter)
        ? categoryLabels[filter]!
        : filter;

    switch (metric) {
      case metricCompletedStories:
        if (targetValue == 1) {
          return 'سيتم منح هذا الإنجاز عند إتمام قراءة أول سيرة كاملة لأحد الصحابة.';
        }
        return 'سيتم منح هذا الإنجاز عند إتمام قراءة $targetValue سيرة من سير الصحابة $opText.';

      case metricCategoryCompletion:
        final cat = filterCatName ?? 'التصنيف المختار';
        return 'سيتم منح هذا الإنجاز عند إتمام قراءة $targetValue سير كاملة من باب $cat $opText.';

      case metricCategoryExplorer:
        return 'سيتم منح هذا الإنجاز عند إتمام قراءة سيرة واحدة على الأقل من كل باب من الأبواب الستة.';

      case metricBookmarkedStories:
        if (targetValue == 1) {
          return 'سيتم منح هذا الإنجاز عند حفظ أول سيرة في قائمة المحفوظات.';
        }
        return 'سيتم منح هذا الإنجاز عند حفظ $targetValue سير في قائمة المحفوظات $opText.';

      case metricCompletedLessons:
        final lessonCountText = targetValue == 1
            ? 'درس تعليمي واحد'
            : '$targetValue دروس تعليمية';
        if (filter != null && filter != 'all' && filter!.isNotEmpty) {
          return 'سيتم منح هذا الإنجاز عند إكمال $lessonCountText من تصنيف $filterCatName $opText.';
        }
        return 'سيتم منح هذا الإنجاز عند إكمال المستخدم $lessonCountText $opText.';

      case metricPassedQuizzes:
        final quizCountText = targetValue == 1
            ? 'اختبار تعليمي واحد'
            : '$targetValue اختبارات تعليمية';
        return 'سيتم منح هذا الإنجاز عند اجتياز المستخدم $quizCountText $opText.';

      case metricPerfectQuizzes:
        if (targetValue == 1) {
          return 'سيتم منح هذا الإنجاز عند تحقيق درجة كاملة (10/10) في اختبار واحد على الأقل.';
        }
        return 'سيتم منح هذا الإنجاز عند تحقيق درجة كاملة (10/10) في $targetValue اختبارات $opText.';

      case metricHighScoreQuizzes:
        if (targetValue == 1) {
          return 'سيتم منح هذا الإنجاز عند تحقيق درجة 8/10 أو أعلى في اختبار واحد على الأقل.';
        }
        return 'سيتم منح هذا الإنجاز عند تحقيق درجة 8/10 أو أعلى في $targetValue اختبارات $opText.';

      default:
        return 'سيتم منح هذا الإنجاز عند تحقيق الشرط: $metric $op $targetValue';
    }
  }

  /// Short Arabic label for list display.
  String toShortDescription() {
    final opSymbol = op == opEq ? '=' : '≥';
    final filterCatName = filter != null && categoryLabels.containsKey(filter)
        ? categoryLabels[filter]!
        : filter;

    switch (metric) {
      case metricCompletedStories:
        return 'قراءة السير $opSymbol $targetValue';
      case metricCategoryCompletion:
        return 'إكمال $filterCatName $opSymbol $targetValue';
      case metricCategoryExplorer:
        return 'استكشاف الأبواب الستة ($targetValue)';
      case metricBookmarkedStories:
        return 'المحفوظات $opSymbol $targetValue';
      case metricCompletedLessons:
        if (filter != null && filter != 'all' && filter!.isNotEmpty) {
          return 'دروس ($filterCatName) $opSymbol $targetValue';
        }
        return 'إكمال الدروس $opSymbol $targetValue';
      case metricPassedQuizzes:
        return 'اجتياز الاختبارات $opSymbol $targetValue';
      case metricPerfectQuizzes:
        return 'درجات كاملة $opSymbol $targetValue';
      case metricHighScoreQuizzes:
        return 'درجات مرتفعة $opSymbol $targetValue';
      default:
        return '$metric $opSymbol $targetValue';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'domain': domain,
      'metric': metric,
      'op': op,
      'targetValue': targetValue,
      if (filter != null) 'filter': filter,
    };
  }

  factory AchievementCondition.fromMap(Map<String, dynamic> map) {
    return AchievementCondition(
      domain: map['domain'] as String? ?? domainGeneral,
      metric: map['metric'] as String? ?? metricCompletedStories,
      op: map['op'] as String? ?? opGte,
      targetValue: (map['targetValue'] as num?)?.toInt() ?? 1,
      filter: map['filter'] as String?,
    );
  }

  AchievementCondition copyWith({
    String? domain,
    String? metric,
    String? op,
    int? targetValue,
    String? filter,
  }) {
    return AchievementCondition(
      domain: domain ?? this.domain,
      metric: metric ?? this.metric,
      op: op ?? this.op,
      targetValue: targetValue ?? this.targetValue,
      filter: filter ?? this.filter,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AchievementCondition &&
          runtimeType == other.runtimeType &&
          domain == other.domain &&
          metric == other.metric &&
          op == other.op &&
          targetValue == other.targetValue &&
          filter == other.filter;

  @override
  int get hashCode => Object.hash(domain, metric, op, targetValue, filter);

  @override
  String toString() =>
      'AchievementCondition(domain: $domain, metric: $metric, op: $op, target: $targetValue, filter: $filter)';
}
