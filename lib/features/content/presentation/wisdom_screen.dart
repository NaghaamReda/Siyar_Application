import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../wisdom/domain/wisdom_article.dart';

final wisdomArticlesProvider = FutureProvider<List<WisdomArticle>>((ref) {
  final contentRepo = ref.watch(offlineFirstContentRepositoryProvider);
  return contentRepo.getWisdomArticles();
});

/// Dedicated screen displaying the 3 wisdom and lessons articles.
class WisdomScreen extends ConsumerWidget {
  const WisdomScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(wisdomArticlesProvider);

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
          'وقفات وعبر',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: context.textPrimary,
          ),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: articlesAsync.when(
          data: (articles) {
            if (articles.isEmpty) {
              return Center(
                child: Text(
                  'لا توجد مقالات متوفرة محلياً',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 16, color: context.textSecondary),
                ),
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  itemCount: articles.length,
                  itemBuilder: (context, index) {
                    final article = articles[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: context.borderColor,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              article.title,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: context.primaryAccent,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SelectableText(
                              article.body,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 16,
                                height: 1.7,
                                color: context.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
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
              'حدث خطأ أثناء تحميل المقالات: $err',
              style: TextStyle(color: context.textPrimary),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
