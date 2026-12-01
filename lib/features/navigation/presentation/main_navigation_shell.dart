import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';

import '../../auth/presentation/auth_providers.dart';

/// Navigation shell wrapping primary application destinations.
///
/// Provides responsive navigation:
/// - Desktop / Web (width >= 768px): Manuscript top navigation header.
/// - Mobile (width < 768px): 5-destination bottom navigation bar.
class MainNavigationShell extends ConsumerWidget {
  final Widget child;
  final String location;

  const MainNavigationShell({
    super.key,
    required this.child,
    required this.location,
  });

  int _calculateSelectedIndex() {
    if (location == '/') return 0;
    if (location.startsWith('/stories') || location.startsWith('/story')) return 1;
    if (location.startsWith('/explore') ||
        location.startsWith('/timeline') ||
        location.startsWith('/wisdom') ||
        location.startsWith('/references') ||
        location.startsWith('/quotes') ||
        location.startsWith('/learning')) {
      return 2;
    }
    if (location.startsWith('/favorites')) return 3;
    if (location.startsWith('/account')) return 4;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/stories');
        break;
      case 2:
        context.go('/explore');
        break;
      case 3:
        context.go('/favorites');
        break;
      case 4:
        context.go('/account');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.asData?.value;
    final isDesktop = MediaQuery.of(context).size.width >= 768;
    final selectedIndex = _calculateSelectedIndex();

    return Scaffold(
      backgroundColor: context.canvasColor,
      appBar: isDesktop
          ? PreferredSize(
              preferredSize: const Size.fromHeight(68),
              child: _buildDesktopTopNav(context, selectedIndex, user?.isAdmin == true),
            )
          : null,
      body: child,
      bottomNavigationBar: !isDesktop
          ? Container(
              decoration: BoxDecoration(
                color: context.surfaceColor,
                border: Border(
                  top: BorderSide(color: context.borderColor, width: 1.0),
                ),
              ),
              child: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: (idx) => _onItemTapped(idx, context),
                backgroundColor: context.surfaceColor,
                indicatorColor: context.goldColor.withValues(alpha: 0.16),
                elevation: 0,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined, color: context.textSecondary),
                    selectedIcon: Icon(Icons.home, color: context.primaryAccent),
                    label: 'الرئيسية',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined, color: context.textSecondary),
                    selectedIcon: Icon(Icons.menu_book, color: context.primaryAccent),
                    label: 'القصص',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.explore_outlined, color: context.textSecondary),
                    selectedIcon: Icon(Icons.explore, color: context.primaryAccent),
                    label: 'استكشاف',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.bookmark_outline, color: context.textSecondary),
                    selectedIcon: Icon(Icons.bookmark, color: context.goldColor),
                    label: 'المفضلة',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline, color: context.textSecondary),
                    selectedIcon: Icon(Icons.person, color: context.primaryAccent),
                    label: 'حسابي',
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildDesktopTopNav(BuildContext context, int selectedIndex, bool isAdmin) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(
          bottom: BorderSide(color: context.borderColor, width: 1.2),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            // Brand Logo & Title
            InkWell(
              onTap: () => context.go('/'),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'سير الصحابة',
                      style: TextStyle(
                        fontFamily: 'Aref Ruqaa',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: context.primaryAccent,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 32),

            // Navigation Links
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _navLink(
                      context,
                      label: 'الرئيسية',
                      route: '/',
                      isActive: location == '/',
                    ),
                    _navLink(
                      context,
                      label: 'القصص',
                      route: '/stories',
                      isActive: location.startsWith('/stories') ||
                          location.startsWith('/story'),
                    ),
                    _navLink(
                      context,
                      label: 'التصنيفات',
                      route: '/categories',
                      isActive: location.startsWith('/categories'),
                    ),
                    _navLink(
                      context,
                      label: 'استكشاف',
                      route: '/explore',
                      isActive: location.startsWith('/explore') ||
                          location.startsWith('/timeline') ||
                          location.startsWith('/wisdom') ||
                          location.startsWith('/references') ||
                          location.startsWith('/quotes'),
                    ),
                    _navLink(
                      context,
                      label: 'تعلم الأطفال',
                      route: '/learning',
                      isActive: location.startsWith('/learning'),
                    ),
                    _navLink(
                      context,
                      label: 'المفضلة',
                      route: '/favorites',
                      isActive: location.startsWith('/favorites'),
                    ),
                    _navLink(
                      context,
                      label: 'الإنجازات',
                      route: '/achievements',
                      isActive: location.startsWith('/achievements'),
                    ),
                  ],
                ),
              ),
            ),

            // Trailing Actions
            if (isAdmin)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: TextButton.icon(
                  onPressed: () => context.go('/admin'),
                  style: TextButton.styleFrom(
                    backgroundColor: context.surfaceElevated,
                    foregroundColor: context.primaryAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: context.borderSubtle),
                    ),
                  ),
                  icon: const Icon(Icons.admin_panel_settings, size: 18),
                  label: const Text(
                    'الإدارة',
                    style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
                  ),
                ),
              ),

            // Account Link
            IconButton(
              icon: Icon(
                location.startsWith('/account') ? Icons.person : Icons.person_outline,
                color: location.startsWith('/account')
                    ? context.primaryAccent
                    : context.textSecondary,
                size: 26,
              ),
              tooltip: 'حسابي',
              onPressed: () => context.go('/account'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navLink(
    BuildContext context, {
    required String label,
    required String route,
    required bool isActive,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextButton(
        onPressed: () => context.go(route),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          backgroundColor: isActive
              ? (context.isDark
                  ? context.goldColor.withValues(alpha: 0.18)
                  : const Color(0xFFEADBC0))
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: isActive
                ? BorderSide(
                    color: context.isDark
                        ? context.goldColor.withValues(alpha: 0.4)
                        : const Color(0xFFDECDB4),
                    width: 1,
                  )
                : BorderSide.none,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 16,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
            color: isActive
                ? (context.isDark ? context.goldColor : const Color(0xFF96442E))
                : context.textSecondary,
          ),
        ),
      ),
    );
  }
}
