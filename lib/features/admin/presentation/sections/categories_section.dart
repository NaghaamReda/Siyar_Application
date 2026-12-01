import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';

import '../admin_providers.dart';

import 'package:siyar_al_sahaba/features/admin/domain/admin_exceptions.dart';

import '../widgets/referential_error_dialog.dart';

/// Categories management section.
class CategoriesSection extends ConsumerWidget {
  const CategoriesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(adminCategoriesProvider);
    final isNarrow = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 16 : 24,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'إدارة التصنيفات والطبقات',
                    style: TextStyle(
                      fontSize: isNarrow ? 20 : 24,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'طبقات الصحابة (الخلفاء، المهاجرون، الأنصار، القادة، الفقهاء، أمهات المؤمنين والصحابيات)',
                    style: TextStyle(fontSize: 14, color: context.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.goldColor,
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: () => _openCategoryDialog(context, ref, null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة تصنيف جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          categoriesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل التصنيفات: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (categories) {
              if (categories.isEmpty) {
                return const Center(child: Text('لا توجد تصنيفات معرفة.'));
              }

              return Container(
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 20,
                      headingRowColor: WidgetStateProperty.all(
                        context.surfaceSecondary,
                      ),
                      columns: const [
                        DataColumn(label: Text('الترتيب')),
                        DataColumn(label: Text('المعرّف')),
                        DataColumn(label: Text('اسم التصنيف')),
                        DataColumn(label: Text('الوصف التوضيحي')),
                        DataColumn(label: Text('سير الطبقة')),
                        DataColumn(label: Text('الحالة')),
                        DataColumn(label: Text('إجراءات')),
                      ],
                      rows: categories.map((cat) {
                        return DataRow(
                          cells: [
                            DataCell(Text('${cat.sortOrder}')),
                            DataCell(
                              Text(
                                cat.id,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  color: context.textSecondary,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                cat.nameAr,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 320),
                                child: Text(
                                  cat.descriptionAr,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: context.goldColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${cat.storyCount}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: context.goldColor,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                cat.isActive ? 'نشط' : 'معطل',
                                style: TextStyle(
                                  color: cat.isActive
                                      ? (context.isDark
                                          ? AppColors.darkSuccess
                                          : const Color(0xFF2E6B47))
                                      : (context.isDark
                                          ? AppColors.darkError
                                          : const Color(0xFF96442E)),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.edit,
                                      color: context.textSecondary,
                                      size: 20,
                                    ),
                                    tooltip: 'تعديل',
                                    onPressed: () =>
                                        _openCategoryDialog(context, ref, cat),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: context.isDark
                                          ? AppColors.darkError
                                          : const Color(0xFF96442E),
                                      size: 20,
                                    ),
                                    tooltip: 'حذف',
                                    onPressed: () =>
                                        _handleDelete(context, ref, cat),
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
    Category cat,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: const Text('تأكيد حذف التصنيف'),
        content: Text(
          'هل أنت متأكد من حذف التصنيف "${cat.nameAr}" (${cat.id})؟\nسيتم التحقق تلقائياً من عدم وجود سير نشطة مرتبطة به.',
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
        await ref.read(adminCategoriesProvider.notifier).deleteCategory(cat.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم حذف التصنيف "${cat.nameAr}" بنجاح.'),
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
              content: Text('فشل حذف التصنيف: $e'),
              backgroundColor: const Color(0xFF96442E),
            ),
          );
        }
      }
    }
  }

  void _openCategoryDialog(
    BuildContext context,
    WidgetRef ref,
    Category? initial,
  ) {
    final isNew = initial == null;
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController(text: initial?.id ?? '');
    final nameController = TextEditingController(text: initial?.nameAr ?? '');
    final descController = TextEditingController(
      text: initial?.descriptionAr ?? '',
    );
    final sortController = TextEditingController(
      text: (initial?.sortOrder ?? 1).toString(),
    );
    final countController = TextEditingController(
      text: (initial?.storyCount ?? 0).toString(),
    );
    bool isActive = initial?.isActive ?? true;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFFFBF8F0),
          title: Text(
            isNew ? 'إضافة تصنيف جديد' : 'تعديل التصنيف: ${initial.nameAr}',
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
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
                        labelText: 'المعرّف الكنسي للتصنيف (ID)',
                        hintText: 'e.g. kholafa, nisaa',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'معرّف التصنيف مطلوب';
                        }
                        if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(v)) {
                          return 'يجب أن يحتوي فقط على أحرف إنجليزية صغيرة وأرقام و_ -';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم التصنيف باللغة العربية',
                        hintText: 'e.g. الخلفاء الراشدون',
                      ),
                      validator: (val) {
                        final v = val?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'اسم التصنيف باللغة العربية مطلوب';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'الوصف التعريفي للطبقة',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: sortController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'الترتيب *',
                            ),
                            validator: (val) {
                              final n = int.tryParse(val?.trim() ?? '');
                              if (n == null || n < 1) {
                                return 'أدخل رقماً صحيحاً (١ أو أكثر)';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: countController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'العدد المقدر *',
                            ),
                            validator: (val) {
                              final n = int.tryParse(val?.trim() ?? '');
                              if (n == null || n < 0) {
                                return 'أدخل رقماً صحيحاً (٠ أو أكثر)';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('التصنيف نشط في الواجهة'),
                      value: isActive,
                      activeThumbColor: const Color(0xFF2E6B47),
                      onChanged: (val) => setDialogState(() => isActive = val),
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
                        final cat = Category(
                          id: idController.text.trim(),
                          nameAr: nameController.text.trim(),
                          descriptionAr: descController.text.trim(),
                          sortOrder: int.parse(sortController.text.trim()),
                          storyCount: int.parse(countController.text.trim()),
                          isActive: isActive,
                          updatedAt: DateTime.now().toUtc(),
                        );
                        await ref
                            .read(adminCategoriesProvider.notifier)
                            .saveCategory(cat);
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
