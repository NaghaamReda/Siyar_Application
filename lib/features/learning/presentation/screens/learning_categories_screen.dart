import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';
import 'package:siyar_al_sahaba/core/widgets/safe_back_scope.dart';

import '../learning_providers.dart';
import '../widgets/learning_category_card.dart';

/// Screen listing all active educational categories for Children's Learning.
class LearningCategoriesScreen extends ConsumerWidget {
  const LearningCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  'التصنيفات التعليمية للأطفال',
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
                            Icon(Icons.category_outlined, color: context.primaryAccent, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'اختر التصنيف المناسب لاكتشاف الدروس والقصص المرئية المناسبة لأطفالكم.',
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 13,
                                  color: context.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Categories Grid
                      categoriesAsync.when(
                        loading: () => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(48.0),
                            child: CircularProgressIndicator(color: context.goldColor),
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
                              'حدث خطأ أثناء تحميل التصنيفات: $err',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                color: context.primaryAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        data: (categories) {
                          final active = categories.where((c) => c.isActive).toList();
                          if (active.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                color: context.surfaceSecondary,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: context.borderSubtle),
                              ),
                              child: Center(
                                child: Text(
                                  'لا توجد تصنيفات نشطة حالياً',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }

                          final lessons = lessonsAsync.asData?.value ?? [];

                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth >= 640;
                              final crossAxisCount = isWide ? 3 : 2;
                              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                              final baseRatio = isWide ? 1.4 : 1.15;
                              final adjustedRatio = (baseRatio / (textScale > 1.0 ? textScale : 1.0)).clamp(0.75, 2.0);

                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: active.length,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: adjustedRatio,
                                ),
                                itemBuilder: (context, index) {
                                  final cat = active[index];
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
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
