import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';

import '../admin_providers.dart';

/// Timeline milestones management section.
class TimelineSection extends ConsumerWidget {
  const TimelineSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timelineAsync = ref.watch(adminTimelineProvider);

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
                      'الخط الزمني والمعالم التاريخية (Timeline)',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'محطات العصر النبوي والخلافة الراشدة (14 محطة تاريخية)',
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
                onPressed: () => _openTimelineDialog(context, ref, null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة محطة جديدة',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          timelineAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل الخط الزمني: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (events) {
              if (events.isEmpty) {
                return const Center(child: Text('لا توجد محطات مسجلة.'));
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
                      columnSpacing: 16,
                      headingRowColor: WidgetStateProperty.all(
                        const Color(0xFFE9DCC0).withValues(alpha: 0.6),
                      ),
                      columns: const [
                        DataColumn(label: Text('الترتيب')),
                        DataColumn(label: Text('السنة / الشارة')),
                        DataColumn(label: Text('عنوان المحطة')),
                        DataColumn(label: Text('بيان الحدث')),
                        DataColumn(label: Text('إجراءات')),
                      ],
                      rows: events.map((ev) {
                        return DataRow(
                          cells: [
                            DataCell(Text('${ev.sortOrder}')),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF38607A)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  ev.badge,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF38607A),
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                ev.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E2012),
                                ),
                              ),
                            ),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 380,
                                ),
                                child: Text(
                                  ev.description,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                  style: const TextStyle(fontSize: 12),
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
                                    onPressed: () =>
                                        _openTimelineDialog(context, ref, ev),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Color(0xFF96442E),
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _handleDelete(context, ref, ev),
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
    TimelineEvent ev,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: const Text('تأكيد حذف المحطة الزمنية'),
        content: Text('هل أنت متأكد من حذف محطة "${ev.title}" (${ev.id})؟'),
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
      await ref.read(adminTimelineProvider.notifier).deleteTimeline(ev.id);
    }
  }

  void _openTimelineDialog(
    BuildContext context,
    WidgetRef ref,
    TimelineEvent? initial,
  ) {
    final isNew = initial == null;
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController(text: initial?.id ?? '');
    final yearCEController = TextEditingController(
      text: (initial?.yearCE ?? 622).toString(),
    );
    final yearAHController = TextEditingController(
      text: initial?.yearAH?.toString() ?? '',
    );
    final badgeController = TextEditingController(
      text: initial?.badge ?? '١هـ / ٦٢٢م',
    );
    final tagController = TextEditingController(
      text: initial?.datetimeTag ?? '0622',
    );
    final titleController = TextEditingController(text: initial?.title ?? '');
    final descController = TextEditingController(
      text: initial?.description ?? '',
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
            isNew ? 'إضافة محطة جديدة' : 'تعديل المحطة: ${initial.title}',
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
                              hintText: 'e.g. event-01',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isEmpty) {
                                return 'معرّف المحطة مطلوب';
                              }
                              if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(v)) {
                                return 'أحرف وأرقام فقط';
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: yearCEController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'السنة الميلادية (CE) *',
                            ),
                            validator: (val) {
                              final n = int.tryParse(val?.trim() ?? '');
                              if (n == null) {
                                return 'سنة ميلادية صحيحة مطلوبة';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: yearAHController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'السنة الهجرية (AH)',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isNotEmpty) {
                                final n = int.tryParse(v);
                                if (n == null || n < 0) {
                                  return 'سنة هجرية (٠+)';
                                }
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: badgeController,
                            decoration: const InputDecoration(
                              labelText: 'نص الشارة المعروضة *',
                              hintText: 'e.g. ١هـ / ٦٢٢م',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isEmpty) {
                                return 'نص الشارة مطلوب';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 120,
                          child: TextFormField(
                            controller: tagController,
                            decoration: const InputDecoration(
                              labelText: 'وسم التاريخ *',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isEmpty) {
                                return 'وسم التاريخ مطلوب';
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
                        labelText: 'عنوان المحطة *',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'عنوان المحطة مطلوب';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'شرح وتفصيل الحدث *',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'شرح وتفصيل الحدث مطلوب';
                        }
                        return null;
                      },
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
                        final ev = TimelineEvent(
                          id: idController.text.trim(),
                          yearCE: int.parse(yearCEController.text.trim()),
                          yearAH: yearAHController.text.trim().isEmpty
                              ? null
                              : int.tryParse(yearAHController.text.trim()),
                          badge: badgeController.text.trim(),
                          datetimeTag: tagController.text.trim(),
                          title: titleController.text.trim(),
                          description: descController.text.trim(),
                          sortOrder: int.parse(sortController.text.trim()),
                          updatedAt: DateTime.now().toUtc(),
                        );
                        await ref
                            .read(adminTimelineProvider.notifier)
                            .saveTimeline(ev);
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
