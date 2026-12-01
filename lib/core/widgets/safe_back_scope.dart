import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Wraps a screen to ensure that system back events (Android hardware back button,
/// Android back gesture, or browser back navigation) safely pop the navigation stack
/// when possible, or gracefully navigate to [fallbackRoute] instead of unexpectedly
/// exiting the application.
class SafeBackScope extends StatelessWidget {
  /// The child widget (typically a [Scaffold]).
  final Widget child;

  /// The fallback route to navigate to via [context.go] when [context.canPop] is false.
  final String fallbackRoute;

  const SafeBackScope({
    super.key,
    required this.child,
    this.fallbackRoute = '/',
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallbackRoute);
        }
      },
      child: child,
    );
  }
}
