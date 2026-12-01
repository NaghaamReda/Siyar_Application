import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';
import 'package:siyar_al_sahaba/core/widgets/app_directional_icons.dart';
import 'package:siyar_al_sahaba/core/widgets/safe_back_scope.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../domain/learning_category.dart';
import '../../domain/learning_lesson.dart';
import '../learning_providers.dart';
import '../widgets/learning_category_card.dart';
import '../widgets/learning_lesson_card.dart';

/// Primary user-facing Home screen for Children's Learning (تعلم الأطفال).
class LearningHomeScreen extends ConsumerWidget {
  const LearningHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(activeLearningCategoriesProvider);
    final lessonsAsync = ref.watch(publishedLearningLessonsProvider);
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.asData?.value;
    final completedCount = ref.watch(completedLearningLessonsCountProvider);

    return SafeBackScope(
      fallbackRoute: '/',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.canvasColor,
          elevation: 0,
          centerTitle: false,
          leading: const AppBackButton(
            fallbackRoute: '/',
            tooltip: 'العودة للرئيسية',
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('۞', style: TextStyle(color: context.goldColor, fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  'تعلم الأطفال',
                  style: TextStyle(
                    fontFamily: 'Aref Ruqaa',
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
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
              ref.invalidate(allUserLearningProgressProvider);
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
                      // Intro Banner
                      _buildIntroBanner(context),
                      const SizedBox(height: 16),

                      // User Progress Overview (if logged in and has progress)
                      if (user != null) ...[
                        _buildProgressSummaryCard(context, completedCount),
                        const SizedBox(height: 20),
                      ],

                      // Categories Section
                      _buildCategoriesSection(context, categoriesAsync, lessonsAsync),
                      const SizedBox(height: 24),

                      // Published Lessons Section
                      _buildLessonsSection(context, lessonsAsync, categoriesAsync),
                      const SizedBox(height: 24),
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

  Widget _buildIntroBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.borderSubtle,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: context.isDark
                ? Colors.black.withValues(alpha: 0.2)
                : const Color(0x0A2E2012),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.school, color: context.primaryAccent, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تعلم الأطفال',
                  style: TextStyle(
                    fontFamily: 'Aref Ruqaa',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.primaryAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'نتعلم ونستمتع بقصص ومعلومات إسلامية بطريقة بسيطة',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'مقاطع فيديو مرئية هادفة وممتعة تناسب مختلف الفئات العمرية، تليها اختبارات تفاعلية لترسيخ الفائدة والقدوة الحسنة.',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 13,
              height: 1.5,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSummaryCard(BuildContext context, int completedCount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.goldColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.goldColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.emoji_events,
              color: context.goldColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تقدمك في التعلم',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                Text(
                  completedCount > 0
                      ? 'أتممت بنجاح $completedCount ${completedCount == 1 ? "درس" : "دروس"} واختباراً'
                      : 'ابدأ بمشاهدة أول درس وحل اختباره لكسب النجوم!',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 12,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesSection(
    BuildContext context,
    AsyncValue<List<LearningCategory>> categoriesAsync,
    AsyncValue<List<LearningLesson>> lessonsAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('۞', style: TextStyle(color: context.goldColor, fontSize: 16)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'التصنيفات التعليمية',
                style: TextStyle(
                  fontFamily: 'Aref Ruqaa',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => context.push('/learning/categories'),
              style: TextButton.styleFrom(
                foregroundColor: context.primaryAccent,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: const Size(48, 48),
              ),
              icon: Icon(
                AppDirectionalIcons.forward(context),
                size: 16,
              ),
              label: const Text(
                'عرض الكل',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        categoriesAsync.when(
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: CircularProgressIndicator(color: context.goldColor),
            ),
          ),
          error: (err, _) => _buildErrorCard(
            context,
            'حدث خطأ أثناء تحميل التصنيفات',
            () => categoriesAsync,
          ),
          data: (categories) {
            final activeCategories = categories.where((c) => c.isActive).toList();
            if (activeCategories.isEmpty) {
              return const SizedBox.shrink();
            }

            // Main page displays only featured educational categories (at most 2 categories)
            final featuredCategories = activeCategories.take(2).toList();
            final lessons = lessonsAsync.asData?.value ?? [];

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                final crossAxisCount = isWide ? 2 : 2;
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final baseRatio = isWide ? 1.5 : 1.25;
                final adjustedRatio = (baseRatio / (textScale > 1.0 ? textScale : 1.0)).clamp(0.75, 2.0);

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: featuredCategories.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: adjustedRatio,
                  ),
                  itemBuilder: (context, index) {
                    final cat = featuredCategories[index];
                    final count = lessons.where((l) => l.categoryId == cat.id).length;
                    return LearningCategoryCard(
                      category: cat,
                      lessonCount: count,
                      compact: !isWide,
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildLessonsSection(
    BuildContext context,
    AsyncValue<List<LearningLesson>> lessonsAsync,
    AsyncValue<List<LearningCategory>> categoriesAsync,
  ) {
    final activeCategories = (categoriesAsync.asData?.value ?? [])
        .where((c) => c.isActive)
        .toList();
    final featuredCategories = activeCategories.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('۞', style: TextStyle(color: context.goldColor, fontSize: 16)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'الدروس التعليمية المتاحة',
                style: TextStyle(
                  fontFamily: 'Aref Ruqaa',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ),
            if (activeCategories.length > 2)
              TextButton.icon(
                onPressed: () => context.push('/learning/lessons'),
                style: TextButton.styleFrom(
                  foregroundColor: context.primaryAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: const Size(48, 48),
                ),
                icon: Icon(
                  AppDirectionalIcons.forward(context),
                  size: 16,
                ),
                label: const Text(
                  'عرض الكل',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        lessonsAsync.when(
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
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
          error: (err, _) => _buildErrorCard(
            context,
            'حدث خطأ أثناء تحميل الدروس',
            () => lessonsAsync,
          ),
          data: (lessons) {
            // Filter published only (in case repository provides unfiltered)
            final publishedLessons = lessons.where((l) => l.isPublished).toList();

            if (publishedLessons.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.borderSubtle),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.video_library_outlined,
                      size: 40,
                      color: context.goldColor,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'لا توجد دروس متاحة حاليًا',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'سيتم إضافة دروس جديدة قريباً بإذن الله.',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 13,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            final categoryMap = {for (final c in activeCategories) c.id: c.nameAr};

            // If we have featured categories with lessons, display them per section/category
            final categoriesWithLessons = featuredCategories
                .where((c) => publishedLessons.any((l) => l.categoryId == c.id))
                .toList();

            if (categoriesWithLessons.isNotEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < categoriesWithLessons.length; i++) ...[
                    if (i > 0) const SizedBox(height: 20),
                    _buildCategoryLessonsBlock(
                      context: context,
                      category: categoriesWithLessons[i],
                      categoryLessons: publishedLessons
                          .where((l) => l.categoryId == categoriesWithLessons[i].id)
                          .toList(),
                      categoryMap: categoryMap,
                    ),
                  ],
                ],
              );
            }

            // Fallback: If no categories match, display up to 3 lessons
            return _buildLessonGrid(
              context: context,
              lessons: publishedLessons.take(3).toList(),
              categoryMap: categoryMap,
            );
          },
        ),
      ],
    );
  }

  Widget _buildCategoryLessonsBlock({
    required BuildContext context,
    required LearningCategory category,
    required List<LearningLesson> categoryLessons,
    required Map<String, String> categoryMap,
  }) {
    final hasMoreThanThree = categoryLessons.length > 3;
    final displayLessons = categoryLessons.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: context.goldColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                category.nameAr,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ),
            if (hasMoreThanThree)
              TextButton.icon(
                onPressed: () => context.push('/learning/lessons?category=${category.id}'),
                style: TextButton.styleFrom(
                  foregroundColor: context.primaryAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: const Size(48, 48),
                ),
                icon: Icon(
                  AppDirectionalIcons.forward(context),
                  size: 16,
                ),
                label: const Text(
                  'عرض الكل',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _buildLessonGrid(
          context: context,
          lessons: displayLessons,
          categoryMap: categoryMap,
        ),
      ],
    );
  }

  Widget _buildLessonGrid({
    required BuildContext context,
    required List<LearningLesson> lessons,
    required Map<String, String> categoryMap,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 640;
        final crossAxisCount = isWide ? 2 : 1;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final baseRatio = isWide ? 1.05 : 1.15;
        final adjustedRatio = (baseRatio / (textScale > 1.0 ? (textScale * 0.9) : 1.0)).clamp(0.7, 2.0);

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
    );
  }

  Widget _buildErrorCard(BuildContext context, String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.primaryAccent.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: context.primaryAccent, size: 32),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: context.primaryAccent,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.goldColor,
              foregroundColor: context.isDark
                  ? AppColors.darkMidnightNavy
                  : const Color(0xFF2E2012),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text(
              'إعادة المحاولة',
              style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
