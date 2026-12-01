import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';

import '../domain/achievement.dart';
import 'achievements_providers.dart';
import 'widgets/achievement_card.dart';

enum AchievementFilter { all, unlocked, inProgress }
enum AchievementGroupFilter { all, general, learning }

/// Achievements Overview Screen for Siyar Al-Sahaba.
///
/// Features:
/// - Summary counter and percentage of unlocked badges.
/// - Filter tabs: All, Unlocked, In-Progress.
/// - Logical group filters: All, Stories, Children's Learning.
/// - Responsive layout adapting to mobile and tablet/desktop widths.
/// - Full RTL and manuscript aesthetic.
class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  AchievementFilter _selectedFilter = AchievementFilter.all;
  AchievementGroupFilter _selectedGroup = AchievementGroupFilter.all;

  @override
  void initState() {
    super.initState();
    // Proactively evaluate achievements on opening the screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(achievementsEvaluationServiceProvider).evaluateAndPersist();
    });
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(achievementsOverviewProvider);

    return SafeBackScope(
      fallbackRoute: '/',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.canvasColor,
          elevation: 0,
          leading: const AppBackButton(
            fallbackRoute: '/',
            tooltip: 'العودة',
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '۞',
                  style: TextStyle(color: context.goldColor, fontSize: 20),
                ),
                const SizedBox(width: 8),
                Text(
                  'لوحة الأوسمة والإنجازات',
                  style: TextStyle(
                    fontFamily: 'Amiri',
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
          child: overviewAsync.when(
            loading: () => Center(
              child: CircularProgressIndicator(color: context.goldColor),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'تعذر تحميل الأوسمة: $err',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 16,
                    color: context.primaryAccent,
                  ),
                ),
              ),
            ),
          data: (items) {
            final totalCount = items.length;
            final unlockedCount = items.where((i) => i.isUnlocked).length;
            final fraction = totalCount > 0 ? unlockedCount / totalCount : 0.0;

            final filteredItems = items.where((i) {
              final matchesGroup = switch (_selectedGroup) {
                AchievementGroupFilter.all => true,
                AchievementGroupFilter.general =>
                  i.achievement.group == Achievement.groupGeneral,
                AchievementGroupFilter.learning =>
                  i.achievement.group == Achievement.groupLearning,
              };
              if (!matchesGroup) return false;

              switch (_selectedFilter) {
                case AchievementFilter.all:
                  return true;
                case AchievementFilter.unlocked:
                  return i.isUnlocked;
                case AchievementFilter.inProgress:
                  return !i.isUnlocked;
              }
            }).toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Overview Summary Header Card
                      _buildSummaryCard(unlockedCount, totalCount, fraction),
                      const SizedBox(height: 20),

                      // 2. Group Category Selector
                      _buildGroupTabs(),
                      const SizedBox(height: 12),

                      // 3. Status Filter Tabs
                      _buildFilterTabs(
                        items.where((i) => i.isUnlocked).length,
                        items.where((i) => !i.isUnlocked).length,
                      ),
                      const SizedBox(height: 16),

                      // 4. Grid of achievements
                      if (filteredItems.isEmpty)
                        _buildEmptyState()
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 600;
                            if (isWide) {
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                      mainAxisExtent: 220,
                                    ),
                                itemCount: filteredItems.length,
                                itemBuilder: (context, index) {
                                  return AchievementCard(
                                    item: filteredItems[index],
                                  );
                                },
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredItems.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                return AchievementCard(
                                  item: filteredItems[index],
                                );
                              },
                            );
                          },
                        ),
                    ],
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

  Widget _buildGroupTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _groupChip(label: 'جميع الأقسام', group: AchievementGroupFilter.all),
          const SizedBox(width: 8),
          _groupChip(label: 'سير الصحابة', group: AchievementGroupFilter.general),
          const SizedBox(width: 8),
          _groupChip(
            label: 'إنجازات التعلم',
            group: AchievementGroupFilter.learning,
          ),
        ],
      ),
    );
  }

  Widget _groupChip({
    required String label,
    required AchievementGroupFilter group,
  }) {
    final isSelected = _selectedGroup == group;
    return InkWell(
      key: ValueKey('group_chip_${group.name}'),
      onTap: () {
        setState(() {
          _selectedGroup = group;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (context.isDark ? AppColors.darkSuccess : const Color(0xFF2E6B47))
              : context.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? (context.isDark ? AppColors.darkSuccess : const Color(0xFF2E6B47))
                : context.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? Colors.white
                : context.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(int unlocked, int total, double fraction) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.goldColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: context.isDark
                ? Colors.black.withValues(alpha: 0.25)
                : const Color(0xFF2E2012).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: context.surfaceSecondary,
              shape: BoxShape.circle,
              border: Border.all(color: context.goldColor, width: 2),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.emoji_events,
              color: context.goldColor,
              size: 32,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'حصاد المسيرة والأثر',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: context.goldColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$unlocked من $total أوسمة محققة',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 8,
                    backgroundColor: context.borderSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      context.goldColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs(int unlockedCount, int inProgressCount) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _filterChip(label: 'جميع الأوسمة', filter: AchievementFilter.all),
          const SizedBox(width: 8),
          _filterChip(
            label: 'المحققة ($unlockedCount)',
            filter: AchievementFilter.unlocked,
          ),
          const SizedBox(width: 8),
          _filterChip(
            label: 'قيد الإنجاز ($inProgressCount)',
            filter: AchievementFilter.inProgress,
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required AchievementFilter filter,
  }) {
    final isSelected = _selectedFilter == filter;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = filter;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? context.goldColor : context.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? context.goldColor
                : context.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? (context.isDark ? AppColors.darkMidnightNavy : const Color(0xFF241708))
                : context.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(Icons.filter_list_off, size: 40, color: context.textMuted),
          const SizedBox(height: 12),
          Text(
            _selectedFilter == AchievementFilter.unlocked
                ? 'لم يتم تحقيق أي وسام في هذا القسم بعد.'
                : 'لا توجد أوسمة قيد الإنجاز حالياً.',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 16,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
