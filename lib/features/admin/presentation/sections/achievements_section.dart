import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_condition.dart';

import '../admin_providers.dart';

/// Filter options for Admin Achievements shelf.
enum AchievementAdminFilter {
  all('الكل'),
  general('سير الصحابة'),
  learning('تعلم الأطفال'),
  system('النظامية'),
  custom('المخصصة'),
  active('الفعالة'),
  inactive('المعطلة');

  final String label;
  const AchievementAdminFilter(this.label);
}

/// Condition-driven Achievements and Badges management section for Administrators.
class AchievementsSection extends ConsumerStatefulWidget {
  const AchievementsSection({super.key});

  @override
  ConsumerState<AchievementsSection> createState() =>
      _AchievementsSectionState();
}

class _AchievementsSectionState extends ConsumerState<AchievementsSection> {
  AchievementAdminFilter _activeFilter = AchievementAdminFilter.all;

  @override
  Widget build(BuildContext context) {
    final achievementsAsync = ref.watch(adminAchievementsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الأوسمة والإنجازات (Achievements Shelf)',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                        fontFamily: 'Amiri',
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'التحكم الكامل والمنضبط في شروط ومعايير منح الأوسمة للمستخدمين',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF5C4830),
                        fontFamily: 'Amiri',
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB08A3E),
                  foregroundColor: const Color(0xFF2E2012),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: () => _openAchievementDialog(context, null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text(
                  'إضافة وسام جديد',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Amiri',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Filter chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AchievementAdminFilter.values.map((f) {
              final isSelected = _activeFilter == f;
              return ChoiceChip(
                label: Text(
                  f.label,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? const Color(0xFF2E2012)
                        : const Color(0xFF5C4830),
                  ),
                ),
                selected: isSelected,
                selectedColor: const Color(0xFFB08A3E).withValues(alpha: 0.25),
                backgroundColor: const Color(0xFFFBF8F0),
                side: BorderSide(
                  color: isSelected
                      ? const Color(0xFFB08A3E)
                      : const Color(0xFFE0D3BC),
                ),
                onSelected: (_) => setState(() => _activeFilter = f),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          achievementsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48.0),
                child: CircularProgressIndicator(color: Color(0xFFB08A3E)),
              ),
            ),
            error: (err, _) => Center(
              child: Text(
                'فشل تحميل الأوسمة: $err',
                style: const TextStyle(
                  color: Color(0xFF96442E),
                  fontFamily: 'Amiri',
                ),
              ),
            ),
            data: (achievements) {
              if (achievements.isEmpty) {
                return const Center(
                  child: Text(
                    'لا توجد أوسمة معرفة.',
                    style: TextStyle(fontFamily: 'Amiri'),
                  ),
                );
              }

              final filteredList = achievements.where((a) {
                switch (_activeFilter) {
                  case AchievementAdminFilter.all:
                    return true;
                  case AchievementAdminFilter.general:
                    return a.group == Achievement.groupGeneral;
                  case AchievementAdminFilter.learning:
                    return a.group == Achievement.groupLearning;
                  case AchievementAdminFilter.system:
                    return a.isSystem;
                  case AchievementAdminFilter.custom:
                    return !a.isSystem;
                  case AchievementAdminFilter.active:
                    return a.isActive;
                  case AchievementAdminFilter.inactive:
                    return !a.isActive;
                }
              }).toList();

              final totalGeneral = achievements
                  .where((a) => a.group == Achievement.groupGeneral)
                  .length;
              final totalLearning = achievements
                  .where((a) => a.group == Achievement.groupLearning)
                  .length;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // KPI Overview Bar
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF8F0),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE0D3BC)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 22,
                          color: Color(0xFFB08A3E),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'الدليل الكنسي المعتمد للأوسمة: ${achievements.length} وسام '
                            '($totalGeneral سير الصحابة • $totalLearning تعلم الأطفال)',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2E2012),
                              fontFamily: 'Amiri',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Cards Grid
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: filteredList.map((a) {
                      return _buildAchievementCard(context, a);
                    }).toList(),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementCard(BuildContext context, Achievement a) {
    final isLearning = a.group == Achievement.groupLearning;
    final condition = a.effectiveCondition;

    return Container(
      width: 360,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF8F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: a.isActive
              ? const Color(0xFFE0D3BC)
              : const Color(0xFFE0D3BC).withValues(alpha: 0.5),
          width: a.isActive ? 1.2 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Title, ID, Type & Action Buttons
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFB08A3E).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.military_tech,
                  color: Color(0xFFB08A3E),
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.titleAr,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: a.isActive
                            ? const Color(0xFF2E2012)
                            : const Color(0xFF7A644D),
                        fontFamily: 'Amiri',
                      ),
                    ),
                    Text(
                      a.id,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: Color(0xFF8A6B2D),
                      ),
                    ),
                  ],
                ),
              ),
              // Actions: Edit, Toggle Active, Delete
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    tooltip: 'تعديل الوسام والشرط',
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Color(0xFF5C4830),
                      size: 18,
                    ),
                    onPressed: () => _openAchievementDialog(context, a),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    tooltip: a.isActive ? 'تعطيل الوسام' : 'تفعيل الوسام',
                    icon: Icon(
                      a.isActive
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: a.isActive
                          ? const Color(0xFF2E6B47)
                          : const Color(0xFF96442E),
                      size: 18,
                    ),
                    onPressed: () => _handleToggleActive(context, a),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    tooltip: a.isSystem
                        ? 'وسام نظامي (يمكن تعطيله بدلاً من حذفه)'
                        : 'حذف الوسام المخصص',
                    icon: Icon(
                      Icons.delete_outline,
                      color: a.isSystem
                          ? const Color(0xFFB08A3E).withValues(alpha: 0.3)
                          : const Color(0xFF96442E),
                      size: 18,
                    ),
                    onPressed: () => _handleDelete(context, a),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Badges: Domain, System/Custom, Active/Inactive
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              // Domain Chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isLearning
                      ? const Color(0xFF38607A).withValues(alpha: 0.12)
                      : const Color(0xFFB08A3E).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isLearning ? 'تعلم الأطفال' : 'سير الصحابة',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isLearning
                        ? const Color(0xFF38607A)
                        : const Color(0xFF8A6B2D),
                    fontFamily: 'Amiri',
                  ),
                ),
              ),

              // System vs Custom
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: a.isSystem
                      ? const Color(0xFF2E6B47).withValues(alpha: 0.12)
                      : const Color(0xFF96442E).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  a.isSystem ? 'نظامي معتمد' : 'مخصص إدارياً',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: a.isSystem
                        ? const Color(0xFF2E6B47)
                        : const Color(0xFF96442E),
                    fontFamily: 'Amiri',
                  ),
                ),
              ),

              // Active / Inactive
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: a.isActive
                      ? const Color(0xFF2E6B47).withValues(alpha: 0.15)
                      : const Color(0xFF5C4830).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  a.isActive ? 'فعال' : 'معطل',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: a.isActive
                        ? const Color(0xFF2E6B47)
                        : const Color(0xFF7A644D),
                    fontFamily: 'Amiri',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Structured Condition Box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF4E8),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFFB08A3E).withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.rule_folder_outlined,
                      size: 15,
                      color: Color(0xFFB08A3E),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        condition.toShortDescription(),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E2012),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  condition.toHumanReadableText(),
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 11.5,
                    color: Color(0xFF5C4830),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Description Text
          Text(
            a.descriptionAr,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF5C4830),
              height: 1.5,
              fontFamily: 'Amiri',
            ),
          ),
          const SizedBox(height: 12),

          // Footer: Target & Sort Order
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            children: [
              Text(
                'الهدف الرقمي: ${a.targetValue}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E6B47),
                  fontFamily: 'Amiri',
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'الترتيب: ${a.sortOrder}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF5C4830),
                  fontFamily: 'Amiri',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleToggleActive(BuildContext context, Achievement a) async {
    final nextState = !a.isActive;
    final actionText = nextState ? 'تفعيل' : 'تعطيل';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: Text(
          '$actionText الوسام: ${a.titleAr}',
          style: const TextStyle(fontFamily: 'Amiri'),
        ),
        content: Text(
          nextState
              ? 'هل ترغب في إعادة تفعيل وسام "${a.titleAr}"؟ سيصبح متاحاً للتقييم والفتح للمستخدمين.'
              : 'هل ترغب في تعطيل وسام "${a.titleAr}"؟ لن يتمكن مستخدمون جدد من فتحه، مع الاحتفاظ التام بسجلات من فتحوه مسبقاً دون أي حذف.',
          style: const TextStyle(fontFamily: 'Amiri'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'Amiri')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  nextState ? const Color(0xFF2E6B47) : const Color(0xFF96442E),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              actionText,
              style: const TextStyle(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final updated = a.copyWith(isActive: nextState);
      await ref
          .read(adminAchievementsProvider.notifier)
          .saveAchievement(updated);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم $actionText وسام "${a.titleAr}" بنجاح.',
              style: const TextStyle(fontFamily: 'Amiri'),
            ),
            backgroundColor: const Color(0xFF2E6B47),
          ),
        );
      }
    }
  }

  Future<void> _handleDelete(BuildContext context, Achievement a) async {
    if (a.isSystem) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'لا يمكن حذف وسام "${a.titleAr}" لأنه من الأوسمة الكنسية الأساسية المعتمدة للمنظومة. هذا إنجاز نظامي وقد تكون له بيانات مرتبطة بالمستخدمين، يمكنك تعطيله بدلًا من حذفه للحفاظ على سلامة البيانات.',
            style: const TextStyle(fontFamily: 'Amiri'),
          ),
          backgroundColor: const Color(0xFF96442E),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F0),
        title: const Text(
          'تأكيد حذف الوسام المخصص',
          style: TextStyle(fontFamily: 'Amiri'),
        ),
        content: Text(
          'هل أنت متأكد من حذف الوسام المخصص "${a.titleAr}" (${a.id})؟\nهذا الإجراء مخصص للأوسمة المضافة إدارياً فقط.',
          style: const TextStyle(fontFamily: 'Amiri'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'Amiri')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF96442E),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف', style: TextStyle(fontFamily: 'Amiri')),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref
          .read(adminAchievementsProvider.notifier)
          .deleteAchievement(a.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم حذف الوسام المخصص "${a.titleAr}" بنجاح.',
              style: const TextStyle(fontFamily: 'Amiri'),
            ),
            backgroundColor: const Color(0xFF2E6B47),
          ),
        );
      }
    }
  }

  void _openAchievementDialog(BuildContext context, Achievement? initial) {
    showDialog(
      context: context,
      builder: (ctx) => _AchievementEditorDialog(
        initial: initial,
        onSave: (achievement) async {
          await ref
              .read(adminAchievementsProvider.notifier)
              .saveAchievement(achievement);
        },
      ),
    );
  }
}

/// Rich, contextual editor dialog with dynamic condition builder and live preview.
class _AchievementEditorDialog extends StatefulWidget {
  final Achievement? initial;
  final Future<void> Function(Achievement) onSave;

  const _AchievementEditorDialog({
    required this.initial,
    required this.onSave,
  });

  @override
  State<_AchievementEditorDialog> createState() =>
      _AchievementEditorDialogState();
}

class _AchievementEditorDialogState extends State<_AchievementEditorDialog> {
  late final bool _isNew;
  late final TextEditingController _idController;
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _targetController;
  late final TextEditingController _sortController;
  late final TextEditingController _iconController;

  late String _selectedDomain;
  late String _selectedMetric;
  late String _selectedOperator;
  String? _selectedFilter;
  late bool _isActive;
  late bool _isSystem;

  String? _validationError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _isNew = init == null;

    final condition = init?.effectiveCondition;

    _selectedDomain = condition?.domain ?? AchievementCondition.domainGeneral;
    _selectedMetric =
        condition?.metric ?? AchievementCondition.metricCompletedStories;
    _selectedOperator = condition?.op ?? AchievementCondition.opGte;
    _selectedFilter = condition?.filter;

    _isActive = init?.isActive ?? true;
    _isSystem = init?.isSystem ?? false;

    _idController = TextEditingController(text: init?.id ?? '');
    _titleController = TextEditingController(text: init?.titleAr ?? '');
    _descController = TextEditingController(text: init?.descriptionAr ?? '');
    _targetController = TextEditingController(
      text: (init?.targetValue ?? 1).toString(),
    );
    _sortController = TextEditingController(
      text: (init?.sortOrder ?? 1).toString(),
    );
    _iconController = TextEditingController(
      text: init?.badgeIcon ?? 'kholafa_complete',
    );

    _targetController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _idController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _targetController.dispose();
    _sortController.dispose();
    _iconController.dispose();
    super.dispose();
  }

  void _onDomainChanged(String? newDomain) {
    if (newDomain == null || newDomain == _selectedDomain) return;
    setState(() {
      _selectedDomain = newDomain;
      if (newDomain == AchievementCondition.domainLearning) {
        _selectedMetric = AchievementCondition.metricCompletedLessons;
        _selectedFilter = 'all';
      } else {
        _selectedMetric = AchievementCondition.metricCompletedStories;
        _selectedFilter = 'all';
      }
    });
  }

  void _onMetricChanged(String? newMetric) {
    if (newMetric == null) return;
    setState(() {
      _selectedMetric = newMetric;
      if (newMetric == AchievementCondition.metricCategoryCompletion) {
        _selectedFilter = 'kholafa';
      } else if (newMetric == AchievementCondition.metricCompletedStories ||
          newMetric == AchievementCondition.metricCompletedLessons) {
        _selectedFilter = 'all';
      } else {
        _selectedFilter = null;
      }
    });
  }

  AchievementCondition _buildCurrentCondition() {
    final target = int.tryParse(_targetController.text.trim()) ?? 1;
    return AchievementCondition(
      domain: _selectedDomain,
      metric: _selectedMetric,
      op: _selectedOperator,
      targetValue: target > 0 ? target : 1,
      filter: _selectedFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewCondition = _buildCurrentCondition();

    return AlertDialog(
      backgroundColor: const Color(0xFFFBF8F0),
      title: Text(
        _isNew ? 'إضافة وسام جديد' : 'تعديل الوسام: ${widget.initial!.titleAr}',
        style: const TextStyle(
          fontFamily: 'Amiri',
          fontWeight: FontWeight.bold,
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_validationError != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF96442E).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF96442E)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Color(0xFF96442E),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _validationError!,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            color: Color(0xFF96442E),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 1. Domain Selector
              DropdownButtonFormField<String>(
                isExpanded: true,
                key: ValueKey('domain_$_selectedDomain'),
                initialValue: _selectedDomain,
                decoration: const InputDecoration(
                  labelText: 'المجال / النوع',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: AchievementCondition.domainGeneral,
                    child: Text(
                      'سير الصحابة (عام)',
                      style: TextStyle(fontFamily: 'Amiri'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: AchievementCondition.domainLearning,
                    child: Text(
                      'تعلم الأطفال',
                      style: TextStyle(fontFamily: 'Amiri'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: _onDomainChanged,
              ),
              const SizedBox(height: 12),

              // 2. Condition / Metric Selector (Contextual)
              DropdownButtonFormField<String>(
                isExpanded: true,
                key: ValueKey('metric_${_selectedDomain}_$_selectedMetric'),
                initialValue: _selectedMetric,
                decoration: const InputDecoration(
                  labelText: 'الشرط / المعيار المحدد',
                  border: OutlineInputBorder(),
                ),
                items: _selectedDomain == AchievementCondition.domainLearning
                    ? const [
                        DropdownMenuItem(
                          value: AchievementCondition.metricCompletedLessons,
                          child: Text(
                            'إكمال الدروس التعليمية',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AchievementCondition.metricPassedQuizzes,
                          child: Text(
                            'اجتياز الاختبارات',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AchievementCondition.metricPerfectQuizzes,
                          child: Text(
                            'درجات كاملة (10/10)',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AchievementCondition.metricHighScoreQuizzes,
                          child: Text(
                            'درجات مرتفعة (8/10 فأعلى)',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]
                    : const [
                        DropdownMenuItem(
                          value: AchievementCondition.metricCompletedStories,
                          child: Text(
                            'عدد القصص المقروءة',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AchievementCondition.metricCategoryCompletion,
                          child: Text(
                            'إتمام قراءة تصنيف معين',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AchievementCondition.metricCategoryExplorer,
                          child: Text(
                            'استكشاف جميع الأبواب الستة',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AchievementCondition.metricBookmarkedStories,
                          child: Text(
                            'حفظ سيرة في المحفوظات',
                            style: TextStyle(fontFamily: 'Amiri'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                onChanged: _onMetricChanged,
              ),
              const SizedBox(height: 12),

              // 3. Optional Filter (if metric supports it)
              if (_selectedMetric ==
                  AchievementCondition.metricCategoryCompletion) ...[
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  key: ValueKey('filter_${_selectedFilter ?? 'kholafa'}'),
                  initialValue: _selectedFilter ?? 'kholafa',
                  decoration: const InputDecoration(
                    labelText: 'التصنيف المطلوب إتمامه',
                    border: OutlineInputBorder(),
                  ),
                  items: AchievementCondition.categoryLabels.entries.map((e) {
                    return DropdownMenuItem(
                      value: e.key,
                      child: Text(
                        e.value,
                        style: const TextStyle(fontFamily: 'Amiri'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedFilter = val),
                ),
                const SizedBox(height: 12),
              ],

              // 4. Operator Selector
              DropdownButtonFormField<String>(
                isExpanded: true,
                key: ValueKey('op_$_selectedOperator'),
                initialValue: _selectedOperator,
                decoration: const InputDecoration(
                  labelText: 'المقارنة',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: AchievementCondition.opGte,
                    child: Text(
                      'أكبر من أو يساوي (≥)',
                      style: TextStyle(fontFamily: 'Amiri'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: AchievementCondition.opEq,
                    child: Text(
                      'يساوي تماماً (=)',
                      style: TextStyle(fontFamily: 'Amiri'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedOperator = val);
                  }
                },
              ),
              const SizedBox(height: 12),

              // 5. Target Input
              TextField(
                controller: _targetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'الهدف الرقمي (Target)',
                  border: OutlineInputBorder(),
                  hintText: 'e.g. 10',
                ),
              ),
              const SizedBox(height: 12),

              // 5. Live Human-Readable Condition Preview
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFB08A3E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFB08A3E).withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.visibility,
                          size: 16,
                          color: Color(0xFFB08A3E),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'معاينة شرط المنح للمستخدم:',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E2012),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      previewCondition.toHumanReadableText(),
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E6B47),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 6. Identifier (ID)
              TextField(
                controller: _idController,
                enabled: _isNew,
                decoration: const InputDecoration(
                  labelText: 'المعرّف الكنسي (ID)',
                  hintText: 'e.g. learning_custom_10',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              // 7. Title (Arabic)
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'اسم الوسام بالعربية',
                  hintText: 'e.g. نجم التعلم',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              // 8. Description (Arabic)
              TextField(
                controller: _descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'وصف الوسام وشروطه',
                  hintText: 'e.g. أكمل 10 دروس من دروس تعلم الأطفال',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              // 9. Sort Order & Icon Key
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _sortController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'الترتيب (Sort Order)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _iconController,
                      decoration: const InputDecoration(
                        labelText: 'مفتاح الأيقونة (Icon Key)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 10. Status: Active Switch
              SwitchListTile(
                title: const Text(
                  'حالة الوسام: فعال في التقييم',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 14),
                ),
                subtitle: Text(
                  _isActive
                      ? 'الوسام نشط وسيتم تقييمه ومنحه للمستخدمين المستحقين'
                      : 'الوسام معطل حالياً ولن يتم منحه لمستخدمين جدد',
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 12),
                ),
                value: _isActive,
                activeThumbColor: const Color(0xFF2E6B47),
                onChanged: (val) => setState(() => _isActive = val),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء', style: TextStyle(fontFamily: 'Amiri')),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2E6B47),
            foregroundColor: Colors.white,
          ),
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'حفظ الوسام',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final id = _idController.text.trim();
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();
    final target = int.tryParse(_targetController.text.trim()) ?? 0;
    final sort = int.tryParse(_sortController.text.trim()) ?? 1;
    final icon = _iconController.text.trim();

    // Validation
    if (id.isEmpty) {
      setState(() => _validationError = 'يجب إدخال معرّف صحيح للوسام (ID).');
      return;
    }
    if (title.isEmpty) {
      setState(() => _validationError = 'يجب إدخال اسم الوسام بالعربية.');
      return;
    }
    if (target < 1) {
      setState(
        () => _validationError = 'الهدف الرقمي يجب أن يكون رقماً صحيحاً ≥ 1.',
      );
      return;
    }

    setState(() {
      _validationError = null;
      _isSaving = true;
    });

    final condition = AchievementCondition(
      domain: _selectedDomain,
      metric: _selectedMetric,
      op: _selectedOperator,
      targetValue: target,
      filter: _selectedFilter,
    );

    final achievement = Achievement(
      id: id,
      titleAr: title,
      descriptionAr: desc.isEmpty ? condition.toHumanReadableText() : desc,
      badgeIcon: icon.isEmpty ? 'kholafa_complete' : icon,
      targetValue: target,
      sortOrder: sort,
      group: _selectedDomain,
      condition: condition,
      isSystem: _isSystem,
      isActive: _isActive,
    );

    try {
      await widget.onSave(achievement);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _validationError = 'حدث خطأ أثناء الحفظ: $e';
          _isSaving = false;
        });
      }
    }
  }
}
