import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';

import '../admin_providers.dart';

/// Overview section displaying live metrics and system health.
class OverviewSection extends ConsumerWidget {
  final Function(int sectionIndex)? onNavigateToSection;

  const OverviewSection({super.key, this.onNavigateToSection});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(adminMetricsProvider);
    final isNarrow = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 16 : 24,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Banner
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نظرة عامة على المنظومة',
                    style: TextStyle(
                      fontSize: isNarrow ? 20 : 24,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'إحصائيات حية ومباشرة من قاعدة البيانات (me-central2)',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.surfaceElevated,
                  foregroundColor: context.textPrimary,
                  side: BorderSide(color: context.borderColor),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: () =>
                    ref.read(adminMetricsProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('تحديث الإحصائيات'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          metricsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (error, _) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF96442E).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF96442E)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFF96442E)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'فشل تحميل الإحصائيات الحية: $error',
                      style: const TextStyle(color: Color(0xFF96442E)),
                    ),
                  ),
                ],
              ),
            ),
            data: (metrics) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Metrics Cards Grid
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'إجمالي السير الموثقة',
                      value: '${metrics.totalStories}',
                      subtitle:
                          '${metrics.publishedStories} منشور • ${metrics.draftStories} مسودة',
                      icon: Icons.auto_stories,
                      badgeColor: context.goldColor,
                      onTap: () => onNavigateToSection?.call(1),
                    ),
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'التصنيفات والطبقات',
                      value: '${metrics.totalCategories}',
                      subtitle: 'مجموعات الصحابة المعتمدة',
                      icon: Icons.category,
                      badgeColor: const Color(0xFF5C4830),
                      onTap: () => onNavigateToSection?.call(2),
                    ),
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'الشواهد النبوية',
                      value: '${metrics.totalQuotes}',
                      subtitle: 'أحاديث الشاشة الرئيسية',
                      icon: Icons.format_quote,
                      badgeColor: const Color(0xFF8A6B2D),
                      onTap: () => onNavigateToSection?.call(3),
                    ),
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'الدروس والعبر',
                      value: '${metrics.totalWisdom}',
                      subtitle: 'تأملات عقدية وتربوية',
                      icon: Icons.lightbulb,
                      badgeColor: const Color(0xFF2E6B47),
                      onTap: () => onNavigateToSection?.call(4),
                    ),
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'الخط الزمني',
                      value: '${metrics.totalTimeline}',
                      subtitle: 'محطات البعثة والخلافة',
                      icon: Icons.timeline,
                      badgeColor: const Color(0xFF38607A),
                      onTap: () => onNavigateToSection?.call(5),
                    ),
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'المراجع المعتمدة',
                      value: '${metrics.totalReferences}',
                      subtitle: 'أمهات كتب التراجم والسير',
                      icon: Icons.menu_book,
                      badgeColor: const Color(0xFF854B20),
                      onTap: () => onNavigateToSection?.call(6),
                    ),
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'أوسمة الإنجاز',
                      value: '${metrics.totalAchievements}',
                      subtitle: 'مسارات القراءة والختم',
                      icon: Icons.military_tech,
                      badgeColor: context.goldColor,
                      onTap: () => onNavigateToSection?.call(7),
                    ),
                    _buildMetricCard(
                      context,
                      isNarrow: isNarrow,
                      title: 'الحسابات المسجلة',
                      value: '${metrics.totalUsers}',
                      subtitle: 'مستخدمو المنصة النشطون',
                      icon: Icons.people_outline,
                      badgeColor: context.primaryAccent,
                      onTap: () => onNavigateToSection?.call(8),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // System Integrity & Notice Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.verified_user,
                            color: context.isDark
                                ? AppColors.darkSuccess
                                : const Color(0xFF2E6B47),
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'حالة وضوابط الأمان الإدارية',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '• الصلاحيات الإدارية مفروضة سيادياً عبر قواعد Firestore Security Rules و Firebase Custom Claims.\n'
                        '• النصوص النثرية لـ 127 صحابياً محمية ببروتوكول التأكيد الصريح ضد التعديل غير المقصود.\n'
                        '• السلامة المرجعية مفروضة: يُمنع حذف التصنيفات أو المراجع المرتبطة بسير نشطة.\n'
                        '• كافة العمليات الإدارية مسجلة وموثقة في سجل الرقابة audit_logs مع منع التزوير.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.7,
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'آخر حساب حي: ${metrics.lastCalculatedAt.toLocal().toString().split('.').first}',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: context.goldColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color badgeColor,
    VoidCallback? onTap,
    bool isNarrow = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: isNarrow ? double.infinity : 260,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: context.isDark ? 0.2 : 0.04,
              ),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: badgeColor, size: 24),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: context.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
