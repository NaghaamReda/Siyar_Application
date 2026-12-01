import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';
import 'package:siyar_al_sahaba/core/widgets/app_directional_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/learning_lesson.dart';
import '../../domain/learning_quiz.dart';
import '../../domain/quiz_question.dart';
import '../../domain/quiz_submission_result.dart';
import '../../domain/user_learning_progress.dart';
import '../controllers/quiz_session_controller.dart';
import '../learning_providers.dart';

/// Screen managing the complete child/user interactive quiz experience.
class LearningQuizScreen extends ConsumerWidget {
  final String lessonId;

  const LearningQuizScreen({
    super.key,
    required this.lessonId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessonAsync = ref.watch(learningLessonByIdProvider(lessonId));
    final progressAsync = ref.watch(userLearningProgressProvider(lessonId));
    final quizAsync = ref.watch(quizForLessonProvider(lessonId));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackNavigation(context, ref);
      },
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
        backgroundColor: context.canvasColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: AppBackButton(
          onPressed: () => _handleBackNavigation(context, ref),
          tooltip: 'العودة',
        ),
        centerTitle: true,
        title: Text(
          'اختبار الدرس',
          style: TextStyle(
            fontFamily: 'Aref Ruqaa',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
      ),
      body: lessonAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
        ),
        error: (err, _) => _buildErrorCard(
          context,
          isQuizOfflineOrNetworkError(err)
              ? kQuizOfflineErrorMessage
              : 'حدث خطأ أثناء تحميل بيانات الدرس.',
          buttonText: isQuizOfflineOrNetworkError(err) ? 'إعادة المحاولة' : 'العودة للدروس',
          onTap: () {
            if (isQuizOfflineOrNetworkError(err)) {
              ref.invalidate(learningLessonByIdProvider(lessonId));
            } else {
              context.go('/learning');
            }
          },
        ),
        data: (lesson) {
          if (lesson == null) {
            return _buildErrorCard(
              context,
              'الدرس المطلوب غير موجود.',
              buttonText: 'العودة للدروس',
              onTap: () => context.go('/learning'),
            );
          }

          return progressAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
            ),
            error: (err, _) => _buildErrorCard(
              context,
              isQuizOfflineOrNetworkError(err)
                  ? kQuizOfflineErrorMessage
                  : 'تعذر التحقق من حالة إكمال الدرس.',
              buttonText: isQuizOfflineOrNetworkError(err) ? 'إعادة المحاولة' : 'العودة للدرس',
              onTap: () {
                if (isQuizOfflineOrNetworkError(err)) {
                  ref.invalidate(userLearningProgressProvider(lessonId));
                } else {
                  context.go('/learning/lesson/$lessonId');
                }
              },
            ),
            data: (progress) {
              // ACCESS CONTROL: Enforce lesson video completion
              if (progress == null || !progress.isVideoCompleted) {
                return _buildLockedState(context, lesson);
              }

              return quizAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
                ),
                error: (err, _) => _buildErrorCard(
                  context,
                  isQuizOfflineOrNetworkError(err)
                      ? kQuizOfflineErrorMessage
                      : 'هذا الاختبار غير متاح حاليًا.',
                  buttonText: isQuizOfflineOrNetworkError(err) ? 'إعادة المحاولة' : 'العودة للدرس',
                  onTap: () {
                    if (isQuizOfflineOrNetworkError(err)) {
                      ref.invalidate(quizForLessonProvider(lessonId));
                    } else {
                      context.go('/learning/lesson/$lessonId');
                    }
                  },
                ),
                data: (quiz) {
                  if (quiz == null) {
                    return _buildErrorCard(
                      context,
                      'هذا الاختبار غير متاح حاليًا.',
                      buttonText: 'العودة للدرس',
                      onTap: () => context.go('/learning/lesson/$lessonId'),
                    );
                  }

                  return _QuizContentLoader(
                    lesson: lesson,
                    quiz: quiz,
                    progress: progress,
                  );
                },
              );
            },
          );
        },
      ),
    ),
    );
  }

  void _handleBackNavigation(BuildContext context, WidgetRef ref) async {
    final state = ref.read(quizSessionProvider);
    if (state.isIntro || state.isCompleted || state.selectedAnswers.isEmpty) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/learning/lesson/$lessonId');
      }
      return;
    }

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'هل تريد الخروج من الاختبار؟',
            style: TextStyle(
              fontFamily: 'Aref Ruqaa',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          content: Text(
            'سيتم فقدان إجاباتك الحالية.',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 15,
              color: context.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'متابعة الاختبار',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB08A3E),
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF96442E),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'الخروج',
                style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );

    if (shouldExit == true && context.mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/learning/lesson/$lessonId');
      }
    }
  }

  Widget _buildLockedState(BuildContext context, LearningLesson lesson) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.surfaceSecondary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.isDark ? const Color(0xFF1F2E4A) : const Color(0xFFF1E4C3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outline,
                  size: 40,
                  color: context.primaryAccent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'هذا الاختبار مقفل',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Aref Ruqaa',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'شاهد الفيديو كاملًا لفتح الاختبار',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 16,
                  color: context.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.goldColor,
                    foregroundColor: context.isDark ? AppColors.darkMidnightNavy : AppColors.deepUmber,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context.go('/learning/lesson/${lesson.id}'),
                  icon: const Icon(Icons.play_circle_outline, size: 20),
                  label: const Text(
                    'العودة لمشاهدة الدرس',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(
    BuildContext context,
    String message, {
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.surfaceSecondary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.info_outline,
                size: 40,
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
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.goldColor,
                  foregroundColor: context.isDark ? AppColors.darkMidnightNavy : AppColors.deepUmber,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: onTap,
                child: Text(
                  buttonText,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Internal loader fetching questions and managing session screens.
class _QuizContentLoader extends ConsumerWidget {
  final LearningLesson lesson;
  final LearningQuiz quiz;
  final UserLearningProgress progress;

  const _QuizContentLoader({
    required this.lesson,
    required this.quiz,
    required this.progress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionsAsync = ref.watch(questionsForQuizProvider(quiz.id));

    return questionsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
      ),
      error: (err, _) {
        final isOffline = isQuizOfflineOrNetworkError(err);
        return Center(
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            constraints: const BoxConstraints(maxWidth: 480),
            decoration: BoxDecoration(
              color: context.surfaceSecondary,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderSubtle),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isOffline ? Icons.wifi_off_rounded : Icons.info_outline,
                  color: context.primaryAccent,
                  size: 40,
                ),
                const SizedBox(height: 16),
                Text(
                  isOffline
                      ? kQuizOfflineErrorMessage
                      : 'هذا الاختبار غير متاح حاليًا.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.goldColor,
                    foregroundColor: context.isDark
                        ? AppColors.darkMidnightNavy
                        : AppColors.deepUmber,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    if (isOffline) {
                      ref.invalidate(questionsForQuizProvider(quiz.id));
                    } else {
                      context.go('/learning/lesson/${lesson.id}');
                    }
                  },
                  child: Text(
                    isOffline ? 'إعادة المحاولة' : 'العودة للدرس',
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      data: (questions) {
        // Deterministic sorting by sortOrder
        final sorted = List<QuizQuestion>.from(questions)
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

        // Published quiz validation: must contain exactly 10 questions
        if (sorted.length != 10) {
          return Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              constraints: const BoxConstraints(maxWidth: 480),
              decoration: BoxDecoration(
                color: context.surfaceSecondary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderSubtle),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: context.primaryAccent,
                    size: 36,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'هذا الاختبار غير متاح حاليًا.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.goldColor,
                      foregroundColor: context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012),
                    ),
                    onPressed: () => context.go('/learning/lesson/${lesson.id}'),
                    child: const Text(
                      'العودة للدرس',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final sessionState = ref.watch(quizSessionProvider);

        return PopScope(
          canPop: sessionState.isIntro ||
              sessionState.isCompleted ||
              sessionState.selectedAnswers.isEmpty,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            _confirmExit(context, ref);
          },
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: _buildSessionBody(context, ref, sorted, sessionState),
          ),
        );
      },
    );
  }

  void _confirmExit(BuildContext context, WidgetRef ref) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'هل تريد الخروج من الاختبار؟',
            style: TextStyle(
              fontFamily: 'Aref Ruqaa',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          content: Text(
            'سيتم فقدان إجاباتك الحالية.',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 15,
              color: context.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'متابعة الاختبار',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                  color: context.goldColor,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.primaryAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'الخروج',
                style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );

    if (shouldExit == true && context.mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/learning/lesson/${lesson.id}');
      }
    }
  }

  Widget _buildSessionBody(
    BuildContext context,
    WidgetRef ref,
    List<QuizQuestion> questions,
    QuizSessionState sessionState,
  ) {
    if (sessionState.isCompleted) {
      return _buildResultView(context, ref, sessionState.result!);
    }

    if (sessionState.isIntro) {
      return _buildIntroView(context, ref, questions.length);
    }

    return _buildQuestionView(context, ref, questions, sessionState);
  }

  // -------------------------------------------------------------
  // 1. INTRO VIEW
  // -------------------------------------------------------------
  Widget _buildIntroView(
    BuildContext context,
    WidgetRef ref,
    int questionsCount,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 540),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.surfaceSecondary,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.goldColor, width: 1.2),
            boxShadow: context.isDark
                ? const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Color(0x0A2E2012),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Badge
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.goldColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: context.goldColor),
                  ),
                  child: Text(
                    lesson.title,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: context.goldColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Text(
                quiz.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Aref Ruqaa',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              // Instructions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInstructionRow(
                      context,
                      Icons.format_list_numbered_rtl,
                      'أجب عن $questionsCount أسئلة حول الدرس.',
                    ),
                    const SizedBox(height: 10),
                    _buildInstructionRow(
                      context,
                      Icons.check_circle_outline,
                      'اختر إجابة واحدة لكل سؤال.',
                    ),
                    const SizedBox(height: 10),
                    _buildInstructionRow(
                      context,
                      Icons.star_outline,
                      'يمكنك تغيير إجابتك بحرية قبل إرسال الاختبار.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // CTA
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.goldColor,
                  foregroundColor: context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  ref.read(quizSessionProvider.notifier).startQuiz();
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 22),
                label: const Text(
                  'ابدأ الاختبار',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionRow(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: context.goldColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 15,
              color: context.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // 2. QUESTION VIEW
  // -------------------------------------------------------------
  Widget _buildQuestionView(
    BuildContext context,
    WidgetRef ref,
    List<QuizQuestion> questions,
    QuizSessionState sessionState,
  ) {
    final currentIndex = sessionState.currentQuestionIndex;
    final question = questions[currentIndex];
    final selectedChoice = sessionState.getSelectedChoice(question.id);
    final isLastQuestion = currentIndex == questions.length - 1;

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            // Top Step Progress Indicator
            _buildProgressBar(context, ref, questions, currentIndex, sessionState),

            // Scrollable Question Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Error Banner if present
                    if (sessionState.errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.isDark ? const Color(0xFF3B1E1E) : const Color(0xFFFDE8E8),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: context.isDark ? const Color(0xFF8B2E2E) : const Color(0xFFF09999)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: context.primaryAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sessionState.errorMessage!,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 14,
                                  color: context.primaryAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (sessionState.errorMessage == kQuizOfflineErrorMessage ||
                                sessionState.errorMessage!.contains('اتصال') ||
                                sessionState.errorMessage!.contains('خطأ'))
                              TextButton(
                                onPressed: sessionState.isSubmitting
                                    ? null
                                    : () {
                                        ref
                                            .read(quizSessionProvider.notifier)
                                            .submitQuiz(
                                              lessonId: lesson.id,
                                              quizId: quiz.id,
                                              questions: questions,
                                            );
                                      },
                                style: TextButton.styleFrom(
                                  foregroundColor: context.primaryAccent,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                ),
                                child: const Text(
                                  'إعادة المحاولة',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                    // Question Card
                    Container(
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
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: context.goldColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'السؤال ${currentIndex + 1}',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: context.goldColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '${sessionState.answeredCount} من ${questions.length} تمت إجابته',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 12,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            question.questionText,
                            style: TextStyle(
                              fontFamily: 'Aref Ruqaa',
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4 Choices Cards
                    ...List.generate(question.choices.length, (choiceIndex) {
                      final choiceText = question.choices[choiceIndex];
                      final isSelected = selectedChoice == choiceIndex;

                      return _buildChoiceCard(
                        context: context,
                        choiceIndex: choiceIndex,
                        choiceText: choiceText,
                        isSelected: isSelected,
                        onTap: () {
                          if (sessionState.isSubmitting) return;
                          ref
                              .read(quizSessionProvider.notifier)
                              .selectAnswer(question.id, choiceIndex);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),

            // Bottom Navigation Strip
            _buildBottomNavStrip(
              context,
              ref,
              questions,
              currentIndex,
              isLastQuestion,
              selectedChoice != null,
              sessionState,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(
    BuildContext context,
    WidgetRef ref,
    List<QuizQuestion> questions,
    int currentIndex,
    QuizSessionState sessionState,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(
          bottom: BorderSide(color: context.borderSubtle),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'السؤال ${currentIndex + 1} من ${questions.length}',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              Text(
                '${((currentIndex + 1) / questions.length * 100).toInt()}%',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 13,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 10 Interactive Progress Dots
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth / questions.length).clamp(24.0, 48.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(questions.length, (index) {
                  final isCurrent = index == currentIndex;
                  final isAnswered =
                      sessionState.isQuestionAnswered(questions[index].id);

                  Color dotColor;
                  Color borderColor;
                  if (isCurrent) {
                    dotColor = context.goldColor;
                    borderColor = context.isDark ? context.textPrimary : const Color(0xFF2E2012);
                  } else if (isAnswered) {
                    dotColor = context.isDark ? const Color(0xFF4CAF50) : const Color(0xFF2E6B47);
                    borderColor = dotColor;
                  } else {
                    dotColor = context.surfaceSecondary;
                    borderColor = context.borderSubtle;
                  }

                  return Semantics(
                    label: 'سؤال ${index + 1}, ${isAnswered ? "مجاب" : "غير مجاب"}',
                    button: true,
                    child: InkWell(
                      onTap: () {
                        if (sessionState.isSubmitting) return;
                        ref
                            .read(quizSessionProvider.notifier)
                            .goToQuestion(index, questions.length);
                      },
                      borderRadius: BorderRadius.circular(itemWidth / 2),
                      child: Container(
                        width: itemWidth,
                        height: 48,
                        alignment: Alignment.center,
                        child: Container(
                          width: isCurrent ? 24 : 20,
                          height: isCurrent ? 24 : 20,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: borderColor,
                              width: isCurrent ? 2 : 1,
                            ),
                            boxShadow: isCurrent
                                ? [
                                    BoxShadow(
                                      color: context.goldColor.withValues(alpha: 0.35),
                                      blurRadius: 4,
                                      spreadRadius: 1,
                                    )
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: isAnswered && !isCurrent
                                ? const Icon(
                                    Icons.check,
                                    size: 12,
                                    color: Colors.white,
                                  )
                                : Text(
                                    '${index + 1}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isCurrent
                                          ? (context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012))
                                          : context.textSecondary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceCard({
    required BuildContext context,
    required int choiceIndex,
    required String choiceText,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final letters = ['أ', 'ب', 'ج', 'د'];
    final letter = choiceIndex < letters.length ? letters[choiceIndex] : '${choiceIndex + 1}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: isSelected,
        button: true,
        label: 'الخيار $letter: $choiceText',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isSelected
                  ? (context.isDark ? const Color(0xFF223659) : const Color(0xFFF3E7CA))
                  : context.surfaceSecondary,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? context.goldColor
                    : context.borderSubtle,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: context.goldColor.withValues(alpha: 0.18),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                // Radio indicator
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? context.goldColor
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? context.goldColor
                          : context.textMuted,
                      width: 1.8,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? (context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012))
                            : context.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Choice text
                Expanded(
                  child: Text(
                    choiceText,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 16,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: context.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),

                // Checkmark for clarity
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    color: context.goldColor,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavStrip(
    BuildContext context,
    WidgetRef ref,
    List<QuizQuestion> questions,
    int currentIndex,
    bool isLastQuestion,
    bool hasAnswerForCurrent,
    QuizSessionState sessionState,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(
          top: BorderSide(color: context.borderSubtle),
        ),
      ),
      child: Row(
        children: [
          // Previous button
          if (currentIndex > 0)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: context.textPrimary,
                side: BorderSide(color: context.borderSubtle),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: sessionState.isSubmitting
                  ? null
                  : () {
                      ref
                          .read(quizSessionProvider.notifier)
                          .previousQuestion();
                    },
              icon: Icon(
                AppDirectionalIcons.back(context),
                size: 18,
              ),
              label: const Text(
                'السابق',
                style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
              ),
            ),
          if (currentIndex > 0) const SizedBox(width: 12),

          // Next or Submit button
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: hasAnswerForCurrent
                    ? context.goldColor
                    : (context.isDark ? const Color(0xFF1E2B45) : const Color(0xFFE0D3BC)),
                foregroundColor: hasAnswerForCurrent
                    ? (context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012))
                    : context.textMuted,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: (!hasAnswerForCurrent || sessionState.isSubmitting)
                  ? null
                  : () {
                      if (isLastQuestion) {
                        // Authoritative server submission
                        ref
                            .read(quizSessionProvider.notifier)
                            .submitQuiz(
                              lessonId: lesson.id,
                              quizId: quiz.id,
                              questions: questions,
                            );
                      } else {
                        ref
                            .read(quizSessionProvider.notifier)
                            .nextQuestion(questions.length);
                      }
                    },
              child: sessionState.isSubmitting
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'جارٍ تصحيح الاختبار...',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isLastQuestion ? 'إنهاء الاختبار' : 'التالي',
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isLastQuestion
                              ? Icons.check
                              : AppDirectionalIcons.forward(context),
                          size: 18,
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 3. RESULT VIEW
  // -------------------------------------------------------------
  Widget _buildResultView(
    BuildContext context,
    WidgetRef ref,
    QuizSubmissionResult result,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 540),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: context.surfaceSecondary,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.goldColor, width: 1.4),
            boxShadow: context.isDark
                ? const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Color(0x142E2012),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Result Trophy / Star Header
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: context.isDark ? const Color(0xFF1F2E4A) : const Color(0xFFF1E4C3),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.military_tech_rounded,
                      size: 44,
                      color: context.goldColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'نتيجة الاختبار',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Aref Ruqaa',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              // Score Card
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderSubtle),
                ),
                child: Column(
                  children: [
                    // Score
                    Text(
                      '${result.score} / ${result.totalQuestions}',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: context.goldColor,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Percentage
                    Text(
                      'النسبة المئوية: ${result.percentage}%',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Encouraging Feedback Message
                    Text(
                      result.feedbackMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: context.isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E6B47),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Progress Stats (Monotonic Best Score & Attempts)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.surfaceSecondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderSubtle),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          'أعلى نتيجة',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 13,
                            color: context.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${result.bestScore} / ${result.totalQuestions}',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 1,
                      height: 30,
                      color: context.borderSubtle,
                    ),
                    Column(
                      children: [
                        Text(
                          'عدد المحاولات',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 13,
                            color: context.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${result.attemptsCount}',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons: Retry & Return to Lesson
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.textPrimary,
                        side: BorderSide(color: context.goldColor),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        ref
                            .read(quizSessionProvider.notifier)
                            .retryQuiz();
                      },
                      icon: const Icon(Icons.refresh, size: 20),
                      label: const Text(
                        'إعادة الاختبار',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.goldColor,
                        foregroundColor: context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        context.go('/learning/lesson/${lesson.id}');
                      },
                      icon: Icon(
                        AppDirectionalIcons.back(context),
                        size: 20,
                      ),
                      label: const Text(
                        'العودة للدرس',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
