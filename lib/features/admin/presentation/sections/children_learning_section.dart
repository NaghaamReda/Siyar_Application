import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_lesson.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_quiz.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_children_learning_providers.dart';

import 'learning/learning_category_dialog.dart';
import 'learning/learning_lesson_editor_dialog.dart';
import 'learning/learning_quiz_editor_dialog.dart';

/// Complete Admin Section for "تعلم الأطفال" (Children's Learning).
///
/// Houses sub-navigation tabs:
/// 1. التصنيفات (Categories)
/// 2. الدروس (Lessons)
/// 3. الاختبارات والأسئلة (Quizzes & Questions)
///
/// Includes live metrics summary and publishing readiness checks.
class ChildrenLearningSection extends ConsumerStatefulWidget {
  const ChildrenLearningSection({super.key});

  @override
  ConsumerState<ChildrenLearningSection> createState() =>
      _ChildrenLearningSectionState();
}

class _ChildrenLearningSectionState
    extends ConsumerState<ChildrenLearningSection>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(adminLearningMetricsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title Banner
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'تعلم الأطفال (إدارة المحتوى التعليمي والمسابقات)',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E2012),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'إدارة التصنيفات، الدروس التفاعلية، والاختبارات المكونة من ١٠ أسئلة للأطفال',
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFF5C4830).withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E2012),
                  foregroundColor: const Color(0xFFFBF8F0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: () {
                  ref.read(adminLearningMetricsProvider.notifier).refresh();
                  ref.invalidate(adminLearningCategoriesProvider);
                  ref.invalidate(adminLearningLessonsProvider);
                  ref.invalidate(adminLearningQuizzesProvider);
                },
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('تحديث البيانات'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Overview Metric Cards Grid
          metricsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF96442E).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'فشل تحميل إحصائيات تعلم الأطفال: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (metrics) => Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _buildMetricCard(
                  title: 'إجمالي التصنيفات',
                  value: '${metrics.totalCategories}',
                  subtitle: '${metrics.activeCategories} تصنيف مفعل',
                  icon: Icons.category_outlined,
                  color: const Color(0xFFB08A3E),
                ),
                _buildMetricCard(
                  title: 'إجمالي الدروس',
                  value: '${metrics.totalLessons}',
                  subtitle: '${metrics.publishedLessons} درس منشور ومتاح',
                  icon: Icons.menu_book_outlined,
                  color: const Color(0xFF2E6B47),
                ),
                _buildMetricCard(
                  title: 'مسودات قيد الإعداد',
                  value: '${metrics.draftLessons}',
                  subtitle: 'تتطلب استكمال الاختبار للنشر',
                  icon: Icons.edit_note_outlined,
                  color: const Color(0xFFD97706),
                ),
                _buildMetricCard(
                  title: 'الاختبارات والأسئلة',
                  value: '${metrics.totalQuizzes}',
                  subtitle: '${metrics.totalQuestions} سؤال متاح',
                  icon: Icons.quiz_outlined,
                  color: const Color(0xFF4A6572),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Tab Bar Navigation
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0D3BC)),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFFB08A3E),
              indicatorWeight: 3,
              labelColor: const Color(0xFF2E2012),
              unselectedLabelColor: const Color(0xFF8C7A6B),
              labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              tabs: const [
                Tab(icon: Icon(Icons.category), text: 'التصنيفات التعليمية'),
                Tab(icon: Icon(Icons.school), text: 'الدروس ومقاطع الفيديو'),
                Tab(
                  icon: Icon(Icons.assignment),
                  text: 'الاختبارات وبنك الأسئلة',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Sub-tabs View
          SizedBox(
            height: 800,
            child: TabBarView(
              controller: _tabController,
              children: const [
                _CategoriesManagementTab(),
                _LessonsManagementTab(),
                _QuizzesManagementTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5C4830),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: const Color(0xFF5C4830).withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab 1: Categories Management (التصنيفات)
class _CategoriesManagementTab extends ConsumerWidget {
  const _CategoriesManagementTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(adminLearningCategoriesProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'قائمة تصنيفات تعلم الأطفال',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E2012),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB08A3E),
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onPressed: () => LearningCategoryDialog.show(context, null),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'إضافة تصنيف جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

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
                return _buildEmptyCard(
                  'لا توجد تصنيفات تعليمية مضافة بعد. اضغط "إضافة تصنيف جديد" للبدء.',
                );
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
                        DataColumn(label: Text('المعرف')),
                        DataColumn(label: Text('اسم التصنيف')),
                        DataColumn(label: Text('الوصف')),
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
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5C4830),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                cat.nameAr,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E2012),
                                ),
                              ),
                            ),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 260,
                                ),
                                child: Text(
                                  cat.descriptionAr,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                  style: const TextStyle(fontSize: 12),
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
                                  color: cat.isActive
                                      ? const Color(0xFF2E6B47)
                                            .withValues(alpha: 0.15)
                                      : const Color(0xFF96442E)
                                            .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  cat.isActive ? 'مفعل' : 'معطل',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: cat.isActive
                                        ? const Color(0xFF2E6B47)
                                        : const Color(0xFF96442E),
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
                                      size: 18,
                                      color: Color(0xFFB08A3E),
                                    ),
                                    tooltip: 'تعديل',
                                    onPressed: () =>
                                        LearningCategoryDialog.show(
                                          context,
                                          cat,
                                        ),
                                  ),
                                  Switch(
                                    value: cat.isActive,
                                    activeThumbColor: const Color(0xFF2E6B47),
                                    onChanged: (active) async {
                                      await ref
                                          .read(
                                            adminLearningCategoriesProvider
                                                .notifier,
                                          )
                                          .setCategoryActive(cat.id, active);
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: Color(0xFF96442E),
                                    ),
                                    tooltip: 'حذف',
                                    onPressed: () => _confirmDeleteCategory(
                                      context,
                                      ref,
                                      cat,
                                    ),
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

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    WidgetRef ref,
    LearningCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف التصنيف'),
          content: Text(
            'هل أنت متأكد من حذف التصنيف "${category.nameAr}"؟\nملاحظة: تمنع المنظومة حذف التصنيف إذا كان مرتبطاً بدروس منشورة حمايةً لسلامة المحتوى.',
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
      try {
        await ref
            .read(adminLearningCategoriesProvider.notifier)
            .deleteCategory(category.id);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تعذر حذف التصنيف: $e'),
              backgroundColor: const Color(0xFF96442E),
            ),
          );
        }
      }
    }
  }
}

/// Tab 2: Lessons Management (الدروس)
class _LessonsManagementTab extends ConsumerWidget {
  const _LessonsManagementTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessonsAsync = ref.watch(adminLearningLessonsProvider);
    final categoriesAsync = ref.watch(adminLearningCategoriesProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'دروس ومقاطع تعلم الأطفال',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E2012),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB08A3E),
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onPressed: () => LearningLessonEditorDialog.show(context, null),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'إضافة درس جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          lessonsAsync.when(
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
            data: (lessons) {
              if (lessons.isEmpty) {
                return _buildEmptyCard(
                  'لا توجد دروس مضافة حتى الآن. اضغط "إضافة درس جديد" للبدء.',
                );
              }

              final categoriesMap = <String, String>{};
              categoriesAsync.whenData((cats) {
                for (final c in cats) {
                  categoriesMap[c.id] = c.nameAr;
                }
              });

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
                        DataColumn(label: Text('عنوان الدرس')),
                        DataColumn(label: Text('التصنيف')),
                        DataColumn(label: Text('الفئة العمرية')),
                        DataColumn(label: Text('YouTube ID')),
                        DataColumn(label: Text('حالة النشر')),
                        DataColumn(label: Text('إجراءات')),
                      ],
                      rows: lessons.map((lesson) {
                        final categoryName =
                            categoriesMap[lesson.categoryId] ??
                            lesson.categoryId;

                        return DataRow(
                          cells: [
                            DataCell(Text('${lesson.sortOrder}')),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 220,
                                ),
                                child: Text(
                                  lesson.title,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2E2012),
                                  ),
                                ),
                              ),
                            ),
                            DataCell(Text(categoryName)),
                            DataCell(Text(lesson.ageRangeDisplay)),
                            DataCell(
                              Text(
                                lesson.youtubeVideoId,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  color: Color(0xFF5C4830),
                                  fontSize: 12,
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
                                  color: lesson.isPublished
                                      ? const Color(0xFF2E6B47)
                                            .withValues(alpha: 0.15)
                                      : const Color(0xFFD97706)
                                            .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  lesson.isPublished ? 'منشور' : 'مسودة',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: lesson.isPublished
                                        ? const Color(0xFF2E6B47)
                                        : const Color(0xFFD97706),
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
                                      size: 18,
                                      color: Color(0xFFB08A3E),
                                    ),
                                    tooltip: 'تعديل الدرس',
                                    onPressed: () =>
                                        LearningLessonEditorDialog.show(
                                          context,
                                          lesson,
                                        ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      lesson.isPublished
                                          ? Icons.unpublished_outlined
                                          : Icons.publish_outlined,
                                      size: 18,
                                      color: lesson.isPublished
                                          ? const Color(0xFFD97706)
                                          : const Color(0xFF2E6B47),
                                    ),
                                    tooltip: lesson.isPublished
                                        ? 'إلغاء النشر (تحويل لمسودة)'
                                        : 'فحص ونشر الدرس',
                                    onPressed: () => _togglePublishLesson(
                                      context,
                                      ref,
                                      lesson,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: Color(0xFF96442E),
                                    ),
                                    tooltip: 'حذف الدرس',
                                    onPressed: () => _confirmDeleteLesson(
                                      context,
                                      ref,
                                      lesson,
                                    ),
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

  Future<void> _togglePublishLesson(
    BuildContext context,
    WidgetRef ref,
    LearningLesson lesson,
  ) async {
    if (lesson.isPublished) {
      // Unpublish is direct
      await ref
          .read(adminLearningLessonsProvider.notifier)
          .setPublishStatus(lesson.id, false);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إلغاء نشر الدرس وتحويله إلى مسودة')),
        );
      }
    } else {
      // Validate first!
      final validation = await ref.read(
        lessonPublishValidationProvider(lesson).future,
      );

      if (!validation.canPublish) {
        if (context.mounted) {
          showDialog<void>(
            context: context,
            builder: (ctx) => Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Color(0xFF96442E)),
                    SizedBox(width: 8),
                    Text('لا يمكن نشر الدرس'),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الدرس غير مستوفٍ لشروط النشر التعليمية (١٠ أسئلة كاملة، رابط يوتيوب صحيح، وتصنيف نشط):',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    for (final err in validation.errorMessages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '✗ ',
                              style: TextStyle(
                                color: Color(0xFF96442E),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                err,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('حسناً'),
                  ),
                ],
              ),
            ),
          );
        }
        return;
      }

      // If valid, proceed with publish
      await ref
          .read(adminLearningLessonsProvider.notifier)
          .setPublishStatus(lesson.id, true);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم التحقق من الجاهزية ونشر الدرس بنجاح ✓'),
            backgroundColor: Color(0xFF2E6B47),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteLesson(
    BuildContext context,
    WidgetRef ref,
    LearningLesson lesson,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف الدرس'),
          content: Text('هل أنت متأكد من حذف الدرس: "${lesson.title}"؟'),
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
          .read(adminLearningLessonsProvider.notifier)
          .deleteLesson(lesson.id);
    }
  }
}

/// Tab 3: Quizzes & Questions Management (الاختبارات وبنك الأسئلة)
class _QuizzesManagementTab extends ConsumerWidget {
  const _QuizzesManagementTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzesAsync = ref.watch(adminLearningQuizzesProvider);
    final lessonsAsync = ref.watch(adminLearningLessonsProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'الاختبارات والأسئلة (بنك الاختبارات التعليمية)',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E2012),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB08A3E),
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onPressed: () => LearningQuizEditorDialog.show(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'إنشاء اختبار جديد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          quizzesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل الاختبارات: $err',
                style: const TextStyle(color: Color(0xFF96442E)),
              ),
            ),
            data: (quizzes) {
              if (quizzes.isEmpty) {
                return _buildEmptyCard(
                  'لا توجد اختبارات مضافة. اضغط "إنشاء اختبار جديد" لربط اختبار بدروس الأطفال.',
                );
              }

              final lessonsMap = <String, String>{};
              lessonsAsync.whenData((lessons) {
                for (final l in lessons) {
                  lessonsMap[l.id] = l.title;
                }
              });

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: quizzes.length,
                itemBuilder: (context, index) {
                  final quiz = quizzes[index];
                  final linkedLessonTitle =
                      lessonsMap[quiz.lessonId] ?? quiz.lessonId;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    color: const Color(0xFFFBF8F0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFE0D3BC)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFB08A3E)
                                  .withValues(alpha: 0.15),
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
                                Row(
                                  children: [
                                    Text(
                                      quiz.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2E2012),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${quiz.id})',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        color: Color(0xFF8C7A6B),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'مرتبط بالدرس: $linkedLessonTitle',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF5C4830),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                _QuizQuestionCountBadge(quizId: quiz.id),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2E2012),
                                  foregroundColor: const Color(0xFFFBF8F0),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                                onPressed: () => LearningQuizEditorDialog.show(
                                  context,
                                  initialQuiz: quiz,
                                ),
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text('إدارة الأسئلة'),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Color(0xFF96442E),
                                ),
                                tooltip: 'حذف الاختبار',
                                onPressed: () =>
                                    _confirmDeleteQuiz(context, ref, quiz),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteQuiz(
    BuildContext context,
    WidgetRef ref,
    LearningQuiz quiz,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف الاختبار'),
          content: Text(
            'هل أنت متأكد من حذف الاختبار: "${quiz.title}"؟\nسيتم حذف جميع الأسئلة والإجابات التابعة له.',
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
      await ref.read(adminLearningQuizzesProvider.notifier).deleteQuiz(quiz.id);
    }
  }
}

/// Helper badge showing the question count for a quiz
class _QuizQuestionCountBadge extends ConsumerWidget {
  final String quizId;

  const _QuizQuestionCountBadge({required this.quizId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionsAsync = ref.watch(adminQuizQuestionsProvider(quizId));

    return questionsAsync.maybeWhen(
      data: (questions) {
        final count = questions.length;
        final isComplete = count == 10;
        return Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: isComplete
                ? const Color(0xFF2E6B47).withValues(alpha: 0.12)
                : const Color(0xFF96442E).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            '$count / ١٠ أسئلة ${isComplete ? "✓ مكتمل وجاهز" : "✗ غير مكتمل"}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isComplete
                  ? const Color(0xFF2E6B47)
                  : const Color(0xFF96442E),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

Widget _buildEmptyCard(String message) {
  return Container(
    padding: const EdgeInsets.all(32),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFFBF8F0),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE0D3BC)),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Color(0xFF5C4830), fontSize: 14),
    ),
  );
}
