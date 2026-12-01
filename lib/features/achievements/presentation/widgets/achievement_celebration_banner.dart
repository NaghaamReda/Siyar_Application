import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../achievements_providers.dart';
import '../../domain/achievement.dart';

/// Shows a lightweight, manuscript-themed celebratory notification banner
/// when an achievement is unlocked.
void showAchievementCelebrationSnackBar(
  BuildContext context,
  Achievement achievement,
) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 4),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: context.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.goldColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: context.isDark
                    ? Colors.black.withValues(alpha: 0.35)
                    : const Color(0xFF2E2012).withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.surfaceSecondary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.goldColor,
                    width: 1.2,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.emoji_events,
                  color: context.goldColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مبارك! وسام جديد محقق ۞',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: context.primaryAccent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      achievement.titleAr,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Helper listener widget that automatically triggers celebration feedback
/// on newly unlocked achievements emitted from the stream.
class AchievementCelebrationListener extends ConsumerWidget {
  final Widget child;

  const AchievementCelebrationListener({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<Achievement>>(achievementCelebrationStreamProvider, (
      prev,
      next,
    ) {
      final ach = next.asData?.value;
      if (ach != null) {
        showAchievementCelebrationSnackBar(context, ach);
      }
    });

    return child;
  }
}
