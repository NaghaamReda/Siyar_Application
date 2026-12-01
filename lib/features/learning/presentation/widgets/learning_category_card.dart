import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/learning_category.dart';

/// Interactive card presenting a learning category.
class LearningCategoryCard extends StatelessWidget {
  final LearningCategory category;
  final int? lessonCount;
  final bool compact;

  const LearningCategoryCard({
    super.key,
    required this.category,
    this.lessonCount,
    this.compact = false,
  });

  IconData _iconForCategory(String id) {
    switch (id) {
      case 'quran_stories':
        return Icons.auto_stories;
      case 'sahaba_stories':
        return Icons.groups;
      case 'prophet_biography':
        return Icons.mosque;
      case 'islamic_manners':
        return Icons.favorite;
      case 'fiqh_worship':
        return Icons.menu_book;
      default:
        return Icons.school;
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _iconForCategory(category.id);
    final isDark = context.isDark;

    return Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF19253E), Color(0xFF131D31)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              )
            : const LinearGradient(
                colors: [Color(0xFFFBF6ED), Color(0xFFF5EBD8)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? context.borderColor : const Color(0xFFE0D3BC),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x33000000) : const Color(0x0A2E2012),
            blurRadius: isDark ? 8 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            context.push('/learning/category/${category.id}');
          },
          child: Padding(
            padding: EdgeInsets.all(compact ? 12 : 16),
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: compact ? 36 : 42,
                        height: compact ? 36 : 42,
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1F2E4A) : const Color(0xFFF2E7CF),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.goldColor,
                            width: 1.2,
                          ),
                        ),
                        child: Icon(
                          icon,
                          color: isDark ? context.goldColor : const Color(0xFF96442E),
                          size: compact ? 20 : 22,
                        ),
                      ),
                      if (lessonCount != null)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF223250)
                                  : const Color(0xFFE0D3BC).withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '$lessonCount ${lessonCount == 1 ? "درس" : "دروس"}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: context.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: compact ? 8 : 12),
                  Text(
                    category.nameAr,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: compact ? 15 : 17,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!compact && category.descriptionAr.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      category.descriptionAr,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 12,
                        height: 1.3,
                        color: context.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
