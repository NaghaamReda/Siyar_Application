import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/arabic_normalizer.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../home/presentation/home_providers.dart';
import '../../home/presentation/widgets/companion_card.dart';
import '../domain/category.dart';

/// Screen displaying only stories belonging to a specific category.
class CategoryStoriesScreen extends ConsumerStatefulWidget {
  final String categoryId;

  const CategoryStoriesScreen({super.key, required this.categoryId});

  @override
  ConsumerState<CategoryStoriesScreen> createState() =>
      _CategoryStoriesScreenState();
}

class _CategoryStoriesScreenState extends ConsumerState<CategoryStoriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoryName = Category.getArabicName(widget.categoryId);
    final storiesAsync = ref.watch(watchPublishedStorySummariesProvider);
    final categoriesAsync = ref.watch(watchActiveCategoriesProvider);

    final currentCategory = categoriesAsync.asData?.value.firstWhere(
      (c) => c.id == widget.categoryId,
      orElse: () => Category(
        id: widget.categoryId,
        nameAr: categoryName,
        descriptionAr: '',
        sortOrder: 0,
        storyCount: 0,
      ),
    );

    return SafeBackScope(
      fallbackRoute: '/categories',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.canvasColor,
          elevation: 0,
          leading: const AppBackButton(
            fallbackRoute: '/categories',
            tooltip: 'العودة للتصنيفات',
          ),
          title: Text(
            categoryName,
            style: TextStyle(
              fontFamily: 'Aref Ruqaa',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: context.textPrimary,
            ),
          ),
        ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: storiesAsync.when(
          data: (allStories) {
            // Filter strictly by this category
            final categoryStories = allStories
                .where((s) => s.categoryIds.contains(widget.categoryId))
                .toList();

            // Apply search filter within this category
            final filteredStories = _query.isEmpty
                ? categoryStories
                : categoryStories.where((s) {
                    final normalizedQuery = ArabicSearchNormalizer.normalize(
                      _query,
                    );
                    final tokens = normalizedQuery
                        .split(RegExp(r'\s+'))
                        .where((t) => t.isNotEmpty);
                    final haystack =
                        '${ArabicSearchNormalizer.normalize(s.name)} '
                        '${ArabicSearchNormalizer.normalize(s.laqab ?? '')} '
                        '${ArabicSearchNormalizer.normalize(s.teaser)} '
                        '${s.searchKeywords.map(ArabicSearchNormalizer.normalize).join(' ')}';
                    return tokens.every((token) => haystack.contains(token));
                  }).toList();

            return CustomScrollView(
              slivers: [
                // Header description banner
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (currentCategory != null &&
                                currentCategory.descriptionAr.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: context.surfaceSecondary,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: context.borderSubtle,
                                    width: 1.1,
                                  ),
                                ),
                                child: Text(
                                  currentCategory.descriptionAr,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 14,
                                    height: 1.6,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),

                            // Search within category
                            TextField(
                              controller: _searchController,
                              onChanged: (val) => setState(() => _query = val),
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 15,
                                color: context.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'ابحث في تراجم $categoryName (${categoryStories.length})...',
                                hintStyle: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 14,
                                  color: context.textMuted,
                                ),
                                prefixIcon: Icon(
                                  Icons.search,
                                  color: context.goldColor,
                                  size: 20,
                                ),
                                suffixIcon: _query.isNotEmpty
                                    ? IconButton(
                                        icon: Icon(
                                          Icons.clear,
                                          color: context.primaryAccent,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _query = '');
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: context.surfaceColor,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: context.borderSubtle,
                                    width: 1.1,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: context.borderSubtle,
                                    width: 1.1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: context.goldColor,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Counter
                            Row(
                              children: [
                                Text(
                                  '۞',
                                  style: TextStyle(
                                    color: context.goldColor,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'عدد التراجم: ${filteredStories.length}',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Responsive Grid
                if (filteredStories.isEmpty)
                  SliverToBoxAdapter(
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.all(32),
                        padding: const EdgeInsets.all(28),
                        constraints: const BoxConstraints(maxWidth: 440),
                        decoration: BoxDecoration(
                          color: context.surfaceSecondary,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.borderSubtle),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 40,
                              color: context.goldColor,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _query.isNotEmpty
                                  ? 'لم يتم العثور على نتائج تطابق «$_query» في $categoryName'
                                  : 'لا توجد تراجم منشورة في هذا التصنيف',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 16,
                                color: context.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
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
                            final story = filteredStories[index];
                            return CompanionCard(
                              key: ValueKey(story.id),
                              story: story,
                            );
                          }, childCount: filteredStories.length),
                        );
                      },
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            );
          },
          loading: () => Center(
            child: CircularProgressIndicator(color: context.goldColor),
          ),
          error: (err, _) => Center(
            child: Text(
              'تعذر تحميل التراجم: $err',
              style: TextStyle(fontFamily: 'Amiri', color: context.primaryAccent),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
