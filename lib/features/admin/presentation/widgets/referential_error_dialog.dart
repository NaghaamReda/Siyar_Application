import 'package:flutter/material.dart';

import '../../domain/admin_exceptions.dart';

/// Error dialog displayed when a destructive deletion violates referential integrity.
class ReferentialErrorDialog extends StatelessWidget {
  final ReferentialIntegrityException exception;

  const ReferentialErrorDialog({super.key, required this.exception});

  static Future<void> show(
    BuildContext context,
    ReferentialIntegrityException exception,
  ) async {
    await showDialog(
      context: context,
      builder: (ctx) => ReferentialErrorDialog(exception: exception),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFFBF8F0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF96442E), width: 1.5),
      ),
      title: Row(
        children: [
          const Icon(Icons.block, color: Color(0xFF96442E), size: 28),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'تعذر الحذف — قيود السلامة المرجعية',
              style: TextStyle(
                color: Color(0xFF2E2012),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              exception.message,
              style: const TextStyle(
                color: Color(0xFF2E2012),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            if (exception.referencingStoryIds.isNotEmpty) ...[
              const Text(
                'عينة من السير المرتبطة بهذا العنصر:',
                style: TextStyle(
                  color: Color(0xFF5C4830),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9DCC0).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: exception.referencingStoryIds
                      .take(10)
                      .map(
                        (id) => Chip(
                          label: Text(
                            id,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF2E2012),
                            ),
                          ),
                          backgroundColor: const Color(0xFFFBF8F0),
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Text(
              'لحذف هذا العنصر بأمان، يجب أولاً تعديل السير المرتبطة به لإزالة التبعية.',
              style: TextStyle(
                color: Color(0xFF5C4830),
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2E2012),
            foregroundColor: const Color(0xFFFBF8F0),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('حسناً، فهمت ذلك'),
        ),
      ],
    );
  }
}
