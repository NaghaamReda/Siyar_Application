import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_directional_icons.dart';

import '../../achievements/presentation/achievements_providers.dart';
import '../../achievements/presentation/widgets/achievement_celebration_banner.dart';
import '../../auth/presentation/account_linking_dialog.dart';
import '../../auth/presentation/auth_providers.dart';
import 'home_providers.dart';
import 'widgets/companion_card.dart';
import 'widgets/hero_quotes_carousel.dart';
import 'widgets/home_search_and_filter_bar.dart';
import 'widgets/home_sync_indicator.dart';

/// Production Home Screen & Discovery UI for Siyar Al-Sahaba.
///
/// Fully offline-first, manuscript-themed, RTL-compliant.
class HomeScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  final bool autoAdvance;

  const HomeScreen({super.key, this.initialCategory, this.autoAdvance = false});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(homeFilterProvider.notifier)
            .selectCategory(widget.initialCategory);
      });
    }
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != oldWidget.initialCategory) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(homeFilterProvider.notifier)
            .selectCategory(widget.initialCategory);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.canvasColor,
      body: AchievementCelebrationListener(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                // 1. App Bar
                const _HomeAppBar(),

                // Identity Status Card (Supporting Phase 03 guest upgrade & user identification)
                const _UserIdentityCard(),

                // 2. Hero Reflection Quotes Carousel
                SliverToBoxAdapter(
                  child: Center(
                    child: HeroQuotesCarousel(autoAdvance: widget.autoAdvance),
                  ),
                ),

                // 3. Sticky Search and Category Filter Bar
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverHeaderDelegate(
                    minHeight: 134,
                    maxHeight: 134,
                    child: const HomeSearchAndFilterBar(),
                  ),
                ),

                // 4. Small Achievements Summary
                const SliverToBoxAdapter(
                  child: Center(child: _HomeAchievementsSummary()),
                ),

                // 6. Companions Section Title & Counter
                const _BiographiesSectionHeader(),

                // 7. Companion Biographies Grid / Responsive Layout
                const _BiographiesGridSection(),

                // 8. Manuscript Colophon Footer
                const _ColophonFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeAppBar extends ConsumerWidget {
  const _HomeAppBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.asData?.value;

    return SliverAppBar(
      backgroundColor: context.canvasColor,
      elevation: 0,
      pinned: false,
      floating: true,
      centerTitle: false,
      titleSpacing: 8,
      title: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/images/logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'سِيَرُ الصَّحَابَة',
              style: TextStyle(
                fontFamily: 'Aref Ruqaa',
                fontWeight: FontWeight.bold,
                fontSize: 19,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            const HomeSyncIndicator(),
          ],
        ),
      ),
      actions: [
        // Achievements entry (Phase 10)
        IconButton(
          key: const Key('home_achievements_button'),
          icon: Icon(
            Icons.emoji_events_outlined,
            color: context.goldColor,
          ),
          tooltip: 'الأوسمة والإنجازات',
          onPressed: () => context.push('/achievements'),
        ),
        // Admin entry (UX-only visibility; server security rules enforce authorization)
        if (user != null && user.isAdmin)
          TextButton.icon(
            icon: Icon(
              Icons.admin_panel_settings,
              size: 18,
              color: context.primaryAccent,
            ),
            label: Text(
              'لوحة التحكم',
              style: TextStyle(
                color: context.primaryAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            onPressed: () => context.push('/admin'),
          ),
        // Auth Actions
        if (user == null)
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: context.textSecondary,
            ),
            icon: AppDirectionalIcons.login(context, size: 18),
            label: const Text(
              'تسجيل الدخول',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 14),
            ),
            onPressed: () => context.push('/auth/login'),
          )
        else
          IconButton(
            icon: AppDirectionalIcons.logout(
              context,
              color: context.primaryAccent,
            ),
            tooltip: 'تسجيل الخروج',
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
      ],
    );
  }
}

class _UserIdentityCard extends ConsumerWidget {
  const _UserIdentityCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.asData?.value;
    if (user == null) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderSubtle),
            ),
            child: user.isAnonymous
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline,
                            size: 20,
                            color: context.goldColor,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'حساب زائر',
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: context.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: context.primaryAccent,
                        ),
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => const AccountLinkingDialog(),
                        ),
                        icon: const Icon(Icons.upgrade, size: 16),
                        label: const Text(
                          'ترقية الحساب وحفظ التقدم الدائم',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Icon(
                        Icons.verified_user,
                        size: 20,
                        color: context.goldColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            Text(
                              user.displayName ?? 'مستخدم دائم',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: context.textPrimary,
                              ),
                            ),
                            if (user.email != null)
                              Text(
                                user.email!,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 12,
                                  color: context.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => context.push('/achievements'),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.surfaceSecondary,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: context.goldColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.emoji_events,
                                size: 15,
                                color: context.goldColor,
                              ),
                              const SizedBox(width: 4),
                              Consumer(
                                builder: (context, ref, _) {
                                  final count = ref.watch(
                                    unlockedAchievementsCountProvider,
                                  );
                                  return Text(
                                    '$count أوسمة',
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: context.textSecondary,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _BiographiesSectionHeader extends ConsumerWidget {
  const _BiographiesSectionHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      filteredStorySummariesProvider.select(
        (async) => async.asData?.value.length,
      ),
    );

    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '۞',
                    style: TextStyle(color: context.goldColor, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: count != null
                      ? Text(
                          'تراجم الصحابة رضوان الله عليهم ($count)',
                          maxLines: 2,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Aref Ruqaa',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                            height: 1.3,
                          ),
                        )
                      : Text(
                          'جاري تحميل التراجم...',
                          maxLines: 2,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 16,
                            color: context.textSecondary,
                            height: 1.3,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BiographiesGridSection extends ConsumerWidget {
  const _BiographiesGridSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredStoriesAsync = ref.watch(filteredStorySummariesProvider);
    final totalCount = ref.watch(categoryStoryCountsProvider)['all'] ?? 0;

    return filteredStoriesAsync.when(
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
                        totalCount > 0
                            ? 'عرض كل السير ($totalCount)'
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
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: childAspectRatio,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final story = stories[index];
                  return CompanionCard(key: ValueKey(story.id), story: story);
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
            padding: const EdgeInsets.all(32),
            child: Text(
              'حدث خطأ أثناء تحميل السير: $err',
              style: TextStyle(color: context.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeAchievementsSummary extends ConsumerWidget {
  const _HomeAchievementsSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final achievementsAsync = ref.watch(achievementsOverviewProvider);

    return achievementsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        final unlocked = items.where((a) => a.isUnlocked).length;
        final total = items.length;
        if (total == 0) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          constraints: const BoxConstraints(maxWidth: 960),
          decoration: BoxDecoration(
            color: context.surfaceSecondary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.borderSubtle),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.push('/achievements'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.emoji_events, color: context.goldColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'الأوسمة والإنجازات',
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary,
                            ),
                          ),
                          Text(
                            'أكملت $unlocked من أصل $total وساماً',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 11,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      AppDirectionalIcons.chevronForward(context),
                      size: 11,
                      color: context.primaryAccent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ColophonFooter extends StatelessWidget {
  const _ColophonFooter();

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.only(top: 32, bottom: 24),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          children: [
            Text(
              '۞ ۞ ۞',
              style: TextStyle(
                color: context.goldColor,
                fontSize: 16,
                letterSpacing: 8,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'سِيَرُ الصَّحَابَةِ رَضِيَ اللَّهُ عَنْهُمْ',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'مستفاد من أمهات كتب التراجم والسير والتاريخ الإسلامي المعتمدة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 13,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'جميع الحقوق محفوظة © ${DateTime.now().year}',
              style: TextStyle(fontSize: 12, color: context.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliverHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget child;

  _SliverHeaderDelegate({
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
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_SliverHeaderDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        child != oldDelegate.child;
  }
}
