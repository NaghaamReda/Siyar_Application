import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/safe_back_scope.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../bookmarks/domain/bookmark_repository.dart';
import '../../progress/domain/user_progress.dart';
import '../../stories/domain/story.dart';
import '../../achievements/presentation/achievements_providers.dart';
import '../../achievements/presentation/widgets/achievement_celebration_banner.dart';

import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';

/// Comprehensive biography reader screen displaying authentic prose, sections, and citations.
///
/// Invariant: All historical text is displayed strictly verbatim.
class StoryDetailScreen extends ConsumerStatefulWidget {
  final String storyId;

  const StoryDetailScreen({super.key, required this.storyId});

  @override
  ConsumerState<StoryDetailScreen> createState() => _StoryDetailScreenState();
}

class _StoryDetailScreenState extends ConsumerState<StoryDetailScreen> {
  Story? _story;
  bool _isLoading = true;
  String? _error;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _loadStory();
  }

  Future<void> _loadStory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(storyRepositoryProvider);
      final story = await repo.getStoryById(widget.storyId);
      if (!mounted) return;
      if (story != null) {
        setState(() {
          _story = story;
          _isLoading = false;
        });

        // Record reading progress for active user
        final user = await ensureActiveUserSession(ref);
        if (user != null) {
          final progressRepo = ref.read(progressRepositoryProvider);
          final existingProgress = await progressRepo.getProgress(
            user.uid,
            story.id,
          );
          if (mounted && existingProgress != null) {
            setState(() {
              _isCompleted = existingProgress.isCompleted;
            });
          }

          if (mounted) {
            await progressRepo.saveProgress(
              user.uid,
              UserProgress(
                storyId: story.id,
                isStarted: true,
                isCompleted: existingProgress?.isCompleted ?? false,
                completedAt: existingProgress?.completedAt,
                scrollPercent: existingProgress?.scrollPercent ?? 0.0,
                lastReadAt: DateTime.now(),
                updatedAt: DateTime.now(),
              ),
            );
          }
        }
      } else {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _error = 'لم يتم العثور على ترجمة الصحابي';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'تعذر تحميل الترجمة: $e';
      });
    }
  }

  Future<void> _markStoryCompleted() async {
    if (_story == null || _isCompleted) return;

    final user = await ensureActiveUserSession(ref);
    if (user == null) return;

    setState(() {
      _isCompleted = true;
    });

    final progressRepo = ref.read(progressRepositoryProvider);
    final now = DateTime.now();
    await progressRepo.saveProgress(
      user.uid,
      UserProgress(
        storyId: _story!.id,
        isStarted: true,
        isCompleted: true,
        scrollPercent: 1.0,
        completedAt: now,
        lastReadAt: now,
        updatedAt: now,
      ),
    );

    // Invalidate continue reading so it drops immediately from home card
    ref.invalidate(continueReadingStoryProvider);

    // Evaluate achievements and trigger celebratory feedback if newly unlocked
    if (mounted) {
      await ref
          .read(achievementsEvaluationServiceProvider)
          .evaluateAndPersist();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookmarksAsync = ref.watch(userBookmarksMapProvider);
    final isBookmarked =
        _story != null &&
        (bookmarksAsync.asData?.value.contains(_story!.id) ?? false);

    final isCompletedReactive = ref.watch(
      userCompletedStoryIdsProvider.select(
        (set) => _story != null && set.contains(_story!.id),
      ),
    );
    final isStoryCompleted = _isCompleted || isCompletedReactive;

    return SafeBackScope(
      fallbackRoute: '/stories',
      child: Scaffold(
        backgroundColor: context.canvasColor,
        appBar: AppBar(
          backgroundColor: context.canvasColor,
          elevation: 0,
          leading: const AppBackButton(
            fallbackRoute: '/stories',
            tooltip: 'العودة للقصص',
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _story?.name ?? 'ترجمة الصحابي',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: context.textPrimary,
              ),
            ),
          ),
          actions: [
            if (_story != null)
              IconButton(
                icon: Icon(
                  isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: isBookmarked
                      ? context.goldColor
                      : context.textSecondary,
                ),
                tooltip: isBookmarked ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
                onPressed: () async {
                  final user = await ensureActiveUserSession(ref);
                  if (user == null) return;
                  final repo = ref.read(
                    progressRepositoryProvider,
                  ) as BookmarkRepository;
                  await repo.toggleBookmark(user.uid, _story!.id);
                },
              ),
          ],
        ),
      body: AchievementCelebrationListener(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(color: context.goldColor),
                )
              : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: context.primaryAccent,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 18,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.goldColor,
                            foregroundColor: context.isDark ? AppColors.darkMidnightNavy : const Color(0xFF241708),
                          ),
                          onPressed: _loadStory,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                )
              : _story == null
              ? const SizedBox.shrink()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Editorial Chapter Hero Header
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                            decoration: BoxDecoration(
                              color: context.surfaceColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: context.goldColor.withValues(alpha: 0.35),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: context.isDark ? Colors.black26 : const Color(0x0A2E2012),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: context.surfaceElevated,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: context.goldColor,
                                      width: 1.8,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    _story!.medallion,
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: context.primaryAccent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  _story!.name,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Aref Ruqaa',
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: context.textPrimary,
                                  ),
                                ),
                                if (_story!.laqab != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _story!.laqab!,
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 16,
                                      color: context.primaryAccent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Text(
                                  _story!.teaser,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 16.5,
                                    height: 1.75,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Summary (مقدمة ونسب)
                          if (_story!.summary.isNotEmpty) ...[
                            _SectionCard(
                              title: 'مقدمة ونسب',
                              content: _story!.summary,
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Embedded Sections
                          ..._story!.sections.map((section) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _SectionCard(
                                title: section.title,
                                content: section.body,
                              ),
                            );
                          }),

                          // Citations (المصادر والمراجع المعتمدة)
                          if (_story!.citations.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: context.surfaceColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: context.borderSubtle,
                                  width: 1.0,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.source_outlined,
                                        size: 18,
                                        color: context.goldColor,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'المصادر والمراجع المعتمدة',
                                          style: TextStyle(
                                            fontFamily: 'Amiri',
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: context.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ..._story!.citations.map(
                                    (c) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        '• ${c.rawText}',
                                        style: TextStyle(
                                          fontFamily: 'Amiri',
                                          fontSize: 14,
                                          height: 1.5,
                                          color: context.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Story Completion Section (Phase 10)
                          _buildCompletionSection(isStoryCompleted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
  }

  Widget _buildCompletionSection(bool isCompleted) {
    if (isCompleted) {
      return Container(
        margin: const EdgeInsets.only(top: 24, bottom: 32),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.goldColor, width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: context.goldColor, size: 22),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'تمت قراءة سيرة هذا الصحابي الجليل بنجاح ۞',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 24, bottom: 32),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderSubtle),
      ),
      child: Column(
        children: [
          Text(
            'هل أتممت قراءة هذه السيرة المباركة؟',
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            key: const Key('complete_story_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.goldColor,
              foregroundColor: context.isDark ? AppColors.darkMidnightNavy : const Color(0xFF241708),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _markStoryCompleted,
            icon: const Icon(Icons.done_all, size: 20),
            label: const Text(
              'إتمام قراءة السيرة',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String content;

  const _SectionCard({
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.borderSubtle.withValues(alpha: context.isDark ? 0.35 : 0.65),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 3.5,
                height: 18,
                decoration: BoxDecoration(
                  color: context.goldColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Aref Ruqaa',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.primaryAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SelectableText(
            content,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 17,
              height: 1.85,
              color: context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
