import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../references/domain/reference_work.dart';

final referenceWorksProvider = FutureProvider<List<ReferenceWork>>((ref) {
  final contentRepo = ref.watch(offlineFirstContentRepositoryProvider);
  return contentRepo.getReferenceWorks();
});

/// Dedicated screen displaying the 10 classical reference works.
class ReferencesScreen extends ConsumerWidget {
  const ReferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refsAsync = ref.watch(referenceWorksProvider);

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
          'المراجع المعتمدة',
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
        child: refsAsync.when(
          data: (references) {
            if (references.isEmpty) {
              return Center(
                child: Text(
                  'لا توجد مراجع متوفرة محلياً',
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
                  itemCount: references.length,
                  itemBuilder: (context, index) {
                    final refWork = references[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: context.borderColor,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: context.goldColor.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: context.goldColor,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${index + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: context.primaryAccent,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    refWork.title,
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
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.only(right: 48),
                              child: Text(
                                'المؤلف: ${refWork.author}',
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.primaryAccent,
                                ),
                              ),
                            ),
                            if (refWork.deathYear.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.only(right: 48),
                                child: Text(
                                  'سنة الوفاة: ${refWork.deathYear}',
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 14,
                                    height: 1.5,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ),
                            ],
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
              'حدث خطأ أثناء تحميل المراجع: $err',
              style: TextStyle(color: context.textPrimary),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
