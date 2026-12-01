import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/core/theme/app_colors.dart';

import '../admin_providers.dart';

/// Read-only audit log section.
/// Displays tamper-proof administrative activity logs from `audit_logs` collection.
class AuditLogSection extends ConsumerWidget {
  const AuditLogSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auditLogsAsync = ref.watch(adminAuditLogsProvider);
    final isNarrow = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 16 : 24,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    'سجل الرقابة والعمليات الإدارية (Audit Trail)',
                    style: TextStyle(
                      fontSize: isNarrow ? 20 : 24,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'سجل غير قابل للتعديل أو الحذف (Append-Only) يوثق كافة الأنشطة الإدارية بدقة',
                    style: TextStyle(fontSize: 14, color: context.textSecondary),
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
                    ref.read(adminAuditLogsProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('تحديث السجل'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          auditLogsAsync.when(
            loading: () => Center(
              child: Padding(
                padding: const EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: context.goldColor),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل سجل الرقابة: $err',
                style: TextStyle(
                  color: context.isDark ? AppColors.darkError : const Color(0xFF96442E),
                ),
              ),
            ),
            data: (records) {
              if (records.isEmpty) {
                return const Center(child: Text('لا توجد سجلات بعد.'));
              }

              return Container(
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 16,
                      headingRowColor: WidgetStateProperty.all(
                        context.surfaceSecondary,
                      ),
                    columns: const [
                      DataColumn(label: Text('الوقت والتاريخ')),
                      DataColumn(label: Text('المشرف المسؤول')),
                      DataColumn(label: Text('نوع العملية')),
                      DataColumn(label: Text('الكيان')),
                      DataColumn(label: Text('المعرّف')),
                      DataColumn(label: Text('تفاصيل إضافية')),
                    ],
                    rows: records.map((rec) {
                      Color actionColor;
                      switch (rec.action) {
                        case 'DELETE':
                          actionColor = const Color(0xFF96442E);
                          break;
                        case 'CREATE':
                          actionColor = const Color(0xFF2E6B47);
                          break;
                        case 'PUBLISH':
                          actionColor = const Color(0xFF1E5F74);
                          break;
                        case 'UNPUBLISH':
                          actionColor = const Color(0xFFC07D14);
                          break;
                        default:
                          actionColor = const Color(0xFF5C4830);
                      }

                      return DataRow(
                        cells: [
                          DataCell(
                            Text(
                              rec.timestamp
                                  .toLocal()
                                  .toString()
                                  .split('.')
                                  .first,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  rec.actorEmail.isNotEmpty
                                      ? rec.actorEmail
                                      : rec.actorUid,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                if (rec.actorEmail.isNotEmpty)
                                  Text(
                                    rec.actorUid,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontFamily: 'monospace',
                                      color: Color(0xFF5C4830),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: actionColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                rec.action,
                                style: TextStyle(
                                  color: actionColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                          DataCell(Text(rec.entityType)),
                          DataCell(
                            Text(
                              rec.entityId,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 240),
                              child: Text(
                                rec.details != null
                                    ? rec.details.toString()
                                    : '-',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF5C4830),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
