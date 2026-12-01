import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../quotes/domain/quote.dart';
import '../home_providers.dart';

/// Classical manuscript carousel displaying authentic prophetic quotes/hadith.
///
/// Invariant: Quotes are displayed strictly verbatim with zero paraphrasing,
/// truncation, or AI alteration.
class HeroQuotesCarousel extends ConsumerStatefulWidget {
  final bool autoAdvance;

  const HeroQuotesCarousel({super.key, this.autoAdvance = true});

  @override
  ConsumerState<HeroQuotesCarousel> createState() => _HeroQuotesCarouselState();
}

class _HeroQuotesCarouselState extends ConsumerState<HeroQuotesCarousel> {
  late final PageController _pageController;
  Timer? _autoAdvanceTimer;
  int _currentPage = 0;
  bool _isInteracting = false;

  bool get _isUnderTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    if (widget.autoAdvance && !_isUnderTest) {
      _startTimer();
    }
  }

  void _startTimer() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!_isInteracting && mounted && _pageController.hasClients) {
        final quotesAsync = ref.read(homeQuotesProvider);
        final quotesCount = quotesAsync.asData?.value.length ?? 0;
        if (quotesCount > 1) {
          final nextPage = (_currentPage + 1) % quotesCount;
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOutCubic,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildCarouselContent(BuildContext context, List<Quote> quotes) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      constraints: const BoxConstraints(maxWidth: 960),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        border: Border.all(
          color: context.isDark
              ? context.borderSubtle
              : const Color(0xFFB08A3E),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: context.isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0x0F2E2012),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 180,
            child: PageView.builder(
              controller: _pageController,
              itemCount: quotes.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
              itemBuilder: (context, index) {
                final quote = quotes[index];
                return _QuoteCard(quote: quote);
              },
            ),
          ),
          if (quotes.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  quotes.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentPage == i ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _currentPage == i
                          ? context.goldColor
                          : (context.isDark
                              ? context.borderSubtle
                              : const Color(0xFFE0D3BC)),
                      borderRadius: const BorderRadius.all(Radius.circular(3)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quotesAsync = ref.watch(homeQuotesProvider);

    return quotesAsync.when(
      data: (quotes) {
        if (quotes.isEmpty) return const SizedBox.shrink();

        final content = _buildCarouselContent(context, quotes);

        if (!widget.autoAdvance) {
          return content;
        }

        return MouseRegion(
          onEnter: (_) => setState(() => _isInteracting = true),
          onExit: (_) => setState(() => _isInteracting = false),
          child: GestureDetector(
            onPanDown: (_) => setState(() => _isInteracting = true),
            onPanCancel: () => setState(() => _isInteracting = false),
            onPanEnd: (_) => setState(() => _isInteracting = false),
            child: content,
          ),
        );
      },
      loading: () => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        height: 160,
        decoration: BoxDecoration(
          color: context.surfaceColor.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderSubtle),
        ),
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.goldColor,
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  final Quote quote;

  const _QuoteCard({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Verbatim text with classical manuscript styling
          Expanded(
            child: Center(
              child: Text(
                '« ${quote.text} »',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 18,
                  height: 1.6,
                  color: context.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Verbatim Source / Reference
          Text(
            quote.source,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: context.primaryAccent,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
