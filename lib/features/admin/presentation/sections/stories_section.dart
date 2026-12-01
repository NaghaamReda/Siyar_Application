import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';

import '../admin_providers.dart';

/// Stories management section: browse, search, filter, publish toggle, and actions.
class StoriesSection extends ConsumerStatefulWidget {
  final Function(Story? storyToEdit)? onEditStory;

  const StoriesSection({super.key, this.onEditStory});

  @override
  ConsumerState<StoriesSection> createState() => _StoriesSectionState();
}

class _StoriesSectionState extends ConsumerState<StoriesSection> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;
  bool? _filterPublished; // null: all, true: published, false: draft

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final storiesAsync = ref.watch(adminStoriesProvider);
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
          // Header & Add Button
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
                    'إدارة سِيَرِ الصحابة رضي الله عنهم',
                    style: TextStyle(
                      fontSize: isNarrow ? 20 : 24,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'تصفح وتعديل وإدارة حالة نشر السير مع حماية النصوص التاريخية',
                    style: TextStyle(fontSize: 14, color: context.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.goldColor,
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                onPressed: () => widget.onEditStory?.call(null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة سيرة جديدة',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Filters Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Search Input
                SizedBox(
                  width: isNarrow ? double.infinity : 280,
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم أو اللقب...',
                      prefixIcon: Icon(
                        Icons.search,
                        color: context.primaryAccent,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: context.borderColor),
                      ),
                      filled: true,
                      fillColor: context.surfaceColor,
                    ),
                    onChanged: (val) =>
                        setState(() => _searchQuery = val.trim()),
                  ),
                ),

                // Category Filter
                categoriesAsync.maybeWhen(
                  data: (cats) => DropdownButton<String?>(
                    value: _selectedCategory,
                    hint: const Text('كافة التصنيفات'),
                    underline: const SizedBox(),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('كافة التصنيفات'),
                      ),
                      ...cats.map(
                        (c) => DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(c.nameAr),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _selectedCategory = val),
                  ),
                  orElse: () => const SizedBox(),
                ),

                // Status Filter
                DropdownButton<bool?>(
                  value: _filterPublished,
                  hint: const Text('كافة الحالات'),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem<bool?>(
                      value: null,
                      child: Text('كافة الحالات'),
                    ),
                    DropdownMenuItem<bool?>(
                      value: true,
                      child: Text('منشور فقط'),
                    ),
                    DropdownMenuItem<bool?>(
                      value: false,
                      child: Text('مسودة غير منشورة'),
                    ),
                  ],
                  onChanged: (val) => setState(() => _filterPublished = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Stories Table
          storiesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل السير: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (allStories) {
              final filtered = allStories.where((s) {
                if (_searchQuery.isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  final matchName =
                      s.name.toLowerCase().contains(q) ||
                      s.normalizedName.toLowerCase().contains(q);
                  final matchLaqab =
                      s.laqab?.toLowerCase().contains(q) ?? false;
                  final matchId = s.id.contains(q) || s.legacyId.contains(q);
                  if (!matchName && !matchLaqab && !matchId) return false;
                }
                if (_selectedCategory != null &&
                    !s.categoryIds.contains(_selectedCategory)) {
                  return false;
                }
                if (_filterPublished != null &&
                    s.isPublished != _filterPublished) {
                  return false;
                }
                return true;
              }).toList();

              if (filtered.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(48),
                  alignment: Alignment.center,
                  child: const Text(
                    'لا توجد سير تطابق شروط البحث الحالية.',
                    style: TextStyle(fontSize: 16, color: Color(0xFF5C4830)),
                  ),
                );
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
                      columnSpacing: 16,
                      headingRowColor: WidgetStateProperty.all(
                        context.surfaceSecondary,
                      ),
                      columns: const [
                        DataColumn(label: Text('الترتيب')),
                        DataColumn(label: Text('الصحابي الجليل')),
                        DataColumn(label: Text('المعرّف')),
                        DataColumn(label: Text('الأقسام')),
                        DataColumn(label: Text('المصادر')),
                        DataColumn(label: Text('حالة النشر')),
                        DataColumn(label: Text('إجراءات')),
                      ],
                      rows: filtered.map((story) {
                        final successColor = context.isDark
                            ? AppColors.darkSuccess
                            : const Color(0xFF2E6B47);
                        final errorColor = context.isDark
                            ? AppColors.darkError
                            : const Color(0xFF96442E);

                        return DataRow(
                          cells: [
                            DataCell(Text('${story.sortOrder}')),
                            DataCell(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    story.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: context.textPrimary,
                                    ),
                                  ),
                                  if (story.laqab != null)
                                    Text(
                                      story.laqab!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.goldColor,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            DataCell(
                              Text(
                                story.id,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                  color: context.textSecondary,
                                ),
                              ),
                            ),
                            DataCell(Text('${story.sections.length}')),
                            DataCell(Text('${story.citations.length}')),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: story.isPublished,
                                    activeThumbColor: successColor,
                                    onChanged: (val) {
                                      ref
                                          .read(adminStoriesProvider.notifier)
                                          .togglePublish(story.id, val);
                                    },
                                  ),
                                  Text(
                                    story.isPublished ? 'منشور' : 'مسودة',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: story.isPublished
                                          ? successColor
                                          : errorColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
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
                                    tooltip: 'تعديل السيرة',
                                    onPressed: () =>
                                        widget.onEditStory?.call(story),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: errorColor,
                                      size: 20,
                                    ),
                                    tooltip: 'حذف نهائي',
                                    onPressed: () => _confirmDelete(story),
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

  Future<void> _confirmDelete(Story story) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: const Text('تأكيد الحذف النهائي'),
        content: Text(
          'هل أنت متأكد من حذف سيرة "${story.name}" نهائياً من قاعدة البيانات؟\n(يُفضل إلغاء النشر بدلاً من الحذف للحفاظ على الأرشيف).',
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
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(adminStoriesProvider.notifier).deleteStory(story.id);
    }
  }
}
