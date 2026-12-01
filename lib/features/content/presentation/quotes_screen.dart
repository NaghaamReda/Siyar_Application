import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../home/presentation/home_providers.dart';
import '../../quotes/domain/quote.dart';

/// Dedicated screen displaying authentic quotes, hadiths, and citations
/// regarding the virtues and status of the Companions.
///
/// Invariant: Quotes are displayed strictly verbatim with zero paraphrasing.
class QuotesScreen extends ConsumerWidget {
  const QuotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotesAsync = ref.watch(homeQuotesProvider);

    return SafeBackScope(
      fallbackRoute: '/explore',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
        backgroundColor: context.canvasColor,
        elevation: 0,
        leading: const AppBackButton(
          fallbackRoute: '/explore',
          tooltip: 'العودة للاستكشاف',
        ),
        title: Text(
          'الشواهد والأقوال المأثورة',
          style: TextStyle(
            fontFamily: 'Aref Ruqaa',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: context.textPrimary,
          ),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: quotesAsync.when(
          data: (quotes) {
            if (quotes.isEmpty) {
              return Center(
                child: Text(
                  'لا توجد شواهد متوفرة حالياً',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 16, color: context.textSecondary),
                ),
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  itemCount: quotes.length,
                  itemBuilder: (context, index) {
                    final quote = quotes[index];
                    return _QuoteCard(quote: quote, index: index + 1);
                  },
                ),
              ),
            );
          },
          loading: () => Center(
            child: CircularProgressIndicator(color: context.goldColor),
          ),
          error: (err, _) => Center(
            child: Text(
              'تعذر تحميل الشواهد: $err',
              style: TextStyle(fontFamily: 'Amiri', color: context.primaryAccent),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  final Quote quote;
  final int index;

  const _QuoteCard({required this.quote, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: context.goldColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: context.goldColor),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$index',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: context.primaryAccent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.format_quote,
                color: context.goldColor,
                size: 24,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            quote.text,
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontFamily: 'Amiri Quran',
              fontSize: 17,
              height: 1.8,
              color: context.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.goldColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                quote.source,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: context.primaryAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
