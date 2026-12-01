import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

import '../admin_providers.dart';

/// Wisdom Lessons section.
class WisdomSection extends ConsumerWidget {
  const WisdomSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wisdomAsync = ref.watch(adminWisdomProvider);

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
                      'الدروس والعبر والتأملات (Wisdom Articles)',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'إدارة المقالات التربوية والتأملية المستفادة من سير الصحابة',
                      style: TextStyle(fontSize: 14, color: Color(0xFF5C4830)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB08A3E),
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: () => _openWisdomDialog(context, ref, null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة درس جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          wisdomAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل الدروس: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (articles) {
              if (articles.isEmpty) {
                return const Center(child: Text('لا توجد دروس مضافة.'));
              }

              return Column(
                children: articles.map((w) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF8F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE0D3BC)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: const Color(0xFF2E6B47),
                                  child: Text(
                                    w.numberBadge,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  w.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2E2012),
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Color(0xFF5C4830),
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      _openWisdomDialog(context, ref, w),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Color(0xFF96442E),
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      _handleDelete(context, ref, w),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          w.body,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF5C4830),
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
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
    WisdomArticle w,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: const Text('تأكيد حذف الدرس'),
        content: Text('هل أنت متأكد من حذف درس "${w.title}" (${w.id})؟'),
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
      await ref.read(adminWisdomProvider.notifier).deleteWisdom(w.id);
    }
  }

  void _openWisdomDialog(
    BuildContext context,
    WidgetRef ref,
    WisdomArticle? initial,
  ) {
    final isNew = initial == null;
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController(text: initial?.id ?? '');
    final badgeController = TextEditingController(
      text: initial?.numberBadge ?? '١',
    );
    final titleController = TextEditingController(text: initial?.title ?? '');
    final bodyController = TextEditingController(text: initial?.body ?? '');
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
            isNew ? 'إضافة درس جديد' : 'تعديل الدرس: ${initial.title}',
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
                              labelText: 'المعرّف (ID)',
                              hintText: 'e.g. wisdom-01',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isEmpty) {
                                return 'معرّف الدرس مطلوب';
                              }
                              if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(v)) {
                                return 'يجب أن يحتوي فقط على أحرف إنجليزية وأرقام و_ -';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 120,
                          child: TextFormField(
                            controller: badgeController,
                            decoration: const InputDecoration(
                              labelText: 'شارة الترقيم',
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.isEmpty) {
                                return 'شارة الترقيم مطلوبة';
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
                        labelText: 'عنوان الدرس',
                        hintText: 'e.g. الثبات على الحق',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'عنوان الدرس مطلوب';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: bodyController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'نص التأمل والدرس',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'نص التأمل والدرس مطلوب';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: sortController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'ترتيب العرض',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'ترتيب العرض مطلوب';
                        }
                        final parsed = int.tryParse(v);
                        if (parsed == null || parsed < 1) {
                          return 'الترتيب يجب أن يكون عدداً صحيحاً موجباً (1 فأكثر)';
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
                      if (!formKey.currentState!.validate()) {
                        return;
                      }

                      setDialogState(() {
                        isSaving = true;
                      });

                      try {
                        final item = WisdomArticle(
                          id: idController.text.trim(),
                          numberBadge: badgeController.text.trim(),
                          title: titleController.text.trim(),
                          body: bodyController.text.trim(),
                          sortOrder: int.parse(sortController.text.trim()),
                          updatedAt: DateTime.now().toUtc(),
                        );
                        await ref
                            .read(adminWisdomProvider.notifier)
                            .saveWisdom(item);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      } finally {
                        if (ctx.mounted) {
                          setDialogState(() {
                            isSaving = false;
                          });
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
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
