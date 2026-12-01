import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_directional_icons.dart';

/// Standard, accessible, RTL-aware back button for secondary and detail screens.
///
/// Guarantees:
/// - Semantic directionality: In RTL (Arabic), points right toward the previous context.
/// - Minimum touch target of 48x48 points on mobile and web.
/// - Safe navigation: pops GoRouter history when available; falls back to [fallbackRoute]
///   when opened directly without prior history.
/// - Consistent manuscript visual styling.
class AppBackButton extends StatelessWidget {
  /// Route to navigate to if [context.canPop()] is false.
  final String fallbackRoute;

  /// Optional tooltip and semantic label (defaults to 'رجوع').
  final String tooltip;

  /// Optional custom tap handler. If provided, overrides default pop/fallback navigation.
  final VoidCallback? onPressed;

  /// Custom icon color (defaults to manuscript brown `Color(0xFF2E2012)`).
  final Color? color;

  /// Custom icon size (defaults to 20).
  final double iconSize;

  const AppBackButton({
    super.key,
    this.fallbackRoute = '/',
    this.tooltip = 'رجوع',
    this.onPressed,
    this.color,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ??
        theme.appBarTheme.iconTheme?.color ??
        theme.iconTheme.color ??
        theme.colorScheme.onSurface;

    return Semantics(
      button: true,
      label: tooltip,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
        ),
        child: IconButton(
          icon: Icon(
            AppDirectionalIcons.back(context),
            color: effectiveColor,
            size: iconSize,
          ),
          tooltip: tooltip,
          splashRadius: 24,
          constraints: const BoxConstraints(
            minWidth: 48,
            minHeight: 48,
          ),
          onPressed: () {
            if (onPressed != null) {
              onPressed!();
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go(fallbackRoute);
            }
          },
        ),
      ),
    );
  }
}
