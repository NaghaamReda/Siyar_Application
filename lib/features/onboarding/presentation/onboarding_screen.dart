import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_directional_icons.dart';
import 'onboarding_providers.dart';

/// Data model representing a single onboarding slide.
class OnboardingSlide {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final String? assetImage;

  const OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    this.assetImage,
  });
}

/// Polish Arabic RTL Onboarding Screen providing a 3-step introduction
/// to Siyar Al-Sahaba platform features.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<OnboardingSlide> _slides = [
    OnboardingSlide(
      title: 'سِيَرُ الصَّحَابَة',
      subtitle: 'رحلة مباركة في سير وأعلام الجيل الأول',
      description:
          'تعرّف على سِيَر الصحابة الأجلاء، واستلهم من مواقفهم الخالدة وتضحياتهم.',
      icon: Icons.menu_book_rounded,
      assetImage: 'assets/images/logo.png',
    ),
    OnboardingSlide(
      title: 'تبويب دقيق واستكشاف شامل',
      subtitle: 'تصنيفات واضحة وخط زمني موثق',
      description:
          'تصفح السير بحسب الفئات التاريخية الست، واستعرض خطاً زمنياً يوثق محطات صدر الإسلام مع إمكانية البحث وحفظ المفضلة للرجوع إليها دون اتصال.',
      icon: Icons.explore_rounded,
    ),
    OnboardingSlide(
      title: 'تعلم الأطفال ومسابقات تفاعلية',
      subtitle: 'دروس مرئية، اختبارات، وأوسمة إنجاز',
      description:
          'تابع الدروس المرئية المخصصة للناشئة، واختبر معلوماتك بمسابقات تفاعلية واحصل على أوسمة الإنجاز مع حفظ تقدمك التراكمي بكل أمان.',
      icon: Icons.emoji_events_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleComplete() async {
    // Persist onboarding completion state
    await ref.read(hasCompletedOnboardingProvider.notifier).complete();
    if (mounted) {
      // Transition cleanly to the Auth Entry screen
      context.go('/auth/login');
    }
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOut,
      );
    } else {
      _handleComplete();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLastPage = _currentPage == _slides.length - 1;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentPage > 0) {
          _previousPage();
        }
      },
      child: Scaffold(
        backgroundColor: context.canvasColor,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar: Skip Action
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Brand mark
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '۞',
                          style: TextStyle(
                            fontSize: 18,
                            color: context.goldColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'سِيَرُ الصَّحَابَة',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: 'Aref Ruqaa',
                            color: context.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    // Skip button (always >= 48x48 touch target)
                    Semantics(
                      button: true,
                      label: 'تخطي شاشات التعريف',
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        child: TextButton(
                          onPressed: _handleComplete,
                          style: TextButton.styleFrom(
                            foregroundColor: context.textSecondary,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          child: const Text(
                            'تخطي',
                            style: TextStyle(
                              fontSize: 15,
                              fontFamily: 'Amiri',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Page Content
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (idx) {
                    setState(() {
                      _currentPage = idx;
                    });
                  },
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Hero Emblem Container
                              Container(
                                width: 140,
                                height: 140,
                                decoration: BoxDecoration(
                                  color: context.surfaceSecondary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.goldColor.withValues(alpha: 0.6),
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: context.isDark
                                          ? const Color(0x33000000)
                                          : const Color(0xFF2E2012).withValues(alpha: 0.08),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: slide.assetImage != null
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(48),
                                          child: Image.asset(
                                            slide.assetImage!,
                                            width: 80,
                                            height: 80,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : Icon(
                                          slide.icon,
                                          size: 64,
                                          color: context.goldColor,
                                        ),
                                ),
                              ),
                              const SizedBox(height: 28),

                              // Title
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Aref Ruqaa',
                                  color: context.textPrimary,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Subtitle
                              Text(
                                slide.subtitle,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Amiri',
                                  color: context.goldColor,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Description
                              Text(
                                slide.description,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontFamily: 'Amiri',
                                  color: context.textSecondary,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Bottom Navigation & Controls
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Page Indicator Dots
                      Semantics(
                        label: 'الصفحة ${_currentPage + 1} من ${_slides.length}',
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_slides.length, (idx) {
                            final isActive = idx == _currentPage;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: isActive ? 26 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? context.goldColor
                                    : context.goldColor.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Navigation Actions Row
                      Row(
                        children: [
                          // Previous Button (visible on pages > 0)
                          if (_currentPage > 0) ...[
                            OutlinedButton.icon(
                              onPressed: _previousPage,
                              icon: Icon(
                                AppDirectionalIcons.back(context),
                                size: 18,
                                color: context.textPrimary,
                              ),
                              label: Text(
                                'السابق',
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: context.goldColor),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                minimumSize: const Size(48, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],

                          // Next / Get Started Button
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _nextPage,
                              icon: Icon(
                                isLastPage
                                    ? Icons.check_circle_outline
                                    : AppDirectionalIcons.forward(context),
                                size: 20,
                                color: context.isDark ? const Color(0xFF0B132B) : const Color(0xFF241708),
                              ),
                              label: Text(
                                isLastPage ? 'ابدأ الآن' : 'التالي',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Amiri',
                                  color: context.isDark ? const Color(0xFF0B132B) : const Color(0xFF241708),
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.goldColor,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                minimumSize: const Size(48, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
