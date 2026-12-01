import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siyar_al_sahaba/features/learning/data/youtube_parser.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/lesson_publish_validator.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_children_learning_providers.dart';

class LearningLessonEditorDialog extends ConsumerStatefulWidget {
  final LearningLesson? initial;

  const LearningLessonEditorDialog({super.key, this.initial});

  static Future<void> show(BuildContext context, LearningLesson? initial) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => LearningLessonEditorDialog(initial: initial),
    );
  }

  @override
  ConsumerState<LearningLessonEditorDialog> createState() =>
      _LearningLessonEditorDialogState();
}

class _LearningLessonEditorDialogState
    extends ConsumerState<LearningLessonEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _idController;
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _youtubeUrlController;
  late final TextEditingController _thumbnailUrlController;
  late final TextEditingController _durationController;
  late final TextEditingController _ageMinController;
  late final TextEditingController _ageMaxController;
  late final TextEditingController _sortOrderController;

  String? _selectedCategoryId;
  String? _selectedQuizId;
  bool _isPublished = false;
  bool _isSaving = false;

  String? _parsedVideoId;

  bool get _isNew => widget.initial == null;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _idController = TextEditingController(text: init?.id ?? '');
    _titleController = TextEditingController(text: init?.title ?? '');
    _descController = TextEditingController(text: init?.description ?? '');
    _youtubeUrlController = TextEditingController(
      text:
          init?.youtubeUrl ??
          (init?.youtubeVideoId != null
              ? 'https://www.youtube.com/watch?v=${init!.youtubeVideoId}'
              : ''),
    );
    _thumbnailUrlController = TextEditingController(
      text: init?.thumbnailUrl ?? '',
    );
    _durationController = TextEditingController(
      text: init?.durationSeconds != null
          ? init!.durationSeconds.toString()
          : '',
    );
    _ageMinController = TextEditingController(
      text: (init?.ageMin ?? 6).toString(),
    );
    _ageMaxController = TextEditingController(
      text: (init?.ageMax ?? 10).toString(),
    );
    _sortOrderController = TextEditingController(
      text: (init?.sortOrder ?? 1).toString(),
    );

    _selectedCategoryId = init?.categoryId;
    _selectedQuizId = init?.quizId;
    _isPublished = init?.isPublished ?? false;

    _updateParsedVideoId(_youtubeUrlController.text);
    _youtubeUrlController.addListener(() {
      _updateParsedVideoId(_youtubeUrlController.text);
    });
  }

  void _updateParsedVideoId(String text) {
    final parsed = YouTubeParser.extractVideoId(text.trim());
    if (parsed != _parsedVideoId) {
      setState(() {
        _parsedVideoId = parsed;
        if (parsed != null && _thumbnailUrlController.text.trim().isEmpty) {
          _thumbnailUrlController.text = YouTubeParser.buildThumbnailUrl(
            parsed,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _youtubeUrlController.dispose();
    _thumbnailUrlController.dispose();
    _durationController.dispose();
    _ageMinController.dispose();
    _ageMaxController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_parsedVideoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('رابط يوتيوب غير صالح، يرجى التحقق من الرابط المدخل.'),
          backgroundColor: Color(0xFF96442E),
        ),
      );
      return;
    }

    final id = _idController.text.trim().isNotEmpty
        ? _idController.text.trim()
        : 'lesson_${DateTime.now().millisecondsSinceEpoch}';

    final ageMin = int.parse(_ageMinController.text.trim());
    final ageMax = int.parse(_ageMaxController.text.trim());

    final lessonCandidate = LearningLesson(
      id: id,
      title: _titleController.text.trim(),
      description: _descController.text.trim().isEmpty
          ? null
          : _descController.text.trim(),
      categoryId: _selectedCategoryId!,
      ageMin: ageMin,
      ageMax: ageMax,
      youtubeVideoId: _parsedVideoId!,
      youtubeUrl: _youtubeUrlController.text.trim(),
      thumbnailUrl: _thumbnailUrlController.text.trim().isEmpty
          ? YouTubeParser.buildThumbnailUrl(_parsedVideoId!)
          : _thumbnailUrlController.text.trim(),
      durationSeconds: int.tryParse(_durationController.text.trim()),
      sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 1,
      isPublished: _isPublished,
      quizId: _selectedQuizId,
    );

    // If publishing, perform strict validation before saving
    if (_isPublished) {
      final validation = await ref.read(
        lessonPublishValidationProvider(lessonCandidate).future,
      );
      if (!validation.canPublish) {
        if (!mounted) return;
        await _showPublishBlockedDialog(validation);
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      await ref
          .read(adminLearningLessonsProvider.notifier)
          .saveLesson(lessonCandidate);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isNew ? 'تمت إضافة الدرس بنجاح' : 'تم حفظ تعديلات الدرس بنجاح',
            ),
            backgroundColor: const Color(0xFF2E6B47),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حفظ الدرس: $e'),
            backgroundColor: const Color(0xFF96442E),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showPublishBlockedDialog(
    LessonPublishValidationResult validation,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFF96442E)),
            SizedBox(width: 8),
            Text(
              'لا يمكن نشر الدرس حالياً',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF96442E),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'يتطلب نشر الدرس استيفاء المعايير الإلزامية التالية:',
                style: TextStyle(fontSize: 13, color: Color(0xFF2E2012)),
              ),
              const SizedBox(height: 12),
              ...validation.checklist.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        item.isSatisfied
                            ? Icons.check_circle_outline
                            : Icons.cancel_outlined,
                        color: item.isSatisfied
                            ? const Color(0xFF2E6B47)
                            : const Color(0xFF96442E),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.labelAr,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: item.isSatisfied
                                ? FontWeight.normal
                                : FontWeight.bold,
                            color: item.isSatisfied
                                ? const Color(0xFF2E2012)
                                : const Color(0xFF96442E),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (validation.errorMessages.isNotEmpty) ...[
                const Divider(height: 24),
                const Text(
                  'أسباب التعذر:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Color(0xFF96442E),
                  ),
                ),
                const SizedBox(height: 4),
                ...validation.errorMessages.map(
                  (msg) => Text(
                    '• $msg',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF96442E),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB08A3E),
              foregroundColor: const Color(0xFF2E2012),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('حسناً، فهمت'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(adminLearningCategoriesProvider);
    final quizzesAsync = ref.watch(adminLearningQuizzesProvider);

    return AlertDialog(
      backgroundColor: const Color(0xFFFBF8F0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            _isNew ? Icons.video_call_outlined : Icons.edit_note_outlined,
            color: const Color(0xFFB08A3E),
          ),
          const SizedBox(width: 8),
          Text(
            _isNew ? 'إضافة درس تعليمي جديد' : 'تعديل بيانات الدرس',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E2012),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 600,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Lesson ID (auto or custom)
                if (_isNew)
                  TextFormField(
                    controller: _idController,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText:
                          'معرف الدرس (ID) - اتركه فارغاً للتوليد التلقائي',
                      hintText: 'e.g. elephant_story',
                      border: OutlineInputBorder(),
                    ),
                  )
                else
                  Text(
                    'معرف الدرس: ${_idController.text}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF5C4830),
                    ),
                  ),
                const SizedBox(height: 16),

                // Title
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'عنوان الدرس *',
                    hintText: 'مثال: قصة أصحاب الفيل للأطفال',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'عنوان الدرس مطلوب';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Description
                TextFormField(
                  controller: _descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'وصف الدرس التعليمي (اختياري)',
                    hintText: 'ما سيتعلمه الطفل من هذا المقطع...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Category & Quiz Dropdowns
                Row(
                  children: [
                    // Category
                    Expanded(
                      child: categoriesAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('خطأ: $e'),
                        data: (categories) {
                          if (_selectedCategoryId == null &&
                              categories.isNotEmpty) {
                            _selectedCategoryId = categories.first.id;
                          }
                          return DropdownButtonFormField<String>(
                            initialValue: _selectedCategoryId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'التصنيف *',
                              border: OutlineInputBorder(),
                            ),
                            items: categories.map((cat) {
                              return DropdownMenuItem<String>(
                                value: cat.id,
                                child: Text(
                                  cat.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => _selectedCategoryId = val);
                            },
                            validator: (v) =>
                                v == null ? 'يرجى اختيار تصنيف' : null,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Linked Quiz
                    Expanded(
                      child: quizzesAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('خطأ: $e'),
                        data: (quizzes) {
                          return DropdownButtonFormField<String?>(
                            initialValue: _selectedQuizId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'الاختبار المرتبط',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text(
                                  '(بدون اختبار حالياً)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ...quizzes.map((q) {
                                return DropdownMenuItem<String?>(
                                  value: q.id,
                                  child: Text(
                                    q.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }),
                            ],
                            onChanged: (val) {
                              setState(() => _selectedQuizId = val);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Age Range: Min & Max
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _ageMinController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'الحد الأدنى للعمر *',
                          hintText: 'مثال: 6',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          if (n == null || n <= 0) {
                            return 'أدخل عمراً صالحاً (> 0)';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _ageMaxController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'الحد الأقصى للعمر *',
                          hintText: 'مثال: 10',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          final min = int.tryParse(_ageMinController.text) ?? 0;
                          if (n == null || n < min) {
                            return 'يجب أن يكون أكبر أو يساوي الحد الأدنى ($min)';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // YouTube URL & Parsed Video ID Indicator
                TextFormField(
                  controller: _youtubeUrlController,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'رابط فيديو يوتيوب (YouTube URL) *',
                    hintText: 'https://www.youtube.com/watch?v=... أو https://youtu.be/...',
                    border: const OutlineInputBorder(),
                    suffixIcon: _parsedVideoId != null
                        ? const Icon(
                            Icons.check_circle,
                            color: Color(0xFF2E6B47),
                          )
                        : const Icon(
                            Icons.error_outline,
                            color: Color(0xFF96442E),
                          ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'رابط يوتيوب مطلوب';
                    }
                    if (_parsedVideoId == null) {
                      return 'معرف الفيديو غير صالح، يرجى إدخال رابط يوتيوب صحيح';
                    }
                    return null;
                  },
                ),
                if (_parsedVideoId != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E6B47).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'معرف الفيديو المعتمد: $_parsedVideoId',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF2E6B47),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Duration & Sort Order
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'المدة بالثواني (اختياري)',
                          hintText: 'مثال: 300 (خمس دقائق)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _sortOrderController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'الترتيب *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          if (n == null || n < 0) return 'أدخل رقماً موجباً';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Publish Status Switch
                Material(
                  color: _isPublished
                      ? const Color(0xFF2E6B47).withValues(alpha: 0.08)
                      : const Color(0xFFB08A3E).withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: _isPublished
                          ? const Color(0xFF2E6B47)
                          : const Color(0xFFB08A3E),
                    ),
                  ),
                  child: SwitchListTile(
                    title: Text(
                      _isPublished
                          ? 'الدرس منشور للأطفال'
                          : 'الدرس مسودة غير منشورة',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _isPublished
                            ? const Color(0xFF2E6B47)
                            : const Color(0xFF2E2012),
                      ),
                    ),
                    subtitle: Text(
                      _isPublished
                          ? 'يخضع لمعايير الجودة (١٠ أسئلة، يوتيوب صحيح، تصنيف نشط)'
                          : 'المسودة مرئية للإدارة فقط للإعداد والمراجعة',
                      style: const TextStyle(fontSize: 11),
                    ),
                    value: _isPublished,
                    activeThumbColor: const Color(0xFF2E6B47),
                    onChanged: (val) => setState(() => _isPublished = val),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFB08A3E),
            foregroundColor: const Color(0xFF2E2012),
          ),
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF2E2012),
                  ),
                )
              : Text(_isNew ? 'إضافة الدرس' : 'حفظ التعديلات'),
        ),
      ],
    );
  }
}
