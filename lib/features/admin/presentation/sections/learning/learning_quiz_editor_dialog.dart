import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/learning/domain/quiz_question.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_children_learning_providers.dart';

/// Modal dialog for creating or editing a LearningQuiz and managing its questions.
class LearningQuizEditorDialog extends ConsumerStatefulWidget {
  final LearningQuiz? initialQuiz;
  final LearningLesson? linkedLesson;

  const LearningQuizEditorDialog({
    super.key,
    this.initialQuiz,
    this.linkedLesson,
  });

  static Future<void> show(
    BuildContext context, {
    LearningQuiz? initialQuiz,
    LearningLesson? linkedLesson,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => LearningQuizEditorDialog(
        initialQuiz: initialQuiz,
        linkedLesson: linkedLesson,
      ),
    );
  }

  @override
  ConsumerState<LearningQuizEditorDialog> createState() =>
      _LearningQuizEditorDialogState();
}

class _LearningQuizEditorDialogState
    extends ConsumerState<LearningQuizEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _idController;
  late final TextEditingController _titleController;
  late final TextEditingController _passingScoreController;
  String? _selectedLessonId;

  bool _isSaving = false;
  bool get _isNew => widget.initialQuiz == null;

  @override
  void initState() {
    super.initState();
    final init = widget.initialQuiz;
    _idController = TextEditingController(text: init?.id ?? '');
    _titleController = TextEditingController(text: init?.title ?? '');
    _passingScoreController = TextEditingController(
      text: (init?.passingScore ?? 7).toString(),
    );
    _selectedLessonId = init?.lessonId ?? widget.linkedLesson?.id;

    if (_isNew && _selectedLessonId != null && _titleController.text.isEmpty) {
      _titleController.text =
          'اختبار: ${widget.linkedLesson?.title ?? "الدرس"}';
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _titleController.dispose();
    _passingScoreController.dispose();
    super.dispose();
  }

  Future<void> _saveQuiz() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLessonId == null || _selectedLessonId!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار الدرس المرتبط بالاختبار')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final quizId = _idController.text.trim();
      final quiz = LearningQuiz(
        id: quizId,
        lessonId: _selectedLessonId!.trim(),
        title: _titleController.text.trim(),
        passingScore: int.tryParse(_passingScoreController.text.trim()) ?? 7,
      );

      await ref.read(adminLearningQuizzesProvider.notifier).saveQuiz(quiz);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isNew ? 'تم إنشاء الاختبار بنجاح' : 'تم حفظ تعديلات الاختبار',
            ),
            backgroundColor: const Color(0xFF2E6B47),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حفظ الاختبار: $e'),
            backgroundColor: const Color(0xFF96442E),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessonsAsync = ref.watch(adminLearningLessonsProvider);
    final quizId = widget.initialQuiz?.id;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: const Color(0xFFFBF8F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850, maxHeight: 850),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB08A3E).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.quiz_outlined,
                        color: Color(0xFFB08A3E),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isNew
                                ? 'إنشاء اختبار جديد'
                                : 'تعديل الاختبار والأسئلة',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2E2012),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'يتطلب نشر الدرس وجود اختبار يحتوي على ١٠ أسئلة بالضبط من ٤ خيارات.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF5C4830),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFE0D3BC)),

                // Body
                Expanded(
                  child: SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Metadata Card
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE0D3BC),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'بيانات الاختبار الأساسية',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2E2012),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        controller: _idController,
                                        enabled: _isNew,
                                        decoration: const InputDecoration(
                                          labelText: 'معرّف الاختبار (ID)*',
                                          hintText: 'quiz-001',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                        ),
                                        validator: (val) {
                                          if (val == null ||
                                              val.trim().isEmpty) {
                                            return 'معرف الاختبار مطلوب';
                                          }
                                          if (val.trim().length < 3) {
                                            return 'المعرف يجب ألا يقل عن ٣ أحرف';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 3,
                                      child: TextFormField(
                                        controller: _titleController,
                                        decoration: const InputDecoration(
                                          labelText: 'عنوان الاختبار*',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                        ),
                                        validator: (val) =>
                                            val == null || val.trim().isEmpty
                                            ? 'العنوان مطلوب'
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    // Linked Lesson Dropdown
                                    Expanded(
                                      flex: 3,
                                      child: lessonsAsync.when(
                                        data: (lessons) {
                                          return DropdownButtonFormField<
                                            String
                                          >(
                                            initialValue: _selectedLessonId,
                                            isExpanded: true,
                                            decoration: const InputDecoration(
                                              labelText: 'الدرس المرتبط*',
                                              isDense: true,
                                              border: OutlineInputBorder(),
                                            ),
                                            items: lessons.map((l) {
                                              return DropdownMenuItem(
                                                value: l.id,
                                                child: Text(
                                                  '${l.title} (${l.id})',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: (val) {
                                              setState(
                                                () => _selectedLessonId = val,
                                              );
                                            },
                                            validator: (val) =>
                                                val == null || val.isEmpty
                                                ? 'الدرس المرتبط مطلوب'
                                                : null,
                                          );
                                        },
                                        loading: () =>
                                            const LinearProgressIndicator(),
                                        error: (err, _) => Text('خطأ: $err'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Passing Score
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        controller: _passingScoreController,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'درجة النجاح (من ١٠)',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                        ),
                                        validator: (val) {
                                          if (val == null || val.trim().isEmpty) {
                                            return null;
                                          }
                                          final n = int.tryParse(val.trim());
                                          if (n == null || n < 1 || n > 10) {
                                            return 'بين ١ و ١٠';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Questions Management Section (available if editing an existing quiz)
                          if (!_isNew && quizId != null) ...[
                            _QuizQuestionsEditorView(quizId: quizId),
                          ] else ...[
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFB08A3E)
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFB08A3E)
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: Color(0xFFB08A3E),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'احفظ بيانات الاختبار الأساسية أولاً لتتمكن من إضافة وتعديل الأسئلة الـ ١٠ المرتبطة به.',
                                      style: TextStyle(
                                        color: Color(0xFF2E2012),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                const Divider(height: 24, color: Color(0xFFE0D3BC)),

                // Footer Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('إلغاء'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB08A3E),
                        foregroundColor: const Color(0xFF2E2012),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      onPressed: _isSaving ? null : _saveQuiz,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check, size: 18),
                      label: Text(
                        _isNew ? 'إنشاء الاختبار' : 'حفظ بيانات الاختبار',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Inner widget displaying and managing the list of questions for a specific quiz.
class _QuizQuestionsEditorView extends ConsumerWidget {
  final String quizId;

  const _QuizQuestionsEditorView({required this.quizId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionsAsync = ref.watch(adminQuizQuestionsProvider(quizId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'أسئلة الاختبار (مطلوب ١٠ أسئلة)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E2012),
                  ),
                ),
                questionsAsync.maybeWhen(
                  data: (questions) => Text(
                    'العدد الحالي: ${questions.length} / ١٠ أسئلة ${questions.length == 10 ? "✓ (جاهز للنشر)" : "✗ (غير مكتمل)"}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: questions.length == 10
                          ? const Color(0xFF2E6B47)
                          : const Color(0xFF96442E),
                    ),
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E2012),
                foregroundColor: const Color(0xFFFBF8F0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
              ),
              onPressed: () => _openQuestionDialog(context, ref, null),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('إضافة سؤال جديد'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        questionsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
            ),
          ),
          error: (err, _) => Text(
            'فشل تحميل الأسئلة: $err',
            style: const TextStyle(color: Color(0xFF96442E)),
          ),
          data: (questions) {
            if (questions.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE0D3BC)),
                ),
                child: const Text(
                  'لم يتم إضافة أي أسئلة لهذا الاختبار بعد.\nاضغط على "إضافة سؤال جديد" لبدء الإعداد.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF5C4830)),
                ),
              );
            }

            return ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: questions.length,
              onReorderItem: (oldIndex, newIndex) async {
                final mutableList = List<QuizQuestion>.from(questions);
                final moved = mutableList.removeAt(oldIndex);
                mutableList.insert(newIndex, moved);

                final orderedIds = mutableList.map((q) => q.id).toList();
                await ref
                    .read(adminQuizQuestionOpsProvider)
                    .reorderQuestions(quizId, orderedIds);
              },
              itemBuilder: (context, index) {
                final q = questions[index];
                return Card(
                  key: ValueKey(q.id),
                  margin: const EdgeInsets.only(bottom: 8),
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFFE0D3BC)),
                  ),
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: const Color(0xFFE9DCC0),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E2012),
                        ),
                      ),
                    ),
                    title: Text(
                      q.questionText,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                    subtitle: Text(
                      'الإجابة الصحيحة: ${q.correctChoiceText ?? "غير محددة"}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF2E6B47),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.edit,
                            size: 18,
                            color: Color(0xFFB08A3E),
                          ),
                          onPressed: () => _openQuestionDialog(context, ref, q),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Color(0xFF96442E),
                          ),
                          onPressed: () =>
                              _confirmDeleteQuestion(context, ref, q),
                        ),
                        const Icon(
                          Icons.drag_indicator,
                          color: Color(0xFF8C7A6B),
                        ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'الخيارات الأربعة:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            for (int i = 0; i < q.choices.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  children: [
                                    Icon(
                                      i == q.correctChoiceIndex
                                          ? Icons.check_circle
                                          : Icons.radio_button_unchecked,
                                      size: 16,
                                      color: i == q.correctChoiceIndex
                                          ? const Color(0xFF2E6B47)
                                          : const Color(0xFF8C7A6B),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      q.choices[i],
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: i == q.correctChoiceIndex
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: i == q.correctChoiceIndex
                                            ? const Color(0xFF2E6B47)
                                            : const Color(0xFF2E2012),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (q.explanation != null &&
                                q.explanation!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF2E7CF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'الشرح التعليمي: ${q.explanation!}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF5C4830),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  void _openQuestionDialog(
    BuildContext context,
    WidgetRef ref,
    QuizQuestion? initial,
  ) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) =>
          _QuestionEditorDialog(quizId: quizId, initialQuestion: initial),
    );
  }

  Future<void> _confirmDeleteQuestion(
    BuildContext context,
    WidgetRef ref,
    QuizQuestion question,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف السؤال'),
          content: Text(
            'هل أنت متأكد من رغبتك في حذف السؤال: "${question.questionText}"؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF96442E),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await ref
          .read(adminQuizQuestionOpsProvider)
          .deleteQuestion(quizId, question.id);
    }
  }
}

/// Dialog to Add/Edit an individual QuizQuestion with 4 choices.
class _QuestionEditorDialog extends ConsumerStatefulWidget {
  final String quizId;
  final QuizQuestion? initialQuestion;

  const _QuestionEditorDialog({required this.quizId, this.initialQuestion});

  @override
  ConsumerState<_QuestionEditorDialog> createState() =>
      _QuestionEditorDialogState();
}

class _QuestionEditorDialogState extends ConsumerState<_QuestionEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _idController;
  late final TextEditingController _questionTextController;
  late final List<TextEditingController> _choiceControllers;
  late final TextEditingController _explanationController;
  late final TextEditingController _sortOrderController;

  int _correctChoiceIndex = 0;
  bool _isSaving = false;
  bool get _isNew => widget.initialQuestion == null;

  @override
  void initState() {
    super.initState();
    final init = widget.initialQuestion;
    _idController = TextEditingController(
      text: init?.id ?? 'q-${DateTime.now().millisecondsSinceEpoch}',
    );
    _questionTextController = TextEditingController(
      text: init?.questionText ?? '',
    );

    _choiceControllers = List.generate(4, (i) {
      final text = (init != null && i < init.choices.length)
          ? init.choices[i]
          : '';
      return TextEditingController(text: text);
    });

    _explanationController = TextEditingController(
      text: init?.explanation ?? '',
    );
    _sortOrderController = TextEditingController(
      text: (init?.sortOrder ?? 0).toString(),
    );
    _correctChoiceIndex = init?.correctChoiceIndex ?? 0;
  }

  @override
  void dispose() {
    _idController.dispose();
    _questionTextController.dispose();
    for (final c in _choiceControllers) {
      c.dispose();
    }
    _explanationController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  Future<void> _saveQuestion() async {
    if (!_formKey.currentState!.validate()) return;

    // Check for duplicate choices
    final choices = _choiceControllers.map((c) => c.text.trim()).toList();
    final set = choices.toSet();
    if (set.length != choices.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب أن تكون الخيارات الأربعة متمايزة دون تكرار'),
          backgroundColor: Color(0xFF96442E),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final question = QuizQuestion(
        id: _idController.text.trim(),
        quizId: widget.quizId,
        questionText: _questionTextController.text.trim(),
        choices: choices,
        correctChoiceIndex: _correctChoiceIndex,
        explanation: _explanationController.text.trim().isEmpty
            ? null
            : _explanationController.text.trim(),
        sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 0,
      );

      await ref
          .read(adminQuizQuestionOpsProvider)
          .saveQuestion(widget.quizId, question);

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حفظ السؤال: $e'),
            backgroundColor: const Color(0xFF96442E),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: const Color(0xFFFBF8F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 750),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isNew ? 'إضافة سؤال جديد' : 'تعديل السؤال',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 20, color: Color(0xFFE0D3BC)),

                Expanded(
                  child: SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _questionTextController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'نص السؤال*',
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                ? 'نص السؤال مطلوب'
                                : null,
                          ),
                          const SizedBox(height: 16),

                          const Text(
                            'الخيارات الأربعة (حدد الإجابة الصحيحة):',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF2E2012),
                            ),
                          ),
                          const SizedBox(height: 8),

                          RadioGroup<int>(
                            groupValue: _correctChoiceIndex,
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _correctChoiceIndex = val);
                              }
                            },
                            child: Column(
                              children: [
                                for (int i = 0; i < 4; i++) ...[
                                  Row(
                                    children: [
                                      Radio<int>(
                                        value: i,
                                        activeColor: const Color(0xFF2E6B47),
                                      ),
                                      Expanded(
                                        child: TextFormField(
                                          controller: _choiceControllers[i],
                                          decoration: InputDecoration(
                                            labelText: 'الخيار ${i + 1}*',
                                            isDense: true,
                                            border: const OutlineInputBorder(),
                                            suffixIcon: _correctChoiceIndex == i
                                                ? const Tooltip(
                                                    message: 'الإجابة الصحيحة',
                                                    child: Icon(
                                                      Icons.check_circle,
                                                      color: Color(0xFF2E6B47),
                                                    ),
                                                  )
                                                : null,
                                          ),
                                          validator: (val) =>
                                              val == null || val.trim().isEmpty
                                              ? 'الخيار مطلوب'
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _explanationController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'شرح تعليمي توضيحي (اختياري)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const Divider(height: 20, color: Color(0xFFE0D3BC)),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('إلغاء'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB08A3E),
                        foregroundColor: const Color(0xFF2E2012),
                      ),
                      onPressed: _isSaving ? null : _saveQuestion,
                      child: Text(_isNew ? 'إضافة السؤال' : 'حفظ التعديلات'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
