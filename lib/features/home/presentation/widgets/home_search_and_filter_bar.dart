import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../home_providers.dart';

/// Sticky manuscript search input and category filter chips bar.
class HomeSearchAndFilterBar extends ConsumerStatefulWidget {
  const HomeSearchAndFilterBar({super.key});

  @override
  ConsumerState<HomeSearchAndFilterBar> createState() =>
      _HomeSearchAndFilterBarState();
}

class _HomeSearchAndFilterBarState
    extends ConsumerState<HomeSearchAndFilterBar> {
  late final TextEditingController _controller;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(homeFilterProvider).searchQuery;
    _controller = TextEditingController(text: initialQuery);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) {
        ref.read(homeFilterProvider.notifier).setSearchQuery(query);
      }
    });
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(homeFilterProvider.notifier).setSearchQuery('');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.canvasColor,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Search Input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Consumer(
                builder: (context, ref, _) {
                  final searchQuery = ref.watch(
                    homeFilterProvider.select((f) => f.searchQuery),
                  );

                  // Keep controller in sync if filter reset externally
                  if (_controller.text != searchQuery &&
                      !_controller.value.isComposingRangeValid) {
                    _controller.text = searchQuery;
                  }

                  return TextField(
                    controller: _controller,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 16,
                      color: context.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'ابحث باسم الصحابي، لقبه، أو مناقبه...',
                      hintStyle: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 15,
                        color: context.textMuted,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: context.goldColor,
                        size: 22,
                      ),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear,
                                color: context.primaryAccent,
                                size: 20,
                              ),
                              tooltip: 'مسح البحث',
                              onPressed: _clearSearch,
                            )
                          : null,
                      filled: true,
                      fillColor: context.surfaceColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: context.borderSubtle,
                          width: 1.0,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: context.borderSubtle,
                          width: 1.0,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: context.goldColor,
                          width: 1.8,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Horizontal Category Chips
          const _CategoryChipsRow(),
        ],
      ),
    );
  }
}

class _CategoryChipsRow extends ConsumerWidget {
  const _CategoryChipsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filterState = ref.watch(homeFilterProvider);
    final selectedCategoryId = filterState.selectedCategoryId;
    final showFavoritesOnly = filterState.showFavoritesOnly;
    final categoriesAsync = ref.watch(watchActiveCategoriesProvider);
    final counts = ref.watch(categoryStoryCountsProvider);
    final favCount = ref.watch(favoriteStoriesCountProvider);

    return categoriesAsync.when(
      data: (categories) {
        final allCount = counts['all'] ?? 0;
        return SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              // "All" chip
              _CategoryChip(
                label: 'الكل',
                count: allCount,
                isSelected: selectedCategoryId == null && !showFavoritesOnly,
                onTap: () {
                  if (showFavoritesOnly) {
                    ref.read(homeFilterProvider.notifier).toggleFavoritesOnly();
                  }
                  ref.read(homeFilterProvider.notifier).selectCategory(null);
                },
              ),
              const SizedBox(width: 8),
              // "Favorites" chip
              _CategoryChip(
                label: 'المفضلة',
                icon: Icons.bookmark,
                count: favCount,
                isSelected: showFavoritesOnly,
                onTap: () {
                  ref.read(homeFilterProvider.notifier).toggleFavoritesOnly();
                },
              ),
              const SizedBox(width: 8),
              // Specific category chips
              ...categories.map((cat) {
                final count = counts[cat.id] ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _CategoryChip(
                    label: cat.nameAr,
                    count: count,
                    isSelected:
                        selectedCategoryId == cat.id && !showFavoritesOnly,
                    onTap: () {
                      if (showFavoritesOnly) {
                        ref
                            .read(homeFilterProvider.notifier)
                            .toggleFavoritesOnly();
                      }
                      ref
                          .read(homeFilterProvider.notifier)
                          .selectCategory(cat.id);
                    },
                  ),
                );
              }),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 44),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  const _CategoryChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final chipBg = isSelected ? context.goldColor : context.surfaceColor;
    final chipBorder = isSelected ? context.goldColor : context.borderSubtle;
    final fgColor = isSelected
        ? (context.isDark
            ? AppColors.darkMidnightNavy
            : const Color(0xFF241708))
        : context.textSecondary;
    final badgeBg = isSelected
        ? (context.isDark
            ? AppColors.darkMidnightNavy.withValues(alpha: 0.2)
            : const Color(0x26241708))
        : (context.isDark
            ? context.borderSubtle
            : const Color(0x99E0D3BC));

    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: chipBg,
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          border: Border.all(color: chipBorder, width: 1.2),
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
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: fgColor,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: fgColor,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
