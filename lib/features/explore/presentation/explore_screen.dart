import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_directional_icons.dart';

/// Dedicated Explore screen organizing all educational non-story content
/// into distinct historical exploration routes.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.canvasColor,
      appBar: AppBar(
        backgroundColor: context.canvasColor,
        elevation: 0,
        centerTitle: false,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('۞', style: TextStyle(color: context.goldColor, fontSize: 20)),
            const SizedBox(width: 8),
            Text(
              'استكشاف معالم السيرة',
              style: TextStyle(
                fontFamily: 'Aref Ruqaa',
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: context.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Intro Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: context.borderSubtle,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أبواب المعرفة والتوثيق',
                          style: TextStyle(
                            fontFamily: 'Aref Ruqaa',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: context.primaryAccent,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'استكشف الخط الزمني لأحداث العهد النبوي والراشدي، ووقفات الدروس التربوية، والمراجع التاريخية والحديثية المعتمدة، وشواهد فضل الصحابة الكرام.',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 14,
                            height: 1.6,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Responsive 2-column or 1-column grid of exploration cards
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 640;

                      final cards = [
                        const _ExplorePortalCard(
                          title: 'تعلم الأطفال',
                          subtitle:
                              'قصص ومعلومات إسلامية مبسطة للأطفال والناشئة مع مقاطع فيديو مرئية واختبارات تفاعلية.',
                          badge: 'بوابة تعليمية للأطفال',
                          icon: Icons.school_outlined,
                          route: '/learning',
                        ),
                        const _ExplorePortalCard(
                          title: 'المسيرة التاريخية',
                          subtitle:
                              '١٤ محطة تاريخية كبرى ترصد مسيرة الدعوة والفتوحات من البعثة النبوية إلى خلافة علي رضي الله عنه.',
                          badge: '١٤ محطة تاريخية',
                          icon: Icons.timeline_outlined,
                          route: '/timeline',
                        ),
                        const _ExplorePortalCard(
                          title: 'وقفات وعبر',
                          subtitle:
                              'دروس تربوية وأخلاقية مستخلصة من مواقف الصحابة وثباتهم وبذلهم في نصرة الحق.',
                          badge: 'دروس تربوية',
                          icon: Icons.lightbulb_outline,
                          route: '/wisdom',
                        ),
                        const _ExplorePortalCard(
                          title: 'المراجع المعتمدة',
                          subtitle:
                              '١٠ أمهات كتب التاريخ والتراجم والحديث التي استُند إليها في توثيق هذه السير.',
                          badge: '١٠ مراجع توثيقية',
                          icon: Icons.menu_book_outlined,
                          route: '/references',
                        ),
                        const _ExplorePortalCard(
                          title: 'الشواهد والأقوال',
                          subtitle:
                              'أحاديث نبوية صحيحة وآثار مروية في مناقب الصحابة وبيان فضلهم ومكانتهم في الأمة.',
                          badge: 'أحاديث وشواهد',
                          icon: Icons.format_quote_outlined,
                          route: '/quotes',
                        ),
                      ];

                      if (isWide) {
                        return GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.65,
                          children: cards,
                        );
                      }

                      return Column(
                        children: cards
                            .map(
                              (c) => Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: c,
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExplorePortalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final String route;

  const _ExplorePortalCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    final bgGradient = context.isDark
        ? const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF19253E), Color(0xFF141E33)],
          )
        : const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFFBF6ED), Color(0xFFF5ECDC)],
          );

    return Container(
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.borderSubtle.withValues(alpha: context.isDark ? 0.45 : 0.8),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: context.isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0xFF2E2012).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push(route),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.goldColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: context.goldColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Icon(icon, color: context.primaryAccent, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Aref Ruqaa',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      AppDirectionalIcons.chevronForward(context),
                      size: 14,
                      color: context.goldColor,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 13,
                      height: 1.5,
                      color: context.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.goldColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: context.goldColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: context.primaryAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
