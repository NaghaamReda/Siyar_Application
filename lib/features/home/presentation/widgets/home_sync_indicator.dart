import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/core/sync/sync_status.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';

/// Subtle status indicator displaying offline-readiness and background sync state.
class HomeSyncIndicator extends ConsumerWidget {
  const HomeSyncIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(syncStatusProvider);

    return statusAsync.when(
      data: (status) {
        if (status.isSyncing) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.goldColor,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'مزامنة...',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 12,
                    color: context.goldColor,
                  ),
                ),
              ],
            ),
          );
        }

        if (status.phase == SyncPhase.error) {
          return Tooltip(
            message: 'يعمل دون اتصال — التراجم متوفرة بالكامل محلياً',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.borderSubtle.withValues(alpha: context.isDark ? 0.35 : 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off, size: 14, color: context.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    'محلي',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 11,
                      color: context.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Default idle: safe local storage ready
        return Tooltip(
          message: 'السير محفوظة ومحدثة محلياً',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.check_circle_outline,
              size: 16,
              color: context.goldColor,
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
