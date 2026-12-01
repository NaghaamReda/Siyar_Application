import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';
import 'package:siyar_al_sahaba/core/widgets/app_directional_icons.dart';
import 'package:siyar_al_sahaba/core/widgets/safe_back_scope.dart';

import '../../../../core/theme/app_colors.dart';
import '../learning_providers.dart';
import '../widgets/learning_lesson_card.dart';

/// Screen displaying published lessons filtered by a specific category.
class LearningCategoryLessonsScreen extends ConsumerWidget {
  final String categoryId;

  const LearningCategoryLessonsScreen({
    super.key,
    required this.categoryId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryAsync = ref.watch(learningCategoryByIdProvider(categoryId));
    final lessonsAsync = ref.watch(lessonsByCategoryProvider(categoryId));

    return SafeBackScope(
      fallbackRoute: '/learning/categories',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.canvasColor,
          elevation: 0,
          leading: const AppBackButton(
            fallbackRoute: '/learning/categories',
            tooltip: 'العودة للتصنيفات التعليمية',
          ),
        title: categoryAsync.when(
          data: (cat) => Text(
            cat != null ? cat.nameAr : 'دروس التصنيف',
            style: TextStyle(
              fontFamily: 'Aref Ruqaa',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: context.textPrimary,
            ),
          ),
          loading: () => const Text(
            'جاري التحميل...',
            style: TextStyle(fontFamily: 'Amiri', fontSize: 16),
          ),
          error: (_, _) => const Text(
            'التصنيف التعليمي',
            style: TextStyle(fontFamily: 'Aref Ruqaa', fontSize: 18),
          ),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: categoryAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
          ),
          error: (err, _) => _buildNotFoundState(context, 'تعذر تحميل التصنيف: $err'),
          data: (category) {
            if (category == null || !category.isActive) {
              return _buildNotFoundState(
                context,
                'عذراً، هذا التصنيف التعليمي غير متاح حالياً.',
              );
            }

            return RefreshIndicator(
              color: const Color(0xFFB08A3E),
              onRefresh: () async {
                ref.invalidate(learningCategoryByIdProvider(categoryId));
                ref.invalidate(lessonsByCategoryProvider(categoryId));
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
                        // Category Header Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: context.surfaceSecondary,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: context.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_stories,
                                    color: context.primaryAccent,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      category.nameAr,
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
                              if (category.descriptionAr.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  category.descriptionAr,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 14,
                                    color: context.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Lessons Header
                        Row(
                          children: [
                            Text('۞', style: TextStyle(color: context.goldColor, fontSize: 16)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'الدروس المتاحة في هذا التصنيف',
                                style: TextStyle(
                                  fontFamily: 'Aref Ruqaa',
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Lessons Grid
                        lessonsAsync.when(
                          loading: () => Center(
                            child: Padding(
                              padding: const EdgeInsets.all(36.0),
                              child: CircularProgressIndicator(color: context.goldColor),
                            ),
                          ),
                          error: (err, _) => Center(
                            child: Text(
                              'حدث خطأ أثناء تحميل الدروس: $err',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                color: context.primaryAccent,
                              ),
                            ),
                          ),
                          data: (lessons) {
                            final published = lessons.where((l) => l.isPublished).toList();
                            published.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

                            if (published.isEmpty) {
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 40,
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: context.surfaceColor,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: context.borderColor),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.school_outlined,
                                      size: 40,
                                      color: context.goldColor,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'لا توجد دروس منشورة في هذا التصنيف حالياً',
                                      style: TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: context.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'ترقبوا إضافة دروس وقصص جديدة قريباً بإذن الله.',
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
                                  itemCount: published.length,
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 14,
                                    childAspectRatio: adjustedRatio,
                                  ),
                                  itemBuilder: (context, index) {
                                    final lesson = published[index];
                                    return LearningLessonCard(
                                      lesson: lesson,
                                      categoryName: category.nameAr,
                                    );
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
    );
  }

  Widget _buildNotFoundState(BuildContext context, String message) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          color: context.surfaceSecondary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderSubtle),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.sentiment_dissatisfied,
              size: 48,
              color: context.primaryAccent,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.goldColor,
                foregroundColor: context.isDark ? const Color(0xFF0B132B) : const Color(0xFF2E2012),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/learning/categories');
                }
              },
              icon: Icon(
                AppDirectionalIcons.back(context),
                size: 18,
              ),
              label: const Text(
                'العودة لكافة التصنيفات',
                style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
