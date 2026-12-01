import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/firebase_regions.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../achievements/presentation/achievements_providers.dart';
import '../../domain/quiz_question.dart';
import '../../domain/quiz_submission_result.dart';
import '../learning_providers.dart';

/// Friendly Arabic error message displayed when quiz operations lack internet connectivity.
const String kQuizOfflineErrorMessage =
    'يحتاج الاختبار إلى اتصال بالإنترنت. من فضلك اتصل بالإنترنت وحاول مرة أخرى.';

/// Identifies if an error or exception is network/offline related or technical Java runtime wrap.
bool isQuizOfflineOrNetworkError(dynamic error) {
  if (error == null) return false;
  final str = error.toString().toLowerCase();
  String message = '';
  String code = '';

  if (error is FirebaseFunctionsException) {
    message = (error.message ?? '').toLowerCase();
    code = error.code.toLowerCase();
  } else if (error is FirebaseException) {
    message = (error.message ?? '').toLowerCase();
    code = error.code.toLowerCase();
  }

  return code == 'unavailable' ||
      code == 'deadline-exceeded' ||
      code == 'network-request-failed' ||
      str.contains('unavailable') ||
      str.contains('network') ||
      str.contains('socket') ||
      str.contains('connection') ||
      str.contains('client is offline') ||
      str.contains('failed host lookup') ||
      str.contains('executionexception') ||
      str.contains('java.util') ||
      str.contains('java.net') ||
      str.contains('java.io') ||
      str.contains('timeoutexception') ||
      str.contains('timeout') ||
      str.contains('offline') ||
      message.contains('unavailable') ||
      message.contains('network') ||
      message.contains('socket') ||
      message.contains('offline') ||
      message.contains('executionexception') ||
      message.contains('java.util');
}

/// Identifies whether a string contains technical runtime, Java, or platform stack traces.
bool isTechnicalErrorMessage(String? msg) {
  if (msg == null || msg.trim().isEmpty) return true;
  final lower = msg.toLowerCase();
  return lower.contains('java.') ||
      lower.contains('exception') ||
      lower.contains('firebase') ||
      lower.contains('error code') ||
      lower.contains('platformexception') ||
      lower.contains('unhandled') ||
      lower.contains('nullcheck') ||
      lower.contains('nosuchmethod') ||
      lower.contains('stack trace') ||
      lower.contains('gmp_') ||
      lower.contains('com.google');
}

/// Provider exposing the FirebaseFunctions instance for callable functions.
final firebaseFunctionsProvider = Provider<FirebaseFunctions>((ref) {
  return FirebaseFunctions.instanceFor(region: FirebaseRegions.functionsRegion);
});

typedef QuizSubmissionHandler = Future<QuizSubmissionResult> Function({
  required String quizId,
  required String lessonId,
  required Map<String, int> answers,
  String? submissionId,
});

/// Authoritative handler provider dispatching to the Cloud Function.
final quizSubmissionHandlerProvider = Provider<QuizSubmissionHandler>((ref) {
  return ({
    required String quizId,
    required String lessonId,
    required Map<String, int> answers,
    String? submissionId,
  }) async {
    final functions = ref.read(firebaseFunctionsProvider);
    final callable = functions.httpsCallable('submitQuizAnswers');
    final response = await callable.call<Map<dynamic, dynamic>>({
      'quizId': quizId,
      'lessonId': lessonId,
      'answers': answers,
      // ignore: use_null_aware_elements
      if (submissionId != null) 'submissionId': submissionId,
    });
    final data = Map<String, dynamic>.from(response.data);
    return QuizSubmissionResult.fromMap(data);
  };
});

/// Local state representing a child's active quiz session.
@immutable
class QuizSessionState {
  final int currentQuestionIndex;
  final Map<String, int> selectedAnswers;
  final bool isIntro;
  final bool isSubmitting;
  final String? errorMessage;
  final QuizSubmissionResult? result;

  const QuizSessionState({
    this.currentQuestionIndex = 0,
    this.selectedAnswers = const {},
    this.isIntro = true,
    this.isSubmitting = false,
    this.errorMessage,
    this.result,
  });

  bool get isCompleted => result != null;
  int get answeredCount => selectedAnswers.length;

  int? getSelectedChoice(String questionId) => selectedAnswers[questionId];
  bool isQuestionAnswered(String questionId) =>
      selectedAnswers.containsKey(questionId);

  QuizSessionState copyWith({
    int? currentQuestionIndex,
    Map<String, int>? selectedAnswers,
    bool? isIntro,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    QuizSubmissionResult? result,
    bool clearResult = false,
  }) {
    return QuizSessionState(
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      selectedAnswers: selectedAnswers ?? this.selectedAnswers,
      isIntro: isIntro ?? this.isIntro,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      result: clearResult ? null : (result ?? this.result),
    );
  }
}

/// Controller managing a child's interactive quiz session.
class QuizSessionNotifier extends Notifier<QuizSessionState> {
  @override
  QuizSessionState build() {
    return const QuizSessionState();
  }

  /// Begins the quiz from the intro screen.
  void startQuiz() {
    state = state.copyWith(
      isIntro: false,
      currentQuestionIndex: 0,
      clearError: true,
    );
  }

  /// Selects or updates the choice index for a question.
  void selectAnswer(String questionId, int choiceIndex) {
    final updated = Map<String, int>.from(state.selectedAnswers);
    updated[questionId] = choiceIndex;
    state = state.copyWith(selectedAnswers: updated, clearError: true);
  }

  /// Navigates to the next question if the current question has been answered.
  void nextQuestion(int totalQuestions) {
    if (state.currentQuestionIndex < totalQuestions - 1) {
      state = state.copyWith(
        currentQuestionIndex: state.currentQuestionIndex + 1,
        clearError: true,
      );
    }
  }

  /// Navigates to the previous question.
  void previousQuestion() {
    if (state.currentQuestionIndex > 0) {
      state = state.copyWith(
        currentQuestionIndex: state.currentQuestionIndex - 1,
        clearError: true,
      );
    }
  }

  /// Navigates directly to a specific question index.
  void goToQuestion(int index, int totalQuestions) {
    if (index >= 0 && index < totalQuestions) {
      state = state.copyWith(currentQuestionIndex: index, clearError: true);
    }
  }

  /// Restarts the quiz for a fresh local attempt.
  void retryQuiz() {
    state = const QuizSessionState(
      currentQuestionIndex: 0,
      selectedAnswers: {},
      isIntro: false,
      isSubmitting: false,
      errorMessage: null,
      result: null,
    );
  }

  /// Authoritatively submits quiz answers to the backend Cloud Function.
  Future<bool> submitQuiz({
    required String lessonId,
    required String quizId,
    required List<QuizQuestion> questions,
  }) async {
    if (state.isSubmitting) return false;

    // 1. Client-side completion validation
    for (final q in questions) {
      if (!state.selectedAnswers.containsKey(q.id)) {
        state = state.copyWith(
          errorMessage: 'يرجى الإجابة عن جميع الأسئلة قبل إرسال الاختبار.',
        );
        return false;
      }
    }

    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      final user = ref.read(authStateChangesProvider).asData?.value ??
          await ensureActiveUserSession(ref);
      if (user == null) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: 'يجب تسجيل الدخول لتقديم الاختبار وحفظ النتيجة.',
        );
        return false;
      }

      // 2. Precondition check: verify lesson video was watched
      final progressRepo = ref.read(learningProgressRepositoryProvider);
      final progress = await progressRepo.getProgress(user.uid, lessonId);
      if (progress == null || !progress.isVideoCompleted) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: 'يجب إكمال مشاهدة الدرس أولاً قبل تقديم الاختبار.',
        );
        return false;
      }

      // 2.1 Critical Durability & Remote Sync Assurance:
      // Guarantee that the canonical completed progress is written-through to Firestore
      // BEFORE invoking the Cloud Function.
      // The Cloud Function requires existingProgress.data()?.isVideoCompleted === true.
      // If local is completed, ensure remote progress reflects it now so server-side gate succeeds.
      await progressRepo.saveProgress(user.uid, progress);

      // 3. Dispatch to authoritative Cloud Function handler with idempotent submissionId
      final handler = ref.read(quizSubmissionHandlerProvider);
      final answersPayload = <String, int>{
        for (final entry in state.selectedAnswers.entries)
          entry.key: entry.value,
      };

      final submissionId =
          'sub_${quizId}_${lessonId}_${DateTime.now().millisecondsSinceEpoch}';

      final submissionResult = await handler(
        quizId: quizId,
        lessonId: lessonId,
        answers: answersPayload,
        submissionId: submissionId,
      );

      // 4. Hydrate local progress repository reactively
      await progressRepo.recordQuizResult(
        user.uid,
        lessonId,
        score: submissionResult.score,
      );

      // 5. Evaluate and persist newly earned achievements reactively
      await ref
          .read(achievementsEvaluationServiceProvider)
          .evaluateAndPersist();

      state = state.copyWith(
        isSubmitting: false,
        result: submissionResult,
        clearError: true,
      );
      return true;
    } on FirebaseFunctionsException catch (e) {
      String message = 'حدث خطأ أثناء تصحيح الاختبار.';
      if (isQuizOfflineOrNetworkError(e)) {
        message = kQuizOfflineErrorMessage;
      } else if (e.code == 'unauthenticated') {
        message = 'يجب تسجيل الدخول لتسجيل نتيجة الاختبار.';
      } else if (e.code == 'failed-precondition') {
        message = (e.message != null && !isTechnicalErrorMessage(e.message))
            ? e.message!
            : 'يجب إكمال مشاهدة الدرس أولاً قبل تقديم الاختبار.';
      } else if (e.code == 'not-found') {
        message = 'لم يتم العثور على مفتاح إجابات الاختبار.';
      } else if (e.message != null &&
          e.message!.isNotEmpty &&
          !isTechnicalErrorMessage(e.message)) {
        message = e.message!;
      }
      state = state.copyWith(isSubmitting: false, errorMessage: message);
      return false;
    } catch (e) {
      String message = 'حدث خطأ أثناء تصحيح الاختبار. يرجى المحاولة مرة أخرى.';
      if (isQuizOfflineOrNetworkError(e)) {
        message = kQuizOfflineErrorMessage;
      }
      state = state.copyWith(isSubmitting: false, errorMessage: message);
      return false;
    }
  }
}

/// Scoped session provider for the active quiz screen.
final quizSessionProvider =
    NotifierProvider.autoDispose<QuizSessionNotifier, QuizSessionState>(
      QuizSessionNotifier.new,
    );
