import 'package:flutter/material.dart';

/// Confirmation dialog enforcing the historical-prose protection workflow.
/// Requires explicit confirmation before saving any modified prose for migrated biographies.
class HistoricalProseWarningDialog extends StatefulWidget {
  final String storyName;
  final String storyId;

  const HistoricalProseWarningDialog({
    super.key,
    required this.storyName,
    required this.storyId,
  });

  static Future<bool> show(
    BuildContext context, {
    required String storyName,
    required String storyId,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) =>
          HistoricalProseWarningDialog(storyName: storyName, storyId: storyId),
    );
    return result ?? false;
  }

  @override
  State<HistoricalProseWarningDialog> createState() =>
      _HistoricalProseWarningDialogState();
}

class _HistoricalProseWarningDialogState
    extends State<HistoricalProseWarningDialog> {
  bool _isConfirmed = false;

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
          const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFF96442E),
            size: 28,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'تنبيه: تعديل النصوص التاريخية المهاجرة',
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
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF96442E).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF96442E).withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                'سيرة "${widget.storyName}" (${widget.storyId}) تحتوي على نصوص ونثريات تاريخية موثقة تم ترحيلها وفق الضوابط الشرعية والتراثية الصارمة.',
                style: const TextStyle(
                  color: Color(0xFF2E2012),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'النظام يمنع التعديل الآلي أو غير المقصود على المتن التراثي. إذا كنت بصدد إجراء تصحيح توثيقي متعمد، يرجى تأكيد العملية أدناه.',
              style: TextStyle(
                color: Color(0xFF5C4830),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () {
                setState(() {
                  _isConfirmed = !_isConfirmed;
                });
              },
              child: Row(
                children: [
                  Checkbox(
                    value: _isConfirmed,
                    activeColor: const Color(0xFF96442E),
                    onChanged: (val) {
                      setState(() {
                        _isConfirmed = val ?? false;
                      });
                    },
                  ),
                  const Expanded(
                    child: Text(
                      'أؤكد أنني أراجع التعديل التاريخي عمداً وبشكل موثق.',
                      style: TextStyle(
                        color: Color(0xFF2E2012),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(
            'إلغاء التعديل',
            style: TextStyle(color: Color(0xFF5C4830)),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF96442E),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFE9DCC0),
            disabledForegroundColor: const Color(0xFF9E8E78),
          ),
          onPressed: _isConfirmed
              ? () => Navigator.of(context).pop(true)
              : null,
          child: const Text('متابعة وحفظ التعديل'),
        ),
      ],
    );
  }
}
