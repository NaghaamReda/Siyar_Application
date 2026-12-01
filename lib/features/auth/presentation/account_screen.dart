import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/app_directional_icons.dart';

import '../../achievements/presentation/achievements_providers.dart';
import '../../home/presentation/home_providers.dart';
import '../domain/app_user.dart';
import 'account_linking_dialog.dart';
import 'auth_providers.dart';

/// Screen presenting user profile, reading continuity, favorites, achievements, and session actions.
///
/// Invariants:
/// - Isolated per active authenticated or guest session.
/// - Admin access button is only visible when [AppUser.isAdmin] is true.
/// - Never exposes sensitive authentication tokens or credentials.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.asData?.value;
    final continueReadingAsync = ref.watch(continueReadingStoryProvider);
    final unfinishedList = ref.watch(userUnfinishedProgressListProvider);
    final favoritesCount = ref.watch(favoriteStoriesCountProvider);
    final achievementsAsync = ref.watch(achievementsOverviewProvider);
    final themeMode = ref.watch(appThemeModeProvider);

    final unlockedCount = achievementsAsync.asData?.value
            .where((a) => a.isUnlocked)
            .length ??
        0;
    final totalAchievements = achievementsAsync.asData?.value.length ?? 0;

    return Scaffold(
      backgroundColor: context.canvasColor,
      appBar: AppBar(
        title: Text(
          'حسابي',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: context.textPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: context.surfaceColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: context.borderColor),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: [
            // User Identity Card
            _buildUserCard(context, ref, user),
            const SizedBox(height: 20),

            // Continue Reading Section (مواصلة القراءة)
            _buildSectionHeader(
              context,
              'مواصلة القراءة',
              Icons.auto_stories,
              onViewAll: unfinishedList.length > 1
                  ? () => context.push('/account/continue-reading')
                  : null,
              viewAllText: 'عرض الكل (${unfinishedList.length})',
            ),
            const SizedBox(height: 8),
            continueReadingAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
                ),
              ),
              error: (_, _) => const SizedBox.shrink(),
              data: (story) {
                if (story == null) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: context.textSecondary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'لم تبدأ قراءة أي سيرة بعد. ابدأ بقراءة سيرة لتتمكن من متابعتها هنا.',
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 13,
                              color: context.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return Container(
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.surfaceElevated,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: context.goldColor, width: 1.2),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        story.medallion,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: context.primaryAccent,
                        ),
                      ),
                    ),
                    title: Text(
                      story.name,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: context.textPrimary,
                      ),
                    ),
                    subtitle: story.laqab != null && story.laqab!.isNotEmpty
                        ? Text(
                            story.laqab!,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 12,
                              color: context.primaryAccent,
                            ),
                          )
                        : null,
                    trailing: ElevatedButton(
                      onPressed: () => context.push('/story/${story.id}'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.primaryAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'متابعة',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),

            // Reading History Section (سجل القراءة)
            _buildReadingHistorySection(context, ref),
            const SizedBox(height: 20),

            // Shortcuts Grid: Favorites & Achievements
            _buildSectionHeader(context, 'النشاط والمحفوظات', Icons.bookmark_outline),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    title: 'المفضلة',
                    subtitle: '$favoritesCount سيرة محفوظة',
                    icon: Icons.bookmark,
                    iconColor: context.goldColor,
                    onTap: () => context.go('/favorites'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionCard(
                    context,
                    title: 'الإنجازات',
                    subtitle: totalAchievements > 0
                        ? '$unlockedCount من $totalAchievements أوسمة'
                        : 'عرض الأوسمة',
                    icon: Icons.military_tech,
                    iconColor: context.primaryAccent,
                    onTap: () => context.push('/achievements'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildActionCard(
              context,
              title: 'تعلم الأطفال',
              subtitle: 'قصص ومعلومات إسلامية مبسطة مع دروس واختبارات',
              icon: Icons.school_outlined,
              iconColor: const Color(0xFF2E6B47),
              onTap: () => context.push('/learning'),
            ),
            const SizedBox(height: 20),

            // Appearance / المظهر (User Settings)
            _buildSectionHeader(context, 'المظهر ونمط العرض', Icons.palette_outlined),
            const SizedBox(height: 8),
            _buildAppearanceCard(context, ref, themeMode),
            const SizedBox(height: 20),

            // Admin Access (if privileged)
            if (user?.isAdmin == true) ...[
              _buildSectionHeader(context, 'لوحة التحكم والإدارة', Icons.admin_panel_settings),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: ListTile(
                  leading: Icon(Icons.admin_panel_settings, color: context.primaryAccent),
                  title: Text(
                    'لوحة إدارة سير الصحابة',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: context.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'إدارة المحتوى وتعيين الصلاحيات والمزامنة',
                    style: TextStyle(fontFamily: 'Amiri', fontSize: 12, color: context.textSecondary),
                  ),
                  trailing: Icon(
                    AppDirectionalIcons.chevronForward(context),
                    size: 14,
                    color: context.textSecondary,
                  ),
                  onTap: () => context.push('/admin'),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // About Application / Typography Notice
            _buildSectionHeader(context, 'عن التطبيق', Icons.info_outline),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سير الصحابة رضي الله عنهم',
                    style: TextStyle(
                      fontFamily: 'Aref Ruqaa',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.primaryAccent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'تطبيق توثيقي شامل يعرض سِيَر وأعلام صحابة رسول الله ﷺ وفق تسلسل علمي تاريخي ومصادر معتمدة، مع دعم القراءة بدون إنترنت والبحث الدقيق والخطوط المخطوطية الأصيلة (الأميري ورقعة عارف).',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 13,
                      height: 1.5,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Sign out button (if authenticated)
            if (user != null && !user.isAnonymous)
              OutlinedButton.icon(
                onPressed: () => _confirmSignOut(context, ref),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: context.primaryAccent),
                  foregroundColor: context.primaryAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: AppDirectionalIcons.logout(
                  context,
                  color: context.primaryAccent,
                  size: 20,
                ),
                label: const Text(
                  'تسجيل الخروج',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceCard(
    BuildContext context,
    WidgetRef ref,
    ThemeMode currentMode,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette_outlined, size: 20, color: context.primaryAccent),
              const SizedBox(width: 8),
              Text(
                'سمة العرض (المظهر)',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'اختر النمط المناسب للقراءة ليلًا أو نهارًا:',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 13,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildThemeOption(
                  context: context,
                  title: 'فاتح',
                  subtitle: 'الرق الأصيل',
                  icon: Icons.light_mode_outlined,
                  isSelected: currentMode == ThemeMode.light,
                  onTap: () {
                    ref.read(appThemeModeProvider.notifier).setLight();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOption(
                  context: context,
                  title: 'داكن',
                  subtitle: 'سواد المخطوط',
                  icon: Icons.dark_mode_outlined,
                  isSelected: currentMode == ThemeMode.dark,
                  onTap: () {
                    ref.read(appThemeModeProvider.notifier).setDark();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOption(
                  context: context,
                  title: 'تلقائي',
                  subtitle: 'حسب الجهاز',
                  icon: Icons.brightness_auto_outlined,
                  isSelected: currentMode == ThemeMode.system,
                  onTap: () {
                    ref.read(appThemeModeProvider.notifier).setSystem();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final activeBorderColor = context.goldColor;
    final inactiveBorderColor = context.borderSubtle;
    final activeBg = context.goldColor.withValues(alpha: 0.12);
    final inactiveBg = context.canvasColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$title - $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: isSelected ? activeBg : inactiveBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? activeBorderColor : inactiveBorderColor,
                width: isSelected ? 1.8 : 1.0,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected ? context.goldColor : context.textSecondary,
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? context.goldColor : context.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 10,
                    color: context.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReadingHistorySection(BuildContext context, WidgetRef ref) {
    final completedAsync = ref.watch(completedStoriesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        completedAsync.when(
          data: (stories) => _buildSectionHeader(
            context,
            'سجل القراءة (${stories.length})',
            Icons.fact_check_outlined,
            onViewAll: stories.length > 2
                ? () => context.push('/account/reading-history')
                : null,
            viewAllText: 'عرض الكل',
          ),
          loading: () => _buildSectionHeader(
            context,
            'سجل القراءة',
            Icons.fact_check_outlined,
          ),
          error: (_, _) => _buildSectionHeader(
            context,
            'سجل القراءة',
            Icons.fact_check_outlined,
          ),
        ),
        const SizedBox(height: 8),
        completedAsync.when(
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CircularProgressIndicator(color: context.goldColor),
            ),
          ),
          error: (err, _) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Text(
              'تعذر تحميل سجل القراءة: $err',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 13,
                color: context.primaryAccent,
              ),
            ),
          ),
          data: (stories) {
            if (stories.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_toggle_off,
                      color: context.textSecondary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'لم تكمل قراءة أي سيرة بعد. عندما تتم قراءة سيرة صحابي وتضغط «إتمام القراءة»، ستُوثق هنا في سجلك المبارك.',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 13,
                          color: context.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            // Compact preview: render at most 2 items
            final previewStories = stories.take(2).toList();

            return Column(
              children: [
                ...previewStories.map((story) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: context.goldColor,
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: context.isDark ? Colors.black26 : const Color(0x082E2012),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: context.surfaceElevated,
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(
                            BorderSide(color: context.goldColor, width: 1.2),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          story.medallion,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: context.primaryAccent,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              story.name,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: context.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.surfaceElevated,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: context.goldColor,
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 10,
                                  color: context.goldColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'تمت القراءة',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: context.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      subtitle: story.laqab != null && story.laqab!.isNotEmpty
                          ? Text(
                              story.laqab!,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 12,
                                color: context.primaryAccent,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      trailing: OutlinedButton(
                        onPressed: () => context.push('/story/${story.id}'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.primaryAccent,
                          side: BorderSide(color: context.goldColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'إعادة القراءة',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                if (stories.length > 2)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Center(
                      child: TextButton.icon(
                        onPressed: () => context.push('/account/reading-history'),
                        icon: Icon(
                          AppDirectionalIcons.chevronForward(context),
                          size: 13,
                          color: context.primaryAccent,
                        ),
                        label: Text(
                          'عرض باقي السجل (${stories.length - 2} سيرة أخرى)',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: context.primaryAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon, {
    VoidCallback? onViewAll,
    String? viewAllText,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: context.primaryAccent),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        if (onViewAll != null) ...[
          const Spacer(),
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              foregroundColor: context.primaryAccent,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(48, 36),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  viewAllText ?? 'عرض الكل',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: context.primaryAccent,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  AppDirectionalIcons.chevronForward(context),
                  size: 12,
                  color: context.primaryAccent,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildUserCard(BuildContext context, WidgetRef ref, AppUser? user) {
    final isGuest = user == null || user.isAnonymous;

    final isDark = context.isDark;

    return Container(
      padding: const EdgeInsets.all(18),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x33000000) : const Color(0x0A2E2012),
            blurRadius: isDark ? 10 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(
                    BorderSide(color: context.goldColor, width: 1.5),
                  ),
                ),
                child: Icon(
                  isGuest ? Icons.person_outline : Icons.person,
                  size: 32,
                  color: context.primaryAccent,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isGuest
                          ? 'حساب ضيف'
                          : (user.displayName ?? user.email ?? 'مستخدم سير الصحابة'),
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isGuest
                          ? 'البيانات تُحفظ محلياً على هذا الجهاز'
                          : (user.email ?? user.uid),
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 13,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isGuest) ...[
            const SizedBox(height: 16),
            Divider(color: context.borderSubtle, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => context.push('/auth/login'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.primaryAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'تسجيل الدخول',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.push('/auth/register'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: context.primaryAccent),
                      foregroundColor: context.primaryAccent,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'إنشاء حساب',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => const AccountLinkingDialog(),
                );
              },
              icon: Icon(Icons.link, size: 18, color: context.goldColor),
              label: Text(
                'ربط هذا الحساب لحفظ التقدم',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: iconColor, size: 26),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 12,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text(
          'تأكيد تسجيل الخروج',
          style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, color: context.textPrimary),
        ),
        content: Text(
          'هل ترغب بالتأكيد في تسجيل الخروج من حسابك؟',
          style: TextStyle(fontFamily: 'Amiri', color: context.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('إلغاء', style: TextStyle(fontFamily: 'Amiri', color: context.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.primaryAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('خروج', style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) {
        context.go('/auth/login');
      }
    }
  }
}
