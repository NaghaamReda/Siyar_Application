import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../home/presentation/home_providers.dart';
import '../../home/presentation/widgets/companion_card.dart';
import '../../../core/theme/app_colors.dart';

/// Screen presenting the user's explicitly favorited / bookmarked biographies.
///
/// Invariants:
/// - Strictly isolated per authenticated UID via [userBookmarksMapProvider].
/// - Preserves user choice: stories are only listed when explicitly bookmarked.
/// - Unsaved or draft stories ([StorySummary.isPublished] == false) are excluded.
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.asData?.value;
    final bookmarksAsync = ref.watch(userBookmarksMapProvider);
    final summariesAsync = ref.watch(watchPublishedStorySummariesProvider);

    return Scaffold(
      backgroundColor: context.canvasColor,
      appBar: AppBar(
        title: Text(
          'المفضلة',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: context.textPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: context.canvasColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: context.borderColor),
        ),
      ),
      body: SafeArea(
        child: summariesAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: context.goldColor),
          ),
          error: (err, _) => Center(
            child: Text(
              'تعذر تحميل السير: $err',
              style: TextStyle(fontFamily: 'Amiri', color: context.primaryAccent),
            ),
          ),
          data: (allStories) {
            final bookmarkedIds = bookmarksAsync.asData?.value ?? const <String>{};
            final favoriteStories = allStories
                .where((s) => bookmarkedIds.contains(s.id) && s.isPublished)
                .toList()
              ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

            return CustomScrollView(
              slivers: [
                // Guest advice banner if anonymous or unauthenticated
                if (user == null || user.isAnonymous)
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.surfaceSecondary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: context.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: context.goldColor, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              user?.isAnonymous == true
                                  ? 'أنت تتصفح كضيف. لحفظ مفضلتك ومزامنتها عبر أجهزتك، يُرجى تسجيل الدخول أو ربط حسابك.'
                                  : 'سجّل الدخول لتتمكن من حفظ مفضلتك عبر أجهزتك.',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 13,
                                color: context.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => context.go('/account'),
                            child: Text(
                              'حسابي',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontWeight: FontWeight.bold,
                                color: context.primaryAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Header with count
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'السير المحفوظة (${favoriteStories.length})',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: context.textSecondary,
                          ),
                        ),
                        if (favoriteStories.isNotEmpty)
                          TextButton.icon(
                            onPressed: () => context.go('/stories'),
                            icon: Icon(Icons.add, size: 18, color: context.primaryAccent),
                            label: Text(
                              'استكشاف المزيد',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                color: context.primaryAccent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Empty state or Grid of favorites
                if (favoriteStories.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: context.surfaceSecondary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.bookmark_border,
                                size: 40,
                                color: context.goldColor,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'قائمتك المفضلة فارغة حالياً',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'يمكنك حفظ أي سيرة أثناء القراءة أو التصفح بالضغط على علامة المفضلة للرجوع إليها في أي وقت.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 14,
                                color: context.textMuted,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: () => context.go('/stories'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.primaryAccent,
                                foregroundColor: context.isDark ? AppColors.darkMidnightNavy : const Color(0xFFFFF9EE),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.menu_book, size: 20),
                              label: const Text(
                                'تصفح القصص والسير',
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.crossAxisExtent;
                        final crossAxisCount = width > 1200
                            ? 4
                            : width > 850
                                ? 3
                                : width > 550
                                    ? 2
                                    : 1;

                        if (crossAxisCount == 1) {
                          return SliverList.separated(
                            itemCount: favoriteStories.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              return CompanionCard(story: favoriteStories[index]);
                            },
                          );
                        }

                        return SliverGrid(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 1.6,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => CompanionCard(story: favoriteStories[index]),
                            childCount: favoriteStories.length,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
