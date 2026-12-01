import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_content_repository.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_dashboard_metrics.dart';
import 'package:siyar_al_sahaba/features/admin/domain/audit_record.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/achievements_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/overview_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/references_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/settings_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/stories_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/timeline_section.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

class _FakeAdminRepo implements AdminContentRepository {
  final List<Story> stories = [];
  final List<Category> categories = [];
  final List<TimelineEvent> timeline = [];
  final List<ReferenceWork> references = [];
  final List<Achievement> achievements = [];

  @override
  Future<AdminDashboardMetrics> getLiveMetrics() async {
    return AdminDashboardMetrics(
      totalStories: stories.length,
      publishedStories: stories.where((s) => s.isPublished).length,
      draftStories: stories.where((s) => !s.isPublished).length,
      totalCategories: categories.length,
      totalQuotes: 3,
      totalWisdom: 3,
      totalTimeline: timeline.length,
      totalReferences: references.length,
      totalAchievements: achievements.length,
      totalUsers: 1,
      lastCalculatedAt: DateTime.utc(2026, 9, 20),
    );
  }

  @override
  Future<List<Story>> getAllStories({bool includeDrafts = true}) async =>
      stories;

  @override
  Future<Story?> getStoryById(String id) async =>
      stories.cast<Story?>().firstWhere((s) => s?.id == id, orElse: () => null);

  @override
  Future<void> saveStory(
    Story story, {
    required String actorUid,
    required String actorEmail,
    bool confirmHistoricalProseEdit = false,
  }) async {
    stories.removeWhere((s) => s.id == story.id);
    stories.add(story);
  }

  @override
  Future<void> setStoryPublishStatus(
    String storyId,
    bool isPublished, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<void> deleteStory(
    String storyId, {
    required String actorUid,
    required String actorEmail,
  }) async {
    stories.removeWhere((s) => s.id == storyId);
  }

  @override
  Future<List<Category>> getAllCategories() async => categories;

  @override
  Future<void> saveCategory(
    Category category, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<TimelineEvent>> getAllTimeline() async => timeline;

  @override
  Future<void> saveTimeline(
    TimelineEvent event, {
    required String actorUid,
    required String actorEmail,
  }) async {
    timeline.removeWhere((e) => e.id == event.id);
    timeline.add(event);
  }

  @override
  Future<void> deleteTimeline(
    String eventId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<ReferenceWork>> getAllReferences() async => references;

  @override
  Future<void> saveReference(
    ReferenceWork reference, {
    required String actorUid,
    required String actorEmail,
  }) async {
    references.removeWhere((r) => r.id == reference.id);
    references.add(reference);
  }

  @override
  Future<void> deleteReference(
    String referenceId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<Achievement>> getAllAchievements() async => achievements;

  @override
  Future<void> saveAchievement(
    Achievement achievement, {
    required String actorUid,
    required String actorEmail,
  }) async {
    achievements.removeWhere((a) => a.id == achievement.id);
    achievements.add(achievement);
  }

  @override
  Future<void> deleteAchievement(
    String achievementId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<Quote>> getAllQuotes() async => [];
  @override
  Future<void> saveQuote(
    Quote quote, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> deleteQuote(
    String quoteId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<WisdomArticle>> getAllWisdom() async => [];
  @override
  Future<void> saveWisdom(
    WisdomArticle wisdom, {
    required String actorUid,
    required String actorEmail,
    bool confirmHistoricalProseEdit = false,
  }) async {}
  @override
  Future<void> deleteWisdom(
    String wisdomId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<AuditRecord>> getAuditLogs({
    int limit = 50,
    String? entityType,
  }) async => [];

  @override
  Future<void> logAudit(AuditRecord record) async {}

  @override
  Future<Map<String, dynamic>> lookupUserAccount(String identifier) async => {};
}

class _FakeAuthController extends AuthController {
  @override
  AsyncValue<AppUser?> build() {
    return const AsyncValue.data(
      AppUser(
        uid: 'admin-actor-qa',
        email: 'admin-qa@siyar.org',
        isAnonymous: false,
      ),
    );
  }
}

void main() {
  group('Admin Additional Sections Widget QA (Overview, Stories, Timeline, References, Achievements, Settings)', () {
    late _FakeAdminRepo fakeRepo;

    setUp(() {
      fakeRepo = _FakeAdminRepo();

      fakeRepo.categories.add(
        const Category(
          id: 'kholafa',
          nameAr: 'الخلفاء الراشدون',
          descriptionAr: 'أئمة الهدى',
          sortOrder: 1,
          storyCount: 4,
        ),
      );

      fakeRepo.stories.add(
        const Story(
          id: 'abu-bakr',
          legacyId: 'abu-bakr',
          name: 'أبو بكر الصديق',
          normalizedName: 'ابو بكر الصديق',
          searchKeywords: ['أبو بكر', 'الصديق'],
          laqab: 'الصديق',
          medallion: 'رضي الله عنه',
          teaser: 'أول الخلفاء الراشدين',
          categoryIds: ['kholafa'],
          summary: 'سيرة الصديق رضي الله عنه',
          sections: [
            StorySection(
              title: 'المولد والنشأة',
              body: 'ولد بمكة بعد عام الفيل بسنتين.',
            ),
          ],
          citations: [],
          sortOrder: 1,
          isPublished: true,
        ),
      );

      fakeRepo.timeline.add(
        const TimelineEvent(
          id: 'event-01',
          yearCE: 622,
          badge: '١ هـ',
          datetimeTag: '0622',
          title: 'الهجرة النبوية المباركة إلى المدينة المنورة',
          description: 'تأسيس الدولة الإسلامية وبناء المسجد النبوي الشريف.',
          sortOrder: 1,
        ),
      );

      fakeRepo.references.add(
        const ReferenceWork(
          id: 'ref-01',
          title: 'سير أعلام النبلاء',
          author: 'الإمام الذهبي',
          deathYear: '748 هـ',
          deathYearAH: 748,
          sortOrder: 1,
        ),
      );

      fakeRepo.achievements.add(
        const Achievement(
          id: 'ach-01',
          titleAr: 'وسام الخلفاء الراشدين',
          descriptionAr: 'إتمام قراءة جميع سير الخلفاء الراشدين الأربعة.',
          badgeIcon: 'military_tech',
          targetValue: 4,
          sortOrder: 1,
        ),
      );
    });

    Widget createTestHarness(Widget child) {
      return ProviderScope(
        overrides: [
          adminRepositoryProvider.overrideWithValue(fakeRepo),
          adminActorProvider.overrideWithValue((
            uid: 'admin-actor-qa',
            email: 'admin-qa@siyar.org',
          )),
          authControllerProvider.overrideWith(() => _FakeAuthController()),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: child,
            ),
          ),
        ),
      );
    }

    testWidgets(
      '1. OverviewSection renders metrics cards and triggers navigation',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        int navigatedIndex = -1;
        await tester.pumpWidget(
          createTestHarness(
            OverviewSection(onNavigateToSection: (idx) => navigatedIndex = idx),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('نظرة عامة على المنظومة'), findsOneWidget);
        expect(find.text('إجمالي السير الموثقة'), findsOneWidget);
        expect(find.text('التصنيفات والطبقات'), findsOneWidget);
        expect(find.text('المراجع المعتمدة'), findsOneWidget);

        // Verify quick navigation cards respond
        final storiesCard = find.text('إجمالي السير الموثقة');
        if (storiesCard.evaluate().isNotEmpty) {
          await tester.tap(storiesCard.first);
          await tester.pumpAndSettle();
          expect(navigatedIndex, equals(1));
        }
      },
    );

    testWidgets(
      '2. StoriesSection renders story list, search, and invokes onEditStory',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        bool editCalled = false;
        await tester.pumpWidget(
          createTestHarness(
            StoriesSection(
              onEditStory: (story) {
                editCalled = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('إدارة سِيَرِ الصحابة رضي الله عنهم'), findsOneWidget);
        expect(find.text('أبو بكر الصديق'), findsWidgets);
        expect(find.text('الصديق'), findsWidgets);

        // Tap add new story button
        await tester.tap(find.text('إضافة سيرة جديدة'));
        await tester.pumpAndSettle();
        expect(editCalled, isTrue);
      },
    );

    testWidgets(
      '3. TimelineSection renders milestone cards and opens create modal',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestHarness(const TimelineSection()));
        await tester.pumpAndSettle();

        expect(
          find.text('الخط الزمني والمعالم التاريخية (Timeline)'),
          findsOneWidget,
        );
        expect(
          find.text('الهجرة النبوية المباركة إلى المدينة المنورة'),
          findsOneWidget,
        );
        expect(find.text('١ هـ'), findsOneWidget);

        // Tap add new milestone button
        await tester.tap(find.text('إضافة محطة جديدة'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      '4. ReferencesSection renders bibliography and opens create modal',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestHarness(const ReferencesSection()));
        await tester.pumpAndSettle();

        expect(
          find.text('المراجع والمصادر التوثيقية (Bibliography Works)'),
          findsOneWidget,
        );
        expect(find.text('سير أعلام النبلاء'), findsOneWidget);
        expect(find.text('الإمام الذهبي'), findsOneWidget);

        // Tap add new reference work
        await tester.tap(find.text('إضافة مرجع جديد'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      '5. AchievementsSection renders badges and opens create modal',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestHarness(const AchievementsSection()));
        await tester.pumpAndSettle();

        expect(
          find.text('الأوسمة والإنجازات (Achievements Shelf)'),
          findsOneWidget,
        );
        expect(find.text('وسام الخلفاء الراشدين'), findsOneWidget);
        expect(
          find.text('إتمام قراءة جميع سير الخلفاء الراشدين الأربعة.'),
          findsOneWidget,
        );

        // Tap add new achievement
        await tester.tap(find.text('إضافة وسام جديد'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      '6. SettingsSection renders system diagnostic info and admin session',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestHarness(const SettingsSection()));
        await tester.pumpAndSettle();

        expect(find.text('بيانات جلسة المشرف الحالي'), findsOneWidget);
        expect(find.text('admin-qa@siyar.org'), findsOneWidget);
        expect(find.text('admin-actor-qa'), findsOneWidget);
        expect(find.text('me-central2 (الدمام)'), findsOneWidget);
        expect(find.text('مفعلة — 127 سيرة محمية'), findsOneWidget);
      },
    );
  });
}
