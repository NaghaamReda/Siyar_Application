import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/sync/sync_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../bookmarks/domain/bookmark_repository.dart';
import '../../../categories/domain/category.dart';
import '../../../stories/domain/story_summary.dart';
import '../home_providers.dart';

/// Manuscript companion biography card displaying medallion, title, teaser, and categories.
///
/// Invariant: Renders historical prose verbatim with zero modification.
class CompanionCard extends ConsumerWidget {
  final StorySummary story;

  const CompanionCard({super.key, required this.story});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBookmarked = ref.watch(
      userBookmarksMapProvider.select(
        (async) => async.asData?.value.contains(story.id) ?? false,
      ),
    );
    final isCompleted = ref.watch(
      userCompletedStoryIdsProvider.select((set) => set.contains(story.id)),
    );
    final categoryNames = ref.watch(categoryNameMapProvider);

    final borderColor = isCompleted
        ? context.goldColor
        : context.borderSubtle.withValues(alpha: context.isDark ? 0.35 : 0.7);

    final bgGradient = context.isDark
        ? const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF19253E), Color(0xFF131D31)],
          )
        : const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFFBF6ED), Color(0xFFF5EBD8)],
          );

    return Container(
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        border: Border.fromBorderSide(
          BorderSide(
            color: borderColor,
            width: isCompleted ? 1.4 : 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: context.isDark ? Colors.black38 : const Color(0x0E2E2012),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        child: InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          onTap: () => context.push('/story/${story.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top row: Medallion, Name, Laqab, and Bookmark Action
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Calligraphic Medallion Initial
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.surfaceElevated,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: context.goldColor, width: 1.3),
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
                    const SizedBox(width: 10),
                    // Name & Laqab
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            story.name,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (story.laqab != null &&
                              story.laqab!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              story.laqab!,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 12,
                                color: context.primaryAccent,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Bookmark / Favorite Toggle Button
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                          color: isBookmarked
                              ? context.goldColor
                              : context.textSecondary,
                          size: 22,
                        ),
                        tooltip: isBookmarked
                            ? 'إزالة من المفضلة'
                            : 'إضافة إلى المفضلة',
                        onPressed: () async {
                          final user = await ensureActiveUserSession(ref);
                          if (user == null) return;
                          final repo = ref.read(
                            progressRepositoryProvider,
                          ) as BookmarkRepository;
                          await repo.toggleBookmark(user.uid, story.id);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Teaser sentence (verbatim historical prose)
                Expanded(
                  child: Text(
                    story.teaser,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 13,
                      height: 1.4,
                      color: context.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Category Pills & Status
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.surfaceElevated,
                          borderRadius: const BorderRadius.all(Radius.circular(6)),
                          border: Border.all(
                            color: context.goldColor,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 11,
                              color: context.goldColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'تمت القراءة',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ...story.categoryIds.map((catId) {
                      final title = Category.getArabicName(
                        catId,
                        defaultName: categoryNames[catId],
                      );
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.surfaceElevated,
                          borderRadius: const BorderRadius.all(Radius.circular(6)),
                          border: Border.all(
                            color: context.borderSubtle.withValues(alpha: context.isDark ? 0.3 : 0.6),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 10.5,
                            color: context.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }),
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
