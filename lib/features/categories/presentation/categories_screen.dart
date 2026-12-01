import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/presentation/home_providers.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/app_directional_icons.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../domain/category.dart';

/// Dedicated Categories screen displaying all 6 canonical companion cohorts.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(watchActiveCategoriesProvider);
    final counts = ref.watch(categoryStoryCountsProvider);

    return SafeBackScope(
      fallbackRoute: '/explore',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.canvasColor,
          elevation: 0,
          centerTitle: false,
          leading: const AppBackButton(
            fallbackRoute: '/explore',
            tooltip: 'العودة',
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('۞', style: TextStyle(color: context.goldColor, fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                'تصنيفات وطبقات الصحابة',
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
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: categoriesAsync.when(
            data: (categories) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    children: [
                      // Intro
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: context.borderSubtle,
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'طبقات الجيل الفريد',
                              style: TextStyle(
                                fontFamily: 'Aref Ruqaa',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: context.primaryAccent,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'تم تصنيف تراجم الصحابة الكرام إلى ست طبقات رئيسية تعكس أدوارهم ومناقبهم وسابقتهم في الإسلام، مع حفظ تداخل المآثر والفضائل.',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 14,
                                height: 1.6,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Category Cards Grid/List
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 640;
                          final items = categories.map((cat) {
                            final count = counts[cat.id] ?? cat.storyCount;
                            return _CategoryCard(category: cat, count: count);
                          }).toList();

                          if (isWide) {
                            return GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 1.7,
                              children: items,
                            );
                          }

                          return Column(
                            children: items
                                .map(
                                  (c) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: c,
                                  ),
                                )
                                .toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
            loading: () => Center(
              child: CircularProgressIndicator(color: context.goldColor),
            ),
            error: (err, _) => Center(
              child: Text(
                'تعذر تحميل التصنيفات: $err',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  color: context.primaryAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final Category category;
  final int count;

  const _CategoryCard({required this.category, required this.count});

  IconData _iconForCategory(String id) {
    switch (id) {
      case 'kholafa':
        return Icons.account_balance;
      case 'muhajir':
        return Icons.flight_takeoff;
      case 'ansar':
        return Icons.handshake_outlined;
      case 'qadah':
        return Icons.shield_outlined;
      case 'ulama':
        return Icons.school_outlined;
      case 'nisaa':
        return Icons.diversity_1_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = Category.getArabicName(category.id, defaultName: category.nameAr);

    final bgGradient = context.isDark
        ? const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF19253E), Color(0xFF141E33)],
          )
        : const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFFBF6ED), Color(0xFFF5ECDC)],
          );

    return Container(
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.borderSubtle.withValues(alpha: context.isDark ? 0.45 : 0.8),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: context.isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0xFF2E2012).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/categories/${category.id}'),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: context.goldColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: context.goldColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Icon(
                        _iconForCategory(category.id),
                        color: context.primaryAccent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Aref Ruqaa',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: context.goldColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$count تراجم',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: context.isDark
                              ? AppColors.darkMidnightNavy
                              : const Color(0xFF241708),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(
                    category.descriptionAr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 13,
                      height: 1.5,
                      color: context.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'عرض التراجم ($count)',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: context.primaryAccent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      AppDirectionalIcons.forward(context),
                      size: 14,
                      color: context.primaryAccent,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
