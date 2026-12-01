import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';

import '../admin_providers.dart';
import '../../domain/admin_exceptions.dart';
import '../widgets/referential_error_dialog.dart';

/// Bibliography Reference Works section.
class ReferencesSection extends ConsumerWidget {
  const ReferencesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final referencesAsync = ref.watch(adminReferencesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المراجع والمصادر التوثيقية (Bibliography Works)',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'أمهات كتب التراجم والسير النبوية العشرة المعتمدة في توثيق الروايات',
                      style: TextStyle(fontSize: 14, color: Color(0xFF5C4830)),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB08A3E),
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: () => _openReferenceDialog(context, ref, null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة مرجع جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          referencesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل المراجع: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (refs) {
              if (refs.isEmpty) {
                return const Center(child: Text('لا توجد مراجع مسجلة.'));
              }

              return Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFBF8F0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE0D3BC)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 20,
                      headingRowColor: WidgetStateProperty.all(
                        const Color(0xFFE9DCC0).withValues(alpha: 0.6),
                      ),
                      columns: const [
                        DataColumn(label: Text('الترتيب')),
                        DataColumn(label: Text('المعرّف')),
                        DataColumn(label: Text('اسم الكتاب / المصدر')),
                        DataColumn(label: Text('المؤلف / المحقق')),
                        DataColumn(label: Text('سنة الوفاة')),
                        DataColumn(label: Text('إجراءات')),
                      ],
                      rows: refs.map((refItem) {
                        return DataRow(
                          cells: [
                            DataCell(Text('${refItem.sortOrder}')),
                            DataCell(
                              Text(
                                refItem.id,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5C4830),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                refItem.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E2012),
                                ),
                              ),
                            ),
                            DataCell(Text(refItem.author)),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF854B20)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  refItem.deathYear,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF854B20),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Color(0xFF5C4830),
                                      size: 20,
                                    ),
                                    onPressed: () => _openReferenceDialog(
                                      context,
                                      ref,
                                      refItem,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Color(0xFF96442E),
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _handleDelete(context, ref, refItem),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    ReferenceWork refItem,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: const Text('تأكيد حذف المرجع'),
        content: Text(
          'هل أنت متأكد من حذف المرجع "${refItem.title}" (${refItem.id})؟\nسيتم التحقق تلقائياً من عدم وجود استشهادات مرتبطة به في أي سيرة.',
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
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref
            .read(adminReferencesProvider.notifier)
            .deleteReference(refItem.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم حذف المرجع "${refItem.title}" بنجاح.'),
              backgroundColor: const Color(0xFF2E6B47),
            ),
          );
        }
      } on ReferentialIntegrityException catch (e) {
        if (context.mounted) {
          await ReferentialErrorDialog.show(context, e);
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل حذف المرجع: $e'),
              backgroundColor: const Color(0xFF96442E),
            ),
          );
        }
      }
    }
  }

  void _openReferenceDialog(
    BuildContext context,
    WidgetRef ref,
    ReferenceWork? initial,
  ) {
    final isNew = initial == null;
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController(text: initial?.id ?? '');
    final titleController = TextEditingController(text: initial?.title ?? '');
    final authorController = TextEditingController(text: initial?.author ?? '');
    final deathYearController = TextEditingController(
      text: initial?.deathYear ?? 'ت ٢١٨هـ',
    );
    final deathYearAHController = TextEditingController(
      text: (initial?.deathYearAH ?? 218).toString(),
    );
    final sortController = TextEditingController(
      text: (initial?.sortOrder ?? 1).toString(),
    );
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFFFBF8F0),
          title: Text(
            isNew ? 'إضافة مرجع جديد' : 'تعديل المرجع: ${initial.title}',
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: idController,
                            enabled: isNew,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                              labelText: 'المعرّف (ID) *',
                              hintText: 'e.g. ref-01',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isEmpty) {
                                return 'معرّف المرجع مطلوب';
                              }
                              if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(v)) {
                                return 'يجب أن يحتوي على أحرف وأرقام فقط';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 100,
                          child: TextFormField(
                            controller: sortController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'الترتيب *',
                            ),
                            validator: (val) {
                              final n = int.tryParse(val?.trim() ?? '');
                              if (n == null || n < 1) {
                                return 'رقم (١+)';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'عنوان الكتاب / المصدر *',
                        hintText: 'e.g. السيرة النبوية',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'عنوان الكتاب أو المصدر مطلوب';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: authorController,
                      decoration: const InputDecoration(
                        labelText: 'المؤلف / المحقق *',
                        hintText: 'e.g. ابن هشام عبد الملك',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'اسم المؤلف أو المحقق مطلوب';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: deathYearController,
                            decoration: const InputDecoration(
                              labelText: 'سنة الوفاة (للعرض)',
                              hintText: 'e.g. ت ٢١٨هـ',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 130,
                          child: TextFormField(
                            controller: deathYearAHController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'الوفاة رقماً (AH) *',
                            ),
                            validator: (val) {
                              final n = int.tryParse(val?.trim() ?? '');
                              if (n == null || n < 0) {
                                return 'سنة صحيحة (٠+)';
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
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E6B47),
                foregroundColor: Colors.white,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      try {
                        final reference = ReferenceWork(
                          id: idController.text.trim(),
                          title: titleController.text.trim(),
                          author: authorController.text.trim(),
                          deathYear: deathYearController.text.trim(),
                          deathYearAH: int.parse(
                            deathYearAHController.text.trim(),
                          ),
                          sortOrder: int.parse(sortController.text.trim()),
                          updatedAt: DateTime.now().toUtc(),
                        );
                        await ref
                            .read(adminReferencesProvider.notifier)
                            .saveReference(reference);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => isSaving = false);
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text('حدث خطأ أثناء الحفظ: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}
