import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_directional_icons.dart';

/// Gateway cards for the three educational discovery routes.
class EducationalPortalsSection extends StatelessWidget {
  const EducationalPortalsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      constraints: const BoxConstraints(maxWidth: 960),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Text(
                  '۞',
                  style: TextStyle(color: context.goldColor, fontSize: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'أبواب المعرفة والاكتشاف',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 600;

              final children = [
                const _PortalCard(
                  title: 'المسيرة التاريخية',
                  subtitle: '١٤ محطة كبرى من البعثة إلى الفتوحات',
                  icon: Icons.history_edu,
                  route: '/timeline',
                ),
                const _PortalCard(
                  title: 'وقفات وعبر',
                  subtitle: 'دروس تربوية وأخلاقية من حياة الجيل الأول',
                  icon: Icons.auto_stories,
                  route: '/wisdom',
                ),
                const _PortalCard(
                  title: 'المراجع المعتمدة',
                  subtitle: '١٠ أمهات كتب التاريخ والتراجم والحديث',
                  icon: Icons.menu_book_outlined,
                  route: '/references',
                ),
              ];

              if (isWide) {
                return Row(
                  children: children
                      .map(
                        (c) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: c,
                          ),
                        ),
                      )
                      .toList(),
                );
              }

              return Column(
                children: children
                    .map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: c,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PortalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;

  const _PortalCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderSubtle, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: context.isDark
                ? Colors.black.withValues(alpha: 0.25)
                : const Color(0xFF2E2012).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push(route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.goldColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: context.goldColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Icon(icon, color: context.primaryAccent, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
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
                Icon(
                  AppDirectionalIcons.chevronForward(context),
                  size: 14,
                  color: context.goldColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
