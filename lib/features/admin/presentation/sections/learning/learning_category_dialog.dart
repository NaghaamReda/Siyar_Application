import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_children_learning_providers.dart';

class LearningCategoryDialog extends ConsumerStatefulWidget {
  final LearningCategory? initial;

  const LearningCategoryDialog({super.key, this.initial});

  static Future<void> show(BuildContext context, LearningCategory? initial) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => LearningCategoryDialog(initial: initial),
    );
  }

  @override
  ConsumerState<LearningCategoryDialog> createState() =>
      _LearningCategoryDialogState();
}

class _LearningCategoryDialogState
    extends ConsumerState<LearningCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _idController;
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _sortOrderController;
  bool _isActive = true;
  bool _isSaving = false;

  bool get _isNew => widget.initial == null;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _idController = TextEditingController(text: init?.id ?? '');
    _nameController = TextEditingController(text: init?.name ?? '');
    _descController = TextEditingController(text: init?.description ?? '');
    _sortOrderController = TextEditingController(
      text: (init?.sortOrder ?? 1).toString(),
    );
    _isActive = init?.isActive ?? true;
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _descController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final category = LearningCategory(
        id: _idController.text.trim(),
        name: _nameController.text.trim(),
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 1,
        isActive: _isActive,
      );

      await ref
          .read(adminLearningCategoriesProvider.notifier)
          .saveCategory(category);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isNew ? 'تمت إضافة التصنيف بنجاح' : 'تم تعديل التصنيف بنجاح',
            ),
            backgroundColor: const Color(0xFF2E6B47),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حفظ التصنيف: $e'),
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
    return AlertDialog(
      backgroundColor: const Color(0xFFFBF8F0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            _isNew ? Icons.add_circle_outline : Icons.edit_outlined,
            color: const Color(0xFFB08A3E),
          ),
          const SizedBox(width: 8),
          Text(
            _isNew ? 'إضافة تصنيف تعليمي جديد' : 'تعديل التصنيف التعليمي',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E2012),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category ID
                TextFormField(
                  controller: _idController,
                  enabled: _isNew,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'معرّف التصنيف (ID) *',
                    hintText: 'e.g. quran_stories',
                    helperText: _isNew
                        ? 'معرف لاتيني فريد لا يمكن تعديله لاحقاً'
                        : 'معرف التصنيف ثابت لحفظ سلامة المراجع',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'معرّف التصنيف مطلوب';
                    }
                    if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(v.trim())) {
                      return 'يجب أن يحتوي فقط على أحرف إنجليزية صغيرة وأرقام و_ -';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Category Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم التصنيف *',
                    hintText: 'مثال: قصص القرآن للأطفال',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'اسم التصنيف مطلوب';
                    }
                    if (v.trim().length > 64) {
                      return 'اسم التصنيف لا يتجاوز 64 حرفاً';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Description
                TextFormField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'الوصف التعليمي (اختياري)',
                    hintText: 'نبذة عن محتوى هذا المسار التعليمي...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Sort Order & Active Switch
                Row(
                  children: [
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
                          if (n == null || n < 0) {
                            return 'أدخل رقماً صحيحاً موجباً';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SwitchListTile(
                        title: const Text(
                          'نشط ومتاح',
                          style: TextStyle(fontSize: 13),
                        ),
                        value: _isActive,
                        activeThumbColor: const Color(0xFFB08A3E),
                        onChanged: (val) => setState(() => _isActive = val),
                      ),
                    ),
                  ],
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
              : Text(_isNew ? 'إضافة التصنيف' : 'حفظ التعديلات'),
        ),
      ],
    );
  }
}
