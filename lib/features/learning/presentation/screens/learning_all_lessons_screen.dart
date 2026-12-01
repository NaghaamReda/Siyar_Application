import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';
import 'package:siyar_al_sahaba/core/widgets/safe_back_scope.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/learning_category.dart';
import '../../domain/learning_lesson.dart';
import '../learning_providers.dart';
import '../widgets/learning_lesson_card.dart';

/// Dedicated screen for browsing all educational videos with category filtering.
class LearningAllLessonsScreen extends ConsumerStatefulWidget {
  final String? initialCategoryId;

  const LearningAllLessonsScreen({
    super.key,
    this.initialCategoryId,
  });

  @override
  ConsumerState<LearningAllLessonsScreen> createState() =>
      _LearningAllLessonsScreenState();
}

class _LearningAllLessonsScreenState
    extends ConsumerState<LearningAllLessonsScreen> {
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
  }

  IconData _iconForCategory(String id) {
    switch (id) {
      case 'quran_stories':
        return Icons.auto_stories;
      case 'sahaba_stories':
        return Icons.groups;
      case 'prophet_biography':
        return Icons.mosque;
      case 'islamic_manners':
        return Icons.favorite;
      case 'fiqh_worship':
        return Icons.menu_book;
      default:
        return Icons.school;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(activeLearningCategoriesProvider);
    final lessonsAsync = ref.watch(publishedLearningLessonsProvider);

    return SafeBackScope(
      fallbackRoute: '/learning',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.canvasColor,
          elevation: 0,
          leading: const AppBackButton(
            fallbackRoute: '/learning',
            tooltip: 'العودة لتعلم الأطفال',
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('۞', style: TextStyle(color: context.goldColor, fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  'جميع الدروس التعليمية',
                  style: TextStyle(
                    fontFamily: 'Aref Ruqaa',
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: RefreshIndicator(
            color: context.goldColor,
            onRefresh: () async {
              ref.invalidate(activeLearningCategoriesProvider);
              ref.invalidate(publishedLearningLessonsProvider);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Subtitle / Intro
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.surfaceSecondary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.video_library_outlined,
                              color: context.primaryAccent,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'تصفح جميع الدروس المرئية الهادفة للأطفال، واستخدم تصنيفات المحتوى للوصول السريع لما يناسب أطفالكم.',
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 13,
                                  color: context.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Category Filter Chips Bar
                      categoriesAsync.when(
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (categories) {
                          final activeCategories =
                              categories.where((c) => c.isActive).toList();
                          final allLessons = lessonsAsync.asData?.value ?? [];
                          final publishedAll =
                              allLessons.where((l) => l.isPublished).toList();

                          return _buildFilterBar(
                            context,
                            activeCategories,
                            publishedAll,
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Lessons List / Grid
                      lessonsAsync.when(
                        loading: () => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(48.0),
                            child: Column(
                              children: [
                                CircularProgressIndicator(color: context.goldColor),
                                const SizedBox(height: 12),
                                Text(
                                  'جاري تحميل الدروس...',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 14,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        error: (err, _) => Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: context.surfaceSecondary,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.borderSubtle),
                          ),
                          child: Center(
                            child: Text(
                              'حدث خطأ أثناء تحميل الدروس: $err',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                color: context.primaryAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        data: (lessons) {
                          final published =
                              lessons.where((l) => l.isPublished).toList();

                          // Filter by selected category if any
                          final filtered = _selectedCategoryId == null
                              ? published
                              : published
                                  .where((l) => l.categoryId == _selectedCategoryId)
                                  .toList();

                          filtered.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

                          final categories = categoriesAsync.asData?.value ?? [];
                          final categoryMap = {
                            for (final c in categories) c.id: c.nameAr
                          };

                          return _buildLessonsContent(
                            context,
                            filtered,
                            categoryMap,
                            published.length,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(
    BuildContext context,
    List<LearningCategory> categories,
    List<LearningLesson> allLessons,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          // "الكل" Filter Chip
          _buildChip(
            context: context,
            label: 'الكل (${allLessons.length})',
            icon: Icons.apps,
            isSelected: _selectedCategoryId == null,
            onSelected: () {
              setState(() {
                _selectedCategoryId = null;
              });
            },
          ),
          const SizedBox(width: 8),

          // Chips for each active category
          ...categories.map((cat) {
            final count =
                allLessons.where((l) => l.categoryId == cat.id).length;
            final isSelected = _selectedCategoryId == cat.id;

            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: _buildChip(
                context: context,
                label: '${cat.nameAr} ($count)',
                icon: _iconForCategory(cat.id),
                isSelected: isSelected,
                onSelected: () {
                  setState(() {
                    _selectedCategoryId = isSelected ? null : cat.id;
                  });
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    final isDark = context.isDark;

    return InkWell(
      onTap: onSelected,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? context.goldColor
              : (isDark ? const Color(0xFF19253E) : const Color(0xFFFBF6ED)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? context.goldColor
                : (isDark ? context.borderColor : const Color(0xFFE0D3BC)),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: context.goldColor.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? (isDark ? AppColors.darkMidnightNavy : AppColors.deepUmber)
                  : (isDark ? context.goldColor : const Color(0xFF96442E)),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? (isDark ? AppColors.darkMidnightNavy : AppColors.deepUmber)
                    : context.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonsContent(
    BuildContext context,
    List<LearningLesson> lessons,
    Map<String, String> categoryMap,
    int totalCount,
  ) {
    if (lessons.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.borderSubtle),
        ),
        child: Column(
          children: [
            Icon(
              Icons.video_library_outlined,
              size: 40,
              color: context.goldColor,
            ),
            const SizedBox(height: 12),
            Text(
              'لا توجد دروس في هذا التصنيف حالياً',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'يمكنك اختيار تصنيف آخر أو العودة لعرض جميع الدروس.',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 13,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.goldColor,
                foregroundColor: context.isDark
                    ? AppColors.darkMidnightNavy
                    : const Color(0xFF2E2012),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () {
                setState(() {
                  _selectedCategoryId = null;
                });
              },
              icon: const Icon(Icons.apps, size: 18),
              label: const Text(
                'عرض جميع الدروس',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currentCategoryName = _selectedCategoryId != null
        ? (categoryMap[_selectedCategoryId] ?? 'التصنيف المحدد')
        : 'جميع الدروس';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header with count
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text('۞', style: TextStyle(color: context.goldColor, fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  currentCategoryName,
                  style: TextStyle(
                    fontFamily: 'Aref Ruqaa',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
            Text(
              '${lessons.length} ${lessons.length == 1 ? "درس" : "دروس"}',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 13,
                color: context.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Grid of Lessons
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 640;
            final crossAxisCount = isWide ? 2 : 1;
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final baseRatio = isWide ? 1.05 : 1.15;
            final adjustedRatio =
                (baseRatio / (textScale > 1.0 ? (textScale * 0.9) : 1.0))
                    .clamp(0.7, 2.0);

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: lessons.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: adjustedRatio,
              ),
              itemBuilder: (context, index) {
                final lesson = lessons[index];
                return LearningLessonCard(
                  lesson: lesson,
                  categoryName: categoryMap[lesson.categoryId],
                );
              },
            );
          },
        ),
      ],
    );
  }
}
