import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';
import 'package:siyar_al_sahaba/core/widgets/app_directional_icons.dart';
import 'package:siyar_al_sahaba/core/widgets/safe_back_scope.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../achievements/presentation/achievements_providers.dart';
import '../../domain/learning_lesson.dart';
import '../learning_providers.dart';
import '../widgets/learning_progress_badge.dart';
import '../widgets/learning_video_player.dart';

/// Screen presenting lesson details, video playback area container,
/// reactive completion state, and quiz entry point for Children's Learning.
class LearningLessonDetailScreen extends ConsumerStatefulWidget {
  final String lessonId;
  final bool initiallyShowFallback;

  const LearningLessonDetailScreen({
    super.key,
    required this.lessonId,
    this.initiallyShowFallback = false,
  });

  @override
  ConsumerState<LearningLessonDetailScreen> createState() =>
      _LearningLessonDetailScreenState();
}

class _LearningLessonDetailScreenState
    extends ConsumerState<LearningLessonDetailScreen> {
  bool _isNearEnd = false;
  bool _manualFallbackRevealed = false;

  bool get _showCompletionFallback =>
      widget.initiallyShowFallback || _isNearEnd || _manualFallbackRevealed;

  void _handlePlaybackNearEnd() {
    if (!_isNearEnd && mounted) {
      setState(() {
        _isNearEnd = true;
      });
    }
  }

  void _handleVideoEnded(BuildContext context, WidgetRef ref, String lessonId) {
    _completeLessonVideo(context, ref, lessonId);
  }

  Future<void> _userConfirmedVideoCompletion(
    BuildContext context,
    WidgetRef ref,
    String lessonId,
  ) async {
    await _confirmAndCompleteVideo(context, ref, lessonId);
  }

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes == 0) return '$seconds ثانية';
    if (seconds == 0) return '$minutes دقيقة';
    return '$minutes د و $seconds ث';
  }

  @override
  Widget build(BuildContext context) {
    final lessonAsync = ref.watch(learningLessonByIdProvider(widget.lessonId));
    final progressAsync = ref.watch(userLearningProgressProvider(widget.lessonId));
    final quizAsync = ref.watch(quizForLessonProvider(widget.lessonId));
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.asData?.value;

    return SafeBackScope(
      fallbackRoute: '/learning',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
        backgroundColor: context.canvasColor,
        elevation: 0,
        leading: const AppBackButton(
          fallbackRoute: '/learning',
          tooltip: 'العودة لتعلم الأطفال',
        ),
        title: lessonAsync.maybeWhen(
          data: (lesson) => Text(
            lesson != null ? lesson.title : 'تفاصيل الدرس',
            style: TextStyle(
              fontFamily: 'Aref Ruqaa',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: context.textPrimary,
            ),
          ),
          orElse: () => Text(
            'تفاصيل الدرس',
            style: TextStyle(
              fontFamily: 'Aref Ruqaa',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: context.textPrimary,
            ),
          ),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: lessonAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
            ),
          ),
          error: (err, _) => _buildNotFoundState(
            context,
            'حدث خطأ أثناء تحميل الدرس: $err',
          ),
          data: (lesson) {
            if (lesson == null || !lesson.isPublished) {
              return _buildNotFoundState(
                context,
                'هذا الدرس غير متاح حالياً.',
              );
            }

            final progress = progressAsync.asData?.value;
            final isVideoCompleted = progress?.isVideoCompleted == true;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Video Presentation Area Container (prepared for Step 7 YouTube embed)
                      _buildVideoAreaContainer(context, ref, lesson, isVideoCompleted, user != null),
                      const SizedBox(height: 16),

                      // Metadata and Category Badge
                      _buildLessonHeader(context, ref, lesson, progress),
                      const SizedBox(height: 16),

                      // Action / Completion Status CTA Strip
                      _buildActionStrip(context, ref, lesson, isVideoCompleted, user != null),
                      const SizedBox(height: 20),

                      // Quiz Entry Section
                      _buildQuizEntrySection(context, ref, lesson, quizAsync, isVideoCompleted, progress),
                      const SizedBox(height: 16),

                      // Children's Learning Milestone Achievements Progress
                      _buildLearningAchievementsProgress(context, ref),
                      const SizedBox(height: 24),

                      // Lesson Description
                      if (lesson.description != null && lesson.description!.isNotEmpty) ...[
                        _buildDescriptionCard(lesson.description!),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
    );
  }

  /// Official YouTube embedded player container for Step 7.
  Widget _buildVideoAreaContainer(
    BuildContext context,
    WidgetRef ref,
    LearningLesson lesson,
    bool isVideoCompleted,
    bool isLoggedIn,
  ) {
    return LearningVideoPlayer(
      key: ValueKey('yt_player_${lesson.id}'),
      lesson: lesson,
      isVideoCompleted: isVideoCompleted,
      onVideoEnded: () => _handleVideoEnded(context, ref, lesson.id),
      onPlaybackNearEnd: () => _handlePlaybackNearEnd(),
    );
  }

  Widget _buildLessonHeader(
    BuildContext context,
    WidgetRef ref,
    LearningLesson lesson,
    dynamic progress,
  ) {
    final categoryAsync = ref.watch(learningCategoryByIdProvider(lesson.categoryId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category Tag & Badges Row
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            categoryAsync.maybeWhen(
              data: (cat) => cat != null
                  ? ActionChip(
                      avatar: Icon(Icons.category, size: 14, color: context.primaryAccent),
                      label: Text(
                        cat.nameAr,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: context.primaryAccent,
                        ),
                      ),
                      backgroundColor: context.surfaceSecondary,
                      side: BorderSide(color: context.borderSubtle),
                      onPressed: () => context.push('/learning/category/${cat.id}'),
                    )
                  : const SizedBox.shrink(),
              orElse: () => const SizedBox.shrink(),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: context.surfaceSecondary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'الفئة: ${lesson.ageRangeDisplay}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ),
            if (lesson.durationSeconds != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: context.surfaceSecondary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 12, color: context.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      _formatDuration(lesson.durationSeconds!),
                      style: TextStyle(
                        fontSize: 11,
                        color: context.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            LearningProgressBadge(progress: progress),
          ],
        ),
        const SizedBox(height: 12),

        // Lesson Title
        Text(
          lesson.title,
          style: TextStyle(
            fontFamily: 'Aref Ruqaa',
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _buildActionStrip(
    BuildContext context,
    WidgetRef ref,
    LearningLesson lesson,
    bool isVideoCompleted,
    bool isLoggedIn,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isVideoCompleted
              ? (context.isDark ? const Color(0xFF4CAF50).withValues(alpha: 0.5) : const Color(0xFF2E6B47).withValues(alpha: 0.5))
              : context.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isVideoCompleted ? Icons.check_circle : Icons.play_circle_outline,
                color: isVideoCompleted
                    ? (context.isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E6B47))
                    : context.goldColor,
                size: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isVideoCompleted ? '✓ تمت مشاهدة الدرس' : 'شاهد الفيديو كاملًا لفتح الاختبار',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isVideoCompleted
                            ? (context.isDark ? AppColors.darkSuccess : AppColors.success)
                            : context.textPrimary,
                      ),
                    ),
                    Text(
                      isVideoCompleted
                          ? 'يمكنك الآن التقدم للاختبار التفاعلي أدناه'
                          : 'عند اكتمال مشاهدة المقطع حتى نهايته، سيتم تسجيل الإنجاز تلقائيًا',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 12,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!isVideoCompleted) ...[
            if (_showCompletionFallback) ...[
              const SizedBox(height: 12),
              Divider(color: context.borderSubtle, height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'لم يتم فتح الاختبار تلقائيًا بعد إنهاء المقطع؟',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 12,
                        color: context.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    key: const Key('user_confirm_video_completion_button'),
                    onPressed: () => _userConfirmedVideoCompletion(context, ref, lesson.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2E6B47),
                      side: const BorderSide(color: Color(0xFF2E6B47)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text(
                      'أتممت المشاهدة',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('reveal_completion_fallback_button'),
                  onPressed: () => setState(() => _manualFallbackRevealed = true),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF7A644D),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.help_outline, size: 14),
                  label: const Text(
                    'لم يفتح الاختبار تلقائيًا بعد إتمام المشاهدة؟',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 11,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _confirmAndCompleteVideo(
    BuildContext context,
    WidgetRef ref,
    String lessonId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'تأكيد إتمام المشاهدة',
            style: TextStyle(
              fontFamily: 'Aref Ruqaa',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          content: Text(
            'هل شاهدت الفيديو كاملًا حتى النهاية؟\nبتأكيدك سيتم تسجيل الدرس كمكتمل وفتح الاختبار.',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 14,
              color: context.textSecondary,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'إلغاء',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7A644D),
                ),
              ),
            ),
            ElevatedButton(
              key: const Key('confirm_watched_full_video_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E6B47),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'شاهدت الفيديو كاملًا',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      await _completeLessonVideo(context, ref, lessonId);
    }
  }

  Future<void> _completeLessonVideo(
    BuildContext context,
    WidgetRef ref,
    String lessonId,
  ) async {
    try {
      await ref
          .read(learningProgressControllerProvider)
          .markLessonVideoCompleted(lessonId);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ أحسنت! تم تسجيل إتمام مشاهدة الدرس بنجاح.'),
            backgroundColor: Color(0xFF2E6B47),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر تسجيل الإتمام حاليًا. يرجى التحقق من الاتصال بالإنترنت.'),
            backgroundColor: Color(0xFFD32F2F),
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Widget _buildQuizEntrySection(
    BuildContext context,
    WidgetRef ref,
    LearningLesson lesson,
    AsyncValue<dynamic> quizAsync,
    bool isVideoCompleted,
    dynamic progress,
  ) {
    return quizAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (quiz) {
        if (quiz == null) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceSecondary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: context.textMuted, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'لا يوجد اختبار مرتبط بهذا الدرس حالياً.',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 13,
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final isQuizCompleted = progress?.quizCompleted == true;
        final bestScore = progress?.bestScore;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.surfaceSecondary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.goldColor, width: 1.2),
            boxShadow: context.isDark
                ? const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Color(0x0A2E2012),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFB08A3E).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.quiz_outlined,
                      color: Color(0xFFB08A3E),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quiz.title,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        Text(
                          '١٠ أسئلة اختيار من متعدد لاختبار فهم الدرس وترسيخ معلوماته',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 12,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isQuizCompleted && bestScore != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: (context.isDark ? AppColors.darkSuccess : AppColors.success).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: (context.isDark ? AppColors.darkSuccess : AppColors.success).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.military_tech_rounded,
                        size: 18,
                        color: context.isDark ? AppColors.darkSuccess : AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'أعلى درجة حققتها: $bestScore / 10',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: context.isDark ? AppColors.darkSuccess : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isVideoCompleted
                        ? context.goldColor
                        : context.borderSubtle,
                    foregroundColor: isVideoCompleted
                        ? (context.isDark ? AppColors.darkMidnightNavy : AppColors.deepUmber)
                        : context.textMuted,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: isVideoCompleted
                      ? () => context.push('/learning/lesson/${lesson.id}/quiz')
                      : () {
                          if (mounted) {
                            setState(() => _manualFallbackRevealed = true);
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('شاهد الفيديو كاملًا لفتح الاختبار'),
                              duration: const Duration(seconds: 4),
                              action: SnackBarAction(
                                label: 'أتممت المشاهدة؟',
                                textColor: const Color(0xFFF2E7CF),
                                onPressed: () => _userConfirmedVideoCompletion(
                                  context,
                                  ref,
                                  lesson.id,
                                ),
                              ),
                            ),
                          );
                        },
                  icon: Icon(
                    isVideoCompleted
                        ? AppDirectionalIcons.forward(context)
                        : Icons.lock_outline,
                    size: 18,
                  ),
                  label: Text(
                    !isVideoCompleted
                        ? 'شاهد الفيديو كاملًا لفتح الاختبار'
                        : (isQuizCompleted ? 'إعادة الاختبار' : 'ابدأ الاختبار'),
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }



  Widget _buildDescriptionCard(String description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notes, size: 20, color: context.primaryAccent),
              const SizedBox(width: 8),
              Text(
                'عن الدرس',
                style: TextStyle(
                  fontFamily: 'Aref Ruqaa',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 15,
              height: 1.6,
              color: context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotFoundState(BuildContext context, String message) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 48,
              color: context.primaryAccent,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.goldColor,
                foregroundColor: context.isDark ? AppColors.darkMidnightNavy : AppColors.deepUmber,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onPressed: () => context.go('/learning'),
              icon: Icon(
                AppDirectionalIcons.back(context),
                size: 18,
              ),
              label: const Text(
                'العودة لتعلم الأطفال',
                style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLearningAchievementsProgress(
    BuildContext context,
    WidgetRef ref,
  ) {
    final achievementsAsync = ref.watch(learningAchievementsOverviewProvider);
    return achievementsAsync.maybeWhen(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        final inProgressOrNext = items.firstWhere(
          (i) => !i.isUnlocked,
          orElse: () => items.first,
        );

        final badgeUnlockedColor = context.isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E6B47);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.surfaceSecondary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: context.goldColor.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: inProgressOrNext.isUnlocked
                      ? badgeUnlockedColor.withValues(alpha: 0.15)
                      : (context.isDark ? const Color(0xFF1F2E4A) : const Color(0xFFF2E7CF)),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: inProgressOrNext.isUnlocked
                        ? badgeUnlockedColor
                        : context.goldColor,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  inProgressOrNext.isUnlocked
                      ? Icons.emoji_events
                      : Icons.military_tech_outlined,
                  color: inProgressOrNext.isUnlocked
                      ? badgeUnlockedColor
                      : context.goldColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'وسام التعلم: ${inProgressOrNext.achievement.titleAr}',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      inProgressOrNext.achievement.descriptionAr,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 11,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: context.borderColor),
                ),
                child: Text(
                  '${inProgressOrNext.progressValue} / ${inProgressOrNext.targetValue}',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
