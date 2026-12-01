import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_colors.dart';
import '../theme_provider.dart';

/// Discreet, elegant theme toggle button designed for Auth headers and toolbars.
class ThemeToggleButton extends ConsumerWidget {
  final bool compact;

  const ThemeToggleButton({super.key, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    final isDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final icon = isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined;
    final tooltip = isDark ? 'التحويل للوضع الفاتح' : 'التحويل للوضع الداكن';
    final iconColor = isDark ? AppColors.darkGold : AppColors.gold;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              ref.read(appThemeModeProvider.notifier).toggleTheme();
            },
            child: Padding(
              padding: EdgeInsets.all(compact ? 6.0 : 8.0),
              child: Icon(
                icon,
                size: compact ? 20 : 22,
                color: iconColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
