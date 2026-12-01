import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/user_learning_progress.dart';

/// Reusable status badge indicating lesson completion status.
class LearningProgressBadge extends StatelessWidget {
  final UserLearningProgress? progress;
  final bool compact;

  const LearningProgressBadge({
    super.key,
    required this.progress,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (progress == null || (!progress!.isVideoCompleted && !progress!.quizCompleted)) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 4,
        ),
        decoration: BoxDecoration(
          color: context.surfaceSecondary,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: context.borderSubtle, width: 0.8),
        ),
        child: Text(
          'جديد',
          style: TextStyle(
            fontSize: compact ? 10 : 11,
            fontWeight: FontWeight.bold,
            color: context.textSecondary,
          ),
        ),
      );
    }

    if (progress!.isFullyCompleted) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 4,
        ),
        decoration: BoxDecoration(
          color: context.goldColor.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: context.goldColor, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, size: 12, color: context.goldColor),
            const SizedBox(width: 4),
            Text(
              'مكتمل بنجاح',
              style: TextStyle(
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.bold,
                color: context.isDark ? context.goldColor : context.primaryAccent,
              ),
            ),
          ],
        ),
      );
    }

    final successColor = context.isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E6B47);

    if (progress!.isVideoCompleted) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 4,
        ),
        decoration: BoxDecoration(
          color: successColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: successColor, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check, size: 12, color: successColor),
            const SizedBox(width: 4),
            Text(
              'تمت المشاهدة',
              style: TextStyle(
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.bold,
                color: successColor,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
