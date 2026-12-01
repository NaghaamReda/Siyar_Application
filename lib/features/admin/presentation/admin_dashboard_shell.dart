import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../../core/config/firebase_regions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_directional_icons.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../stories/domain/story.dart';
import 'admin_providers.dart';
import 'sections/achievements_section.dart';
import 'sections/audit_log_section.dart';
import 'sections/categories_section.dart';
import 'sections/overview_section.dart';
import 'sections/quotes_section.dart';
import 'sections/references_section.dart';
import 'sections/settings_section.dart';
import 'sections/stories_section.dart';
import 'sections/story_editor_screen.dart';
import 'sections/timeline_section.dart';
import 'sections/users_section.dart';
import 'sections/wisdom_section.dart';
import 'sections/children_learning_section.dart';

/// Master responsive Arabic RTL Admin Dashboard shell.
class AdminDashboardShell extends ConsumerStatefulWidget {
  const AdminDashboardShell({super.key});

  @override
  ConsumerState<AdminDashboardShell> createState() =>
      _AdminDashboardShellState();
}

class _AdminDashboardShellState extends ConsumerState<AdminDashboardShell> {
  int _selectedNavIndex = 0;
  Story? _editingStory;
  bool _isEditingStory = false;

  final List<({String title, IconData icon})> _navItems = const [
    (title: 'نظرة عامة', icon: Icons.dashboard_outlined),
    (title: 'سِيَرُ الصحابة', icon: Icons.auto_stories_outlined),
    (title: 'التصنيفات والطبقات', icon: Icons.category_outlined),
    (title: 'الشواهد والأقوال', icon: Icons.format_quote_outlined),
    (title: 'الدروس والعبر', icon: Icons.lightbulb_outlined),
    (title: 'الخط الزمني', icon: Icons.timeline_outlined),
    (title: 'المراجع التوثيقية', icon: Icons.menu_book_outlined),
    (title: 'الأوسمة والإنجازات', icon: Icons.military_tech_outlined),
    (title: 'إدارة الحسابات', icon: Icons.people_outline),
    (title: 'تعلم الأطفال', icon: Icons.school_outlined),
    (title: 'سجل الرقابة', icon: Icons.history_outlined),
    (title: 'إعدادات المنظومة', icon: Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final actor = ref.watch(adminActorProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 720;

    final mainContent = Column(
      children: [
        // Top Navigation Header
        _buildHeader(actor, showMenuButton: isMobile),

        // Active Section or Story Editor
        Expanded(
          child: _isEditingStory
              ? StoryEditorScreen(
                  initialStory: _editingStory,
                  onBack: () {
                    setState(() {
                      _isEditingStory = false;
                      _editingStory = null;
                    });
                  },
                )
              : _buildSectionContent(),
        ),
      ],
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeBackScope(
        fallbackRoute: '/',
        child: Scaffold(
          backgroundColor: context.canvasColor,
          drawer: isMobile
              ? Drawer(
                  backgroundColor: context.isDark
                      ? const Color(0xFF131A29)
                      : const Color(0xFF2E2012),
                  child: SafeArea(
                    child: _buildSidebar(actor, isDrawer: true),
                  ),
                )
              : null,
          body: SafeArea(
            child: isMobile
                ? mainContent
                : Row(
                    children: [
                      // Sidebar Navigation (Right side in RTL)
                      _buildSidebar(actor, isDrawer: false),

                      // Main Content Area
                      Expanded(child: mainContent),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar(({String uid, String email}) actor, {bool isDrawer = false}) {
    final sidebarBg = context.isDark ? const Color(0xFF131A29) : const Color(0xFF2E2012);
    final sidebarBorder = context.isDark ? const Color(0xFF243656) : const Color(0xFF42301D);
    final goldAccent = context.isDark ? AppColors.darkGold : AppColors.gold;

    return Material(
      color: sidebarBg,
      child: SizedBox(
        width: 260,
        child: Column(
          children: [
            // Sidebar Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: sidebarBorder)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: goldAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '۞',
                      style: TextStyle(fontSize: 22, color: goldAccent),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'سِيَرُ الصَّحَابَة',
                          style: TextStyle(
                            color: context.isDark ? const Color(0xFFF4ECE1) : const Color(0xFFFBF8F0),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'serif',
                          ),
                        ),
                        Text(
                          'لوحة الإدارة المصرحة (مرحلة ٠٢/٠٣)',
                          style: TextStyle(
                            color: goldAccent,
                            fontSize: 11,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Nav Items List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
                itemCount: _navItems.length,
                itemBuilder: (context, index) {
                  final item = _navItems[index];
                  final isSelected =
                      !_isEditingStory && _selectedNavIndex == index;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      selected: isSelected,
                      selectedTileColor: goldAccent,
                      leading: Icon(
                        item.icon,
                        size: 20,
                        color: isSelected
                            ? const Color(0xFF2E2012)
                            : (context.isDark
                                ? const Color(0xFFC4B59D)
                                : const Color(0xFFDFCFAB)),
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          color: isSelected
                              ? const Color(0xFF2E2012)
                              : (context.isDark
                                  ? const Color(0xFFF4ECE1)
                                  : const Color(0xFFFBF8F0)),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      onTap: () {
                        if (isDrawer) {
                          Navigator.of(context).pop();
                        }
                        setState(() {
                          _selectedNavIndex = index;
                          _isEditingStory = false;
                          _editingStory = null;
                        });
                      },
                    ),
                  );
                },
              ),
            ),

            // Sidebar Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: sidebarBorder)),
              ),
              child: Column(
                children: [
                  ListTile(
                    dense: true,
                    leading: Icon(
                      AppDirectionalIcons.back(context),
                      color: goldAccent,
                      size: 18,
                    ),
                    title: Text(
                      'العودة للمنصة العامة',
                      style: TextStyle(
                        color: context.isDark
                            ? const Color(0xFFC4B59D)
                            : const Color(0xFFDFCFAB),
                        fontSize: 12,
                      ),
                    ),
                    onTap: () {
                      if (isDrawer) {
                        Navigator.of(context).pop();
                      }
                      context.go('/');
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: AppDirectionalIcons.logout(
                      context,
                      color: const Color(0xFF96442E),
                      size: 18,
                    ),
                    title: const Text(
                      'تسجيل الخروج',
                      style: TextStyle(color: Color(0xFF96442E), fontSize: 12),
                    ),
                    onTap: () async {
                      if (isDrawer) {
                        Navigator.of(context).pop();
                      }
                      await ref.read(authControllerProvider.notifier).signOut();
                      if (mounted) {
                        context.go('/auth/login');
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(({String uid, String email}) actor, {bool showMenuButton = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 600;
        final emerald =
            context.isDark ? AppColors.darkSuccess : const Color(0xFF2E6B47);

        return Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: context.surfaceElevated,
            border: Border(bottom: BorderSide(color: context.borderColor)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (showMenuButton) ...[
                Builder(
                  builder: (scaffoldContext) => IconButton(
                    icon: Icon(
                      Icons.menu,
                      color: context.textPrimary,
                    ),
                    tooltip: 'القائمة الرئيسية',
                    onPressed: () => Scaffold.of(scaffoldContext).openDrawer(),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              if (isCompact && !showMenuButton) ...[
                IconButton(
                  icon: Icon(
                    AppDirectionalIcons.back(context),
                    color: context.textPrimary,
                  ),
                  tooltip: 'العودة للمنصة العامة',
                  onPressed: () => context.go('/'),
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  _isEditingStory
                      ? 'محرر السير والتراجم'
                      : _navItems[_selectedNavIndex].title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isCompact) ...[
                    // System Region Pill
                    Tooltip(
                      message:
                          'منطقة الخدمات السحابية: الحوسبة (${FirebaseRegions.functionsRegion}) | البيانات (${FirebaseRegions.firestoreRegion})',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: emerald.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: emerald.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 4,
                              backgroundColor: emerald,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              FirebaseRegions.functionsRegion,
                              style: TextStyle(
                                fontSize: 10,
                                color: emerald,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  // Admin Identity Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? AppColors.darkElevatedNavy
                          : const Color(0xFFE9DCC0),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shield,
                          color: context.goldColor,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          actor.email,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionContent() {
    switch (_selectedNavIndex) {
      case 0:
        return OverviewSection(
          onNavigateToSection: (idx) {
            setState(() => _selectedNavIndex = idx);
          },
        );
      case 1:
        return StoriesSection(
          onEditStory: (story) {
            setState(() {
              _isEditingStory = true;
              _editingStory = story;
            });
          },
        );
      case 2:
        return const CategoriesSection();
      case 3:
        return const QuotesSection();
      case 4:
        return const WisdomSection();
      case 5:
        return const TimelineSection();
      case 6:
        return const ReferencesSection();
      case 7:
        return const AchievementsSection();
      case 8:
        return const UsersSection();
      case 9:
        return const ChildrenLearningSection();
      case 10:
        return const AuditLogSection();
      case 11:
        return const SettingsSection();
      default:
        return const Center(child: Text('القسم غير موجود'));
    }
  }
}
