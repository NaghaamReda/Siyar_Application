import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/presentation/home_providers.dart';
import '../../home/presentation/widgets/companion_card.dart';
import '../../home/presentation/widgets/home_search_and_filter_bar.dart';

/// Dedicated Stories Screen providing complete catalog discovery, search,
/// category filtering, and biography browsing.
class StoriesScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  final String? initialSearch;

  const StoriesScreen({
    super.key,
    this.initialCategory,
    this.initialSearch,
  });

  @override
  ConsumerState<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends ConsumerState<StoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialCategory != null) {
        ref
            .read(homeFilterProvider.notifier)
            .selectCategory(widget.initialCategory);
      }
      if (widget.initialSearch != null && widget.initialSearch!.isNotEmpty) {
        ref
            .read(homeFilterProvider.notifier)
            .setSearchQuery(widget.initialSearch!);
      }
    });
  }

  @override
  void didUpdateWidget(StoriesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != oldWidget.initialCategory ||
        widget.initialSearch != oldWidget.initialSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(homeFilterProvider.notifier)
            .selectCategory(widget.initialCategory);
        if (widget.initialSearch != null) {
          ref
              .read(homeFilterProvider.notifier)
              .setSearchQuery(widget.initialSearch!);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredStoriesAsync = ref.watch(filteredStorySummariesProvider);
    final count = filteredStoriesAsync.asData?.value.length;
    final totalStories = ref.watch(categoryStoryCountsProvider)['all'] ?? 0;

    return Scaffold(
      backgroundColor: context.canvasColor,
      appBar: AppBar(
        backgroundColor: context.canvasColor,
        elevation: 0,
        centerTitle: false,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('۞', style: TextStyle(color: context.goldColor, fontSize: 20)),
            const SizedBox(width: 8),
            Text(
              'سِيَرُ وتراجم الصحابة',
              style: TextStyle(
                fontFamily: 'Aref Ruqaa',
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: context.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          // Quick shortcut to full Categories screen
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: context.primaryAccent,
            ),
            icon: const Icon(Icons.category_outlined, size: 18),
            label: const Text(
              'كل التصنيفات',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            onPressed: () => context.push('/categories'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: CustomScrollView(
          slivers: [
            // Search & Category Filter Bar
            const SliverPersistentHeader(
              pinned: true,
              delegate: _StoriesFilterHeaderDelegate(
                minHeight: 134,
                maxHeight: 134,
                child: HomeSearchAndFilterBar(),
              ),
            ),

            // Section Header & Counter
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '۞',
                          style: TextStyle(
                            color: context.goldColor,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            count != null
                                ? 'التراجم المعروضة ($count)'
                                : 'جاري تحميل التراجم...',
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Responsive Stories Grid
            filteredStoriesAsync.when(
              data: (stories) {
                if (stories.isEmpty) {
                  final searchQuery = ref.watch(
                    homeFilterProvider.select((f) => f.searchQuery),
                  );

                  return SliverToBoxAdapter(
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.all(32),
                        padding: const EdgeInsets.all(32),
                        constraints: const BoxConstraints(maxWidth: 480),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.borderSubtle),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 48,
                              color: context.goldColor,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              searchQuery.isNotEmpty
                                  ? 'لم يتم العثور على نتائج تطابق «$searchQuery»'
                                  : 'لا توجد تراجم مطابقة للتصنيف المحدد',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 18,
                                color: context.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.goldColor,
                                foregroundColor: context.isDark
                                    ? AppColors.darkMidnightNavy
                                    : const Color(0xFF241708),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () =>
                                  ref.read(homeFilterProvider.notifier).reset(),
                              child: Text(
                                totalStories > 0
                                    ? 'عرض كل السير ($totalStories)'
                                    : 'عرض كل السير',
                                style: const TextStyle(
                                  fontFamily: 'Amiri',
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.crossAxisExtent;
                      int crossAxisCount = 1;
                      double childAspectRatio = 2.4;

                      if (width >= 1200) {
                        crossAxisCount = 4;
                        childAspectRatio = 1.85;
                      } else if (width >= 860) {
                        crossAxisCount = 3;
                        childAspectRatio = 1.85;
                      } else if (width >= 560) {
                        crossAxisCount = 2;
                        childAspectRatio = 2.0;
                      } else if (width < 360) {
                        crossAxisCount = 1;
                        childAspectRatio = 2.0;
                      } else {
                        crossAxisCount = 1;
                        childAspectRatio = 2.4;
                      }

                      return SliverGrid(
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: childAspectRatio,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final story = stories[index];
                          return CompanionCard(
                            key: ValueKey(story.id),
                            story: story,
                          );
                        }, childCount: stories.length),
                      );
                    },
                  ),
                );
              },
              loading: () => SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(48),
                    child: CircularProgressIndicator(color: context.goldColor),
                  ),
                ),
              ),
              error: (err, _) => SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'تعذر تحميل السير: $err',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        color: context.primaryAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _StoriesFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget child;

  const _StoriesFilterHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.child,
  });

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: context.canvasColor,
      elevation: shrinkOffset > 0 ? 3 : 0,
      shadowColor: context.isDark
          ? Colors.black.withValues(alpha: 0.4)
          : const Color(0x332E2012),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StoriesFilterHeaderDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        child != oldDelegate.child;
  }
}
