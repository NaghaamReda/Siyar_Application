import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../home/presentation/home_providers.dart';
import '../../stories/domain/story.dart';

/// Full screen presenting all in-progress / unfinished companion biographies.
class ContinueReadingListScreen extends ConsumerWidget {
  const ContinueReadingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unfinishedAsync = ref.watch(unfinishedStoriesProvider);

    return SafeBackScope(
      fallbackRoute: '/account',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.surfaceColor,
          elevation: 0,
          leading: const AppBackButton(fallbackRoute: '/account'),
          centerTitle: true,
          title: Text(
            'السير قيد القراءة',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(
              color: context.borderColor,
              height: 1,
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: unfinishedAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذر تحميل السير قيد القراءة: $err',
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 14,
                      color: AppColors.rust,
                    ),
                  ),
                ),
              ),
              data: (stories) {
                if (stories.isEmpty) {
                  return _buildEmptyState(context);
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: stories.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'سير قيد المتابعة (${stories.length})',
                              style: const TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.rust,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: context.surfaceSecondary,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: context.goldColor.withAlpha(51)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.auto_stories, color: context.primaryAccent, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    'قيد القراءة',
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: context.primaryAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final story = stories[index - 1];
                    return _buildUnfinishedCard(context, story);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_stories_outlined,
              size: 56,
              color: context.textMuted,
            ),
            const SizedBox(height: 16),
            Text(
              'لا توجد سِيَر قيد القراءة حالياً',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'عندما تبدأ بقراءة سيرة، ستظهر هنا لتتمكن من مواصلتها من حيث توقفت.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 14,
                color: context.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => context.go('/stories'),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.primaryAccent,
                foregroundColor: context.isDark ? AppColors.darkMidnightNavy : AppColors.parchmentLight,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.menu_book, size: 18),
              label: const Text(
                'استكشف القصص والسير',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnfinishedCard(BuildContext context, Story story) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.borderColor,
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: context.isDark ? Colors.black26 : const Color(0x062E2012),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push('/story/${story.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(
                      BorderSide(color: context.goldColor, width: 1.2),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    story.medallion,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.primaryAccent,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        story.name,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.bold,
                          fontSize: 15.5,
                          color: context.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (story.laqab != null && story.laqab!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          story.laqab!,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 12,
                            color: context.primaryAccent,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => context.push('/story/${story.id}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.primaryAccent,
                    foregroundColor: context.isDark ? AppColors.darkMidnightNavy : AppColors.parchmentLight,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'متابعة',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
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
