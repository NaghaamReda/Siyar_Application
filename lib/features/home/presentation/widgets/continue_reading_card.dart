import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../home_providers.dart';

/// Card showing the user's active in-progress reading session.
///
/// Invariants:
/// - Scoped to active authenticated/guest UID.
/// - Safe handling of null timestamps.
/// - Excludes unpublished or deleted stories.
class ContinueReadingCard extends ConsumerWidget {
  const ContinueReadingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final continueStoryAsync = ref.watch(continueReadingStoryProvider);

    return continueStoryAsync.when(
      data: (story) {
        if (story == null) return const SizedBox.shrink();

        final bgGradient = context.isDark
            ? const LinearGradient(
                colors: [Color(0xFF19253E), Color(0xFF131D31)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              )
            : const LinearGradient(
                colors: [Color(0xFFF8EFDC), Color(0xFFF2E7CF)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              );

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          constraints: const BoxConstraints(maxWidth: 960),
          decoration: BoxDecoration(
            gradient: bgGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: context.isDark
                  ? context.goldColor.withValues(alpha: 0.6)
                  : const Color(0xFFB08A3E),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: context.isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : const Color(0xFF2E2012).withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                // Medallion
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.goldColor,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    story.medallion,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: context.primaryAccent,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Title and Prompt
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'مواصلة القراءة',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.goldColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        story.name,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Action Button
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.goldColor,
                      foregroundColor: context.isDark
                          ? AppColors.darkMidnightNavy
                          : const Color(0xFF241708),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.menu_book, size: 18),
                    label: const Text(
                      'استكمال',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    onPressed: () => context.push('/story/${story.id}'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
