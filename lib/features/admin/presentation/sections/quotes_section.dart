import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';

import '../admin_providers.dart';

/// Hero Carousel Quotes section.
class QuotesSection extends ConsumerWidget {
  const QuotesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotesAsync = ref.watch(adminQuotesProvider);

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
                      'الشواهد والأقوال النبوية (Hero Carousel)',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'إدارة الأحاديث الشريفة والآيات المعروضة في شريط الواجهة الرئيسية',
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
                onPressed: () => _openQuoteDialog(context, ref, null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة شاهد جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          quotesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل الشواهد: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (quotes) {
              if (quotes.isEmpty) {
                return const Center(child: Text('لا توجد شواهد مضافة.'));
              }

              return Column(
                children: quotes.map((q) {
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB08A3E)
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    q.id,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'monospace',
                                      color: Color(0xFF8A6B2D),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'ترتيب العرض: ${q.sortOrder}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF5C4830),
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
                                      _openQuoteDialog(context, ref, q),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Color(0xFF96442E),
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      _handleDelete(context, ref, q),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '« ${q.text} »',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E2012),
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'المصدر: ${q.source}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8A6B2D),
                            fontStyle: FontStyle.italic,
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
    Quote q,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: const Text('تأكيد حذف الشاهد'),
        content: Text('هل أنت متأكد من حذف هذا الشاهد (${q.id})؟'),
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
      await ref.read(adminQuotesProvider.notifier).deleteQuote(q.id);
    }
  }

  void _openQuoteDialog(BuildContext context, WidgetRef ref, Quote? initial) {
    final isNew = initial == null;
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController(text: initial?.id ?? '');
    final textController = TextEditingController(text: initial?.text ?? '');
    final sourceController = TextEditingController(text: initial?.source ?? '');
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
            isNew ? 'إضافة شاهد جديد' : 'تعديل الشاهد: ${initial.id}',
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
                    TextFormField(
                      controller: idController,
                      enabled: isNew,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'المعرّف الكنسي (ID)',
                        hintText: 'e.g. quote-01',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'معرّف الشاهد مطلوب';
                        }
                        if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(v)) {
                          return 'يجب أن يحتوي فقط على أحرف إنجليزية وأرقام و_ -';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: textController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'نص الحديث أو الآية الشريفة',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'نص الشاهد مطلوب ولا يمكن أن يكون فارغاً';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: sourceController,
                      decoration: const InputDecoration(
                        labelText: 'المصدر أو التخريج',
                        hintText: 'e.g. متفق عليه — البخاري ومسلم',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'المصدر أو التخريج مطلوب';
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
                        final quote = Quote(
                          id: idController.text.trim(),
                          text: textController.text.trim(),
                          source: sourceController.text.trim(),
                          sortOrder: int.parse(sortController.text.trim()),
                          updatedAt: DateTime.now().toUtc(),
                        );
                        await ref
                            .read(adminQuotesProvider.notifier)
                            .saveQuote(quote);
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
