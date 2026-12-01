import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/achievement.dart';
import '../achievements_providers.dart';

/// Manuscript-styled card presenting a single achievement badge with status.
///
/// Features:
/// - Distinct visual and semantic indicators for unlocked vs locked states (non-color-only).
/// - Shows progress bar and fraction when locked.
/// - Shows earned timestamp and verified badge when unlocked.
/// - Fully RTL and accessible.
class AchievementCard extends StatelessWidget {
  final AchievementItemUiModel item;

  const AchievementCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final a = item.achievement;
    final isUnlocked = item.isUnlocked;

    final semanticLabel = isUnlocked
        ? 'وسام محقق: ${a.titleAr}. ${a.descriptionAr}.'
        : 'وسام قيد الإنجاز: ${a.titleAr}. ${a.descriptionAr}. التقدم: ${item.progressValue} من ${item.targetValue}.';

    return Semantics(
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isUnlocked ? context.surfaceSecondary : context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUnlocked
                ? context.goldColor
                : context.borderSubtle,
            width: isUnlocked ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: context.isDark
                  ? Colors.black.withValues(alpha: 0.2)
                  : const Color(0xFF2E2012).withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Medallion icon container
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? context.goldColor.withValues(alpha: 0.15)
                        : context.surfaceSecondary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isUnlocked
                          ? context.goldColor
                          : context.borderSubtle,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isUnlocked ? Icons.emoji_events : Icons.lock_outline,
                    color: isUnlocked
                        ? context.goldColor
                        : context.textMuted,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),

                // Title and description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (a.group == Achievement.groupLearning)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: context.surfaceSecondary,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: context.goldColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              'إنجازات التعلم',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: context.goldColor,
                              ),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              a.titleAr,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                          if (isUnlocked)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: context.surfaceSecondary,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: context.goldColor,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check,
                                    size: 14,
                                    color: context.goldColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'مُحقَّق',
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.descriptionAr,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 14,
                          color: context.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Bottom progress bar or unlock date
            if (isUnlocked) ...[
              Row(
                children: [
                  Icon(
                    Icons.workspace_premium,
                    size: 16,
                    color: context.goldColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    item.unlockedAt != null
                        ? 'تم الإنجاز: ${_formatDate(item.unlockedAt!)}'
                        : 'تم تحقيق هذا الإنجاز بنجاح',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 13,
                      color: context.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ] else ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'التقدم نحو الهدف',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 12,
                            color: context.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${item.progressValue} من ${item.targetValue}',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: item.progressFraction,
                      minHeight: 6,
                      backgroundColor: context.borderSubtle,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        context.goldColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }
}
