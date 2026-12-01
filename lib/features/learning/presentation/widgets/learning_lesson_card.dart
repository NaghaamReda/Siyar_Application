import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/learning_lesson.dart';
import '../learning_providers.dart';
import 'learning_progress_badge.dart';

/// Card presenting a single published educational lesson.
class LearningLessonCard extends ConsumerWidget {
  final LearningLesson lesson;
  final String? categoryName;

  const LearningLessonCard({
    super.key,
    required this.lesson,
    this.categoryName,
  });

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes == 0) return '$seconds ثانية';
    if (seconds == 0) return '$minutes دقيقة';
    return '$minutes د و $seconds ث';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(userLearningProgressProvider(lesson.id));
    final progress = progressAsync.asData?.value;
    final isDark = context.isDark;

    return Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF19253E), Color(0xFF131D31)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              )
            : const LinearGradient(
                colors: [Color(0xFFFBF6ED), Color(0xFFF5EBD8)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: progress?.isFullyCompleted == true
              ? context.goldColor
              : (isDark ? context.borderColor : const Color(0xFFE0D3BC)),
          width: progress?.isFullyCompleted == true ? 1.4 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x33000000) : const Color(0x0A2E2012),
            blurRadius: isDark ? 8 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            context.push('/learning/lesson/${lesson.id}');
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail area with duration & progress badges
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: isDark ? const Color(0xFF1B2841) : const Color(0xFFEADBC0),
                        child: (lesson.thumbnailUrl != null && lesson.thumbnailUrl!.isNotEmpty)
                            ? Image.network(
                                lesson.thumbnailUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _buildFallbackThumbnail(context),
                              )
                            : _buildFallbackThumbnail(context),
                      ),
                      // Top Badges: Category & Progress
                      Positioned(
                        top: 8,
                        right: 8,
                        left: 8,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (categoryName != null)
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2E2012).withValues(alpha: 0.75),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    categoryName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            const SizedBox(width: 6),
                            LearningProgressBadge(progress: progress, compact: true),
                          ],
                        ),
                      ),
                      // Bottom duration badge & Age range
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            lesson.ageRangeDisplay,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      if (lesson.durationSeconds != null)
                        Positioned(
                          bottom: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined, size: 10, color: Colors.white),
                                const SizedBox(width: 3),
                                Text(
                                  _formatDuration(lesson.durationSeconds!),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Content Details
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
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
                    if (lesson.description != null && lesson.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        lesson.description!,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 12,
                          color: context.textSecondary,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackThumbnail(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      color: isDark ? const Color(0xFF1B2841) : const Color(0xFFE5D5BA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.video_library_outlined,
              size: 36,
              color: isDark ? context.goldColor : const Color(0xFF96442E),
            ),
            const SizedBox(height: 4),
            Text(
              'درس مرئي',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 11,
                color: context.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
