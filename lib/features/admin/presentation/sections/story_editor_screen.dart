import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../stories/domain/story.dart';
import '../../../stories/domain/story_citation.dart';
import '../../../stories/domain/story_section.dart';
import '../admin_providers.dart';
import '../widgets/historical_prose_warning_dialog.dart';

/// Comprehensive editor for companion biography entities.
/// Strictly enforces:
/// 1. Canonical & Legacy ID immutability for migrated biographies.
/// 2. Separation between administrative metadata and historical prose.
/// 3. Confirmation dialog before saving modified historical prose.
class StoryEditorScreen extends ConsumerStatefulWidget {
  final Story? initialStory;
  final VoidCallback onBack;

  const StoryEditorScreen({super.key, this.initialStory, required this.onBack});

  @override
  ConsumerState<StoryEditorScreen> createState() => _StoryEditorScreenState();
}

class _StoryEditorScreenState extends ConsumerState<StoryEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late bool _isNew;
  late TextEditingController _idController;
  late TextEditingController _nameController;
  late TextEditingController _laqabController;
  late TextEditingController _medallionController;
  late TextEditingController _teaserController;
  late TextEditingController _summaryController;
  late TextEditingController _sortOrderController;
  late bool _isPublished;
  late List<String> _selectedCategoryIds;
  late List<StorySection> _sections;
  late List<StoryCitation> _citations;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.initialStory;
    _isNew = s == null;

    _idController = TextEditingController(text: s?.id ?? '');
    _nameController = TextEditingController(text: s?.name ?? '');
    _laqabController = TextEditingController(text: s?.laqab ?? '');
    _medallionController = TextEditingController(text: s?.medallion ?? 'أ');
    _teaserController = TextEditingController(text: s?.teaser ?? '');
    _summaryController = TextEditingController(text: s?.summary ?? '');
    _sortOrderController = TextEditingController(
      text: (s?.sortOrder ?? 128).toString(),
    );
    _isPublished = s?.isPublished ?? true;
    _selectedCategoryIds = List.from(s?.categoryIds ?? ['muhajir']);
    _sections = List.from(s?.sections ?? []);
    _citations = List.from(s?.citations ?? []);
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _laqabController.dispose();
    _medallionController.dispose();
    _teaserController.dispose();
    _summaryController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(adminCategoriesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Navigation & Action Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    AppBackButton(
                      onPressed: widget.onBack,
                      tooltip: 'العودة إلى القائمة',
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isNew
                          ? 'إضافة سيرة صحابي جديد'
                          : 'تعديل سيرة: ${widget.initialStory!.name}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2012),
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E6B47),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: _isSaving ? null : _handleSave,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save, size: 20),
                  label: const Text('حفظ التغييرات'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Notice Banner for Migrated Biographies
            if (!_isNew)
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFB08A3E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFB08A3E)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      color: Color(0xFFB08A3E),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'المعرّف الكنسي (${widget.initialStory!.id}) والمعرّف المرجعي (${widget.initialStory!.legacyId}) ثابتان غير قابلين للتغيير لحماية الروابط وتاريخ الترحيل.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF2E2012),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Metadata Section
            _buildSectionCard(
              title: 'البيانات التوثيقية والتعريفية',
              icon: Icons.badge_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _idController,
                          enabled: _isNew,
                          decoration: const InputDecoration(
                            labelText: 'المعرّف الكنسي (ID)',
                            hintText: 'e.g. abu-bakr, bura-a',
                            helperText:
                                'مفتاح المستند الفريد في قاعدة البيانات',
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'المعرّف الكنسي مطلوب';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'الاسم الشريف للصحابي',
                            hintText: 'e.g. أبو بكرٍ الصِّدِّيق',
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'اسم الصحابي مطلوب';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _laqabController,
                          decoration: const InputDecoration(
                            labelText: 'اللقب أو الصفة الشهيرة',
                            hintText: 'e.g. الصِّدِّيق، أمين هذه الأمة',
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 120,
                        child: TextFormField(
                          controller: _medallionController,
                          decoration: const InputDecoration(
                            labelText: 'رمز الميدالية',
                            hintText: 'e.g. أ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 140,
                        child: TextFormField(
                          controller: _sortOrderController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'الترتيب (1-127)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _teaserController,
                    decoration: const InputDecoration(
                      labelText: 'عبارة التشويق (Teaser)',
                      hintText: 'موجز قصير يظهر في بطاقة العرض الرئيسية',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _summaryController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'مقدمة السيرة (Summary)',
                      hintText: 'الملخص الشامل للترجمة',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Switch(
                        value: _isPublished,
                        activeThumbColor: const Color(0xFF2E6B47),
                        onChanged: (val) => setState(() => _isPublished = val),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isPublished
                            ? 'السيرة منشورة ومتاحة للعموم'
                            : 'مسودة غير منشورة',
                        style: TextStyle(
                          color: _isPublished
                              ? const Color(0xFF2E6B47)
                              : const Color(0xFF96442E),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Categories Selector
            _buildSectionCard(
              title: 'تصنيفات الصحابي وطبقاته',
              icon: Icons.category_outlined,
              child: categoriesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('خطأ في تحميل التصنيفات: $e'),
                data: (cats) => Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: cats.map((c) {
                    final selected = _selectedCategoryIds.contains(c.id);
                    return FilterChip(
                      label: Text(c.nameAr),
                      selected: selected,
                      selectedColor: const Color(0xFFB08A3E)
                          .withValues(alpha: 0.3),
                      checkmarkColor: const Color(0xFF2E2012),
                      onSelected: (bool isSelected) {
                        setState(() {
                          if (isSelected) {
                            _selectedCategoryIds.add(c.id);
                          } else {
                            _selectedCategoryIds.remove(c.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Embedded Historical Sections Manager
            _buildSectionCard(
              title:
                  'المتن التراثي والأقسام المفصلة (Protected Historical Prose)',
              icon: Icons.article_outlined,
              trailing: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5C4830),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onPressed: _addNewSection,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('إضافة قسم جديد'),
              ),
              child: Column(
                children: [
                  if (_sections.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('لا توجد أقسام مضافة بعد.'),
                    )
                  else
                    ..._sections.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final section = entry.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE0D3BC)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: const Color(0xFFB08A3E),
                                  child: Text(
                                    '${idx + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    initialValue: section.title,
                                    decoration: const InputDecoration(
                                      labelText: 'عنوان القسم',
                                      isDense: true,
                                    ),
                                    onChanged: (val) {
                                      _sections[idx] = StorySection(
                                        title: val,
                                        body: _sections[idx].body,
                                      );
                                    },
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Color(0xFF96442E),
                                  ),
                                  tooltip: 'حذف هذا القسم',
                                  onPressed: () {
                                    setState(() => _sections.removeAt(idx));
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              initialValue: section.body,
                              maxLines: 6,
                              decoration: const InputDecoration(
                                labelText: 'نص المتن التراثي للقسم',
                                alignLabelWithHint: true,
                              ),
                              onChanged: (val) {
                                _sections[idx] = StorySection(
                                  title: _sections[idx].title,
                                  body: val,
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Citations & References Manager
            _buildSectionCard(
              title: 'الاستشهادات والمصادر التوثيقية (Citations)',
              icon: Icons.menu_book_outlined,
              trailing: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5C4830),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onPressed: _addNewCitation,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('إضافة استشهاد'),
              ),
              child: Column(
                children: [
                  if (_citations.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('لا توجد استشهادات مسجلة.'),
                    )
                  else
                    ..._citations.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final cit = entry.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE0D3BC)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                initialValue: cit.rawText,
                                decoration: const InputDecoration(
                                  labelText: 'نص الاستشهاد',
                                  isDense: true,
                                ),
                                onChanged: (val) {
                                  _citations[idx] = StoryCitation(
                                    rawText: val,
                                    workTitle: _citations[idx].workTitle,
                                    author: _citations[idx].author,
                                    context: _citations[idx].context,
                                    refId: _citations[idx].refId,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                initialValue: cit.workTitle ?? '',
                                decoration: const InputDecoration(
                                  labelText: 'اسم المرجع',
                                  isDense: true,
                                ),
                                onChanged: (val) {
                                  _citations[idx] = StoryCitation(
                                    rawText: _citations[idx].rawText,
                                    workTitle: val.isEmpty ? null : val,
                                    author: _citations[idx].author,
                                    context: _citations[idx].context,
                                    refId: _citations[idx].refId,
                                  );
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Color(0xFF96442E),
                              ),
                              onPressed: () {
                                setState(() => _citations.removeAt(idx));
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Bottom Action Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: widget.onBack,
                  child: const Text('إلغاء والعودة'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E6B47),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                  ),
                  onPressed: _isSaving ? null : _handleSave,
                  child: const Text('حفظ السيرة في قاعدة البيانات'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _addNewSection() {
    setState(() {
      _sections.add(const StorySection(title: '', body: ''));
    });
  }

  void _addNewCitation() {
    setState(() {
      _citations.add(const StoryCitation(rawText: ''));
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final initial = widget.initialStory;
    bool confirmHistoricalProseEdit = false;

    // Check if prose sections changed for existing migrated story
    if (initial != null) {
      final proseChanged = !listEquals(initial.sections, _sections);
      if (proseChanged) {
        final confirmed = await HistoricalProseWarningDialog.show(
          context,
          storyName: initial.name,
          storyId: initial.id,
        );
        if (!confirmed) {
          return; // User canceled
        }
        confirmHistoricalProseEdit = true;
      }
    }

    setState(() => _isSaving = true);

    try {
      final canonicalId = _idController.text.trim();
      final legacyId = initial?.legacyId ?? canonicalId;
      final name = _nameController.text.trim();
      final normalizedName = ArabicSearchNormalizer.normalize(name);
      final searchKeywords = ArabicSearchNormalizer.extractKeywords(
        '$name ${_laqabController.text} ${_teaserController.text}',
      );

      final story = Story(
        id: canonicalId,
        legacyId: legacyId,
        name: name,
        normalizedName: normalizedName,
        searchKeywords: searchKeywords,
        laqab: _laqabController.text.trim().isEmpty
            ? null
            : _laqabController.text.trim(),
        medallion: _medallionController.text.trim().isEmpty
            ? 'أ'
            : _medallionController.text.trim(),
        teaser: _teaserController.text.trim(),
        categoryIds: _selectedCategoryIds,
        summary: _summaryController.text.trim(),
        sections: _sections,
        citations: _citations,
        sortOrder: int.tryParse(_sortOrderController.text) ?? 128,
        isPublished: _isPublished,
        version: (initial?.version ?? 1) + 1,
        createdAt: initial?.createdAt ?? DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      );

      await ref
          .read(adminStoriesProvider.notifier)
          .saveStory(
            story,
            confirmHistoricalProseEdit: confirmHistoricalProseEdit,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ سيرة الصحابي بنجاح وتحديث سجل الرقابة.'),
            backgroundColor: Color(0xFF2E6B47),
          ),
        );
        widget.onBack();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حفظ السيرة: $e'),
            backgroundColor: const Color(0xFF96442E),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF8F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0D3BC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(icon, color: const Color(0xFFB08A3E), size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E2012),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // ignore: use_null_aware_elements
              if (trailing != null) trailing,
            ],
          ),
          const Divider(height: 24, color: Color(0xFFE0D3BC)),
          child,
        ],
      ),
    );
  }
}
