import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../timeline/domain/timeline_event.dart';

final timelineEventsProvider = FutureProvider<List<TimelineEvent>>((ref) {
  final contentRepo = ref.watch(offlineFirstContentRepositoryProvider);
  return contentRepo.getTimelineEvents();
});

/// Dedicated screen presenting the 14 historical timeline milestones
/// as an authentic manuscript journey through Prophetic and Caliphate history.
class TimelineScreen extends ConsumerStatefulWidget {
  const TimelineScreen({super.key});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  String? _selectedEventId;

  // Convert Latin digits to authentic Arabic numerals for milestone nodes
  static String _toArabicNumerals(int n) {
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((char) {
      final code = char.codeUnitAt(0) - 48;
      return (code >= 0 && code <= 9) ? arabicDigits[code] : char;
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(timelineEventsProvider);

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
          centerTitle: true,
          title: Text(
            'المسيرة التاريخية',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: context.textPrimary,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              color: context.borderColor,
              height: 1,
            ),
          ),
        ),
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: eventsAsync.when(
            data: (events) {
              if (events.isEmpty) {
                return const Center(
                  child: Text(
                    'لا توجد محطات تاريخية متوفرة محلياً',
                    style: TextStyle(fontFamily: 'Amiri', fontSize: 16),
                  ),
                );
              }

              // Ensure sorted by chronological sequence
              final sortedEvents = List<TimelineEvent>.from(events)
                ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    itemCount: sortedEvents.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _buildTimelineHeader(sortedEvents.length);
                      }

                      final eventIndex = index - 1;
                      final event = sortedEvents[eventIndex];
                      final isFirst = eventIndex == 0;
                      final isLast = eventIndex == sortedEvents.length - 1;
                      final isSelected = _selectedEventId == event.id;

                      return _buildTimelineMilestone(
                        context,
                        event: event,
                        index: eventIndex + 1,
                        isFirst: isFirst,
                        isLast: isLast,
                        isSelected: isSelected,
                      );
                    },
                  ),
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'حدث خطأ أثناء تحميل المسيرة: $err',
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 14,
                    color: AppColors.rust,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineHeader(int totalEvents) {
    final arabicTotal = _toArabicNumerals(totalEvents);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.goldColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: context.goldColor.withValues(alpha: 0.3)),
                ),
                child: Icon(
                  Icons.history_edu,
                  color: context.primaryAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'معالم العصر النبوي والخلافة الراشدة',
                      style: TextStyle(
                        fontFamily: 'Aref Ruqaa',
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      'رحلة تاريخية توثق أهم المحطات الفاصلة بتسلسل زمني دقيق',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 12.5,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.goldColor, width: 1.1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.stars, color: context.goldColor, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      '$arabicTotal محطة تاريخية مباركة',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.primaryAccent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.touch_app_outlined, color: context.primaryAccent, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'اضغط على أي محطة لتمييزها',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.primaryAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineMilestone(
    BuildContext context, {
    required TimelineEvent event,
    required int index,
    required bool isFirst,
    required bool isLast,
    required bool isSelected,
  }) {
    final arabicIndex = _toArabicNumerals(index);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vertical Timeline Spine & Milestone Node
          SizedBox(
            width: 48,
            child: Column(
              children: [
                // Upper spine segment
                Container(
                  width: 3,
                  height: isFirst ? 8 : 16,
                  color: isFirst
                      ? Colors.transparent
                      : (isSelected ? AppColors.rust : AppColors.gold.withAlpha(160)),
                ),
                // Milestone Node
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedEventId = isSelected ? null : event.id;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    width: isSelected ? 42 : 36,
                    height: isSelected ? 42 : 36,
                    decoration: BoxDecoration(
                      color: isSelected ? context.primaryAccent : context.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? context.goldColor : context.borderColor,
                        width: isSelected ? 2.2 : 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? context.primaryAccent.withValues(alpha: 0.35)
                              : Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.05),
                          blurRadius: isSelected ? 8 : 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      arabicIndex,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: isSelected ? 16 : 14,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : context.textPrimary,
                      ),
                    ),
                  ),
                ),
                // Lower spine segment
                Expanded(
                  child: Container(
                    width: 3,
                    color: isLast
                        ? Colors.transparent
                        : (isSelected ? AppColors.rust.withAlpha(180) : AppColors.gold.withAlpha(160)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Event Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedEventId = isSelected ? null : event.id;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected ? context.surfaceElevated : context.surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? context.primaryAccent : context.borderColor,
                      width: isSelected ? 1.8 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSelected
                            ? context.primaryAccent.withValues(alpha: 0.25)
                            : Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.04),
                        blurRadius: isSelected ? 10 : 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Title & Year Badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 17.5,
                                fontWeight: FontWeight.bold,
                                color: context.primaryAccent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? context.goldColor.withValues(alpha: 0.25)
                                  : context.goldColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected ? context.primaryAccent : context.goldColor,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              event.badge,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Historical narrative
                      SelectableText(
                        event.description,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 14.5,
                          height: 1.65,
                          color: context.textPrimary,
                        ),
                      ),

                      // Highlight tag if selected
                      if (isSelected) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.rust,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'المحطة المحددة حالياً',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.rust,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
