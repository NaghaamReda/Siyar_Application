import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_content_repository.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_dashboard_metrics.dart';
import 'package:siyar_al_sahaba/features/admin/domain/audit_record.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/categories_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/quotes_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/references_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/timeline_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/wisdom_section.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

class _MockAdminRepository implements AdminContentRepository {
  final List<Category> savedCategories = [];
  final List<ReferenceWork> savedReferences = [];
  final List<TimelineEvent> savedTimeline = [];
  final List<Quote> savedQuotes = [];
  final List<WisdomArticle> savedWisdom = [];

  int saveCategoryCalls = 0;
  int saveReferenceCalls = 0;
  int saveTimelineCalls = 0;
  int saveQuoteCalls = 0;
  int saveWisdomCalls = 0;

  @override
  Future<AdminDashboardMetrics> getLiveMetrics() async {
    return AdminDashboardMetrics(
      totalStories: 127,
      publishedStories: 127,
      draftStories: 0,
      totalCategories: 6,
      totalQuotes: 3,
      totalWisdom: 3,
      totalTimeline: 14,
      totalReferences: 10,
      totalAchievements: 5,
      totalUsers: 1,
      lastCalculatedAt: DateTime.utc(2026, 10, 11),
    );
  }

  @override
  Future<List<Story>> getAllStories({bool includeDrafts = true}) async => [];
  @override
  Future<Story?> getStoryById(String id) async => null;
  @override
  Future<void> saveStory(
    Story story, {
    required String actorUid,
    required String actorEmail,
    bool confirmHistoricalProseEdit = false,
  }) async {}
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
  }) async {}

  @override
  Future<List<Category>> getAllCategories() async => [
    const Category(
      id: 'kholafa',
      nameAr: 'الخلفاء الراشدون',
      descriptionAr: 'أئمة الهدى',
      sortOrder: 1,
      storyCount: 4,
    ),
  ];

  @override
  Future<void> saveCategory(
    Category category, {
    required String actorUid,
    required String actorEmail,
  }) async {
    saveCategoryCalls++;
    savedCategories.add(category);
  }

  @override
  Future<void> deleteCategory(
    String categoryId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<TimelineEvent>> getAllTimeline() async => [
    const TimelineEvent(
      id: 'event-01',
      yearCE: 622,
      yearAH: 1,
      badge: '١ هـ',
      datetimeTag: '0622',
      title: 'الهجرة النبوية المباركة',
      description: 'تأسيس الدولة الإسلامية وبناء المسجد النبوي الشريف.',
      sortOrder: 1,
    ),
  ];

  @override
  Future<void> saveTimeline(
    TimelineEvent event, {
    required String actorUid,
    required String actorEmail,
  }) async {
    saveTimelineCalls++;
    savedTimeline.add(event);
  }

  @override
  Future<void> deleteTimeline(
    String eventId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<ReferenceWork>> getAllReferences() async => [
    const ReferenceWork(
      id: 'ref-01',
      title: 'سير أعلام النبلاء',
      author: 'الإمام الذهبي',
      deathYear: '748 هـ',
      deathYearAH: 748,
      sortOrder: 1,
    ),
  ];

  @override
  Future<void> saveReference(
    ReferenceWork reference, {
    required String actorUid,
    required String actorEmail,
  }) async {
    saveReferenceCalls++;
    savedReferences.add(reference);
  }

  @override
  Future<void> deleteReference(
    String referenceId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<Achievement>> getAllAchievements() async => [];
  @override
  Future<void> saveAchievement(
    Achievement achievement, {
    required String actorUid,
    required String actorEmail,
  }) async {}
  @override
  Future<void> deleteAchievement(
    String achievementId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<Quote>> getAllQuotes() async => [
    const Quote(
      id: 'quote-01',
      text: 'أرحنا بها يا بلال',
      source: 'سنن أبي داود',
      sortOrder: 1,
    ),
  ];

  @override
  Future<void> saveQuote(
    Quote quote, {
    required String actorUid,
    required String actorEmail,
  }) async {
    saveQuoteCalls++;
    savedQuotes.add(quote);
  }

  @override
  Future<void> deleteQuote(
    String quoteId, {
    required String actorUid,
    required String actorEmail,
  }) async {}

  @override
  Future<List<WisdomArticle>> getAllWisdom() async => [
    const WisdomArticle(
      id: 'wisdom-01',
      numberBadge: '١',
      title: 'الثبات على المبدأ',
      body: 'دروس وعبر من سيرة الصحابة الكرام في الصبر والتضحية.',
      sortOrder: 1,
    ),
  ];

  @override
  Future<void> saveWisdom(
    WisdomArticle wisdom, {
    required String actorUid,
    required String actorEmail,
  }) async {
    saveWisdomCalls++;
    savedWisdom.add(wisdom);
  }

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

Widget _wrap(Widget child, _MockAdminRepository repo) {
  return ProviderScope(
    overrides: [
      adminRepositoryProvider.overrideWithValue(repo),
      adminActorProvider.overrideWithValue((
        uid: 'admin-tester',
        email: 'admin@siyar.local',
      )),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  late _MockAdminRepository repo;

  setUp(() {
    repo = _MockAdminRepository();
  });

  group('VAL-ADM-02: Category Form Validation', () {
    testWidgets(
      'Empty or invalid Category fields show errors and block submission',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(_wrap(const CategoriesSection(), repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إضافة تصنيف جديد'));
        await tester.pumpAndSettle();

        // Attempt to save empty form
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('معرّف التصنيف مطلوب'), findsOneWidget);
        expect(find.text('اسم التصنيف باللغة العربية مطلوب'), findsOneWidget);
        expect(repo.saveCategoryCalls, equals(0));

        // Enter invalid ID (spaces or uppercase)
        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), 'INVALID ID');
        await tester.enterText(textFields.at(1), '   '); // whitespace only
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(
          find.text('يجب أن يحتوي فقط على أحرف إنجليزية صغيرة وأرقام و_ -'),
          findsOneWidget,
        );
        expect(find.text('اسم التصنيف باللغة العربية مطلوب'), findsOneWidget);
        expect(repo.saveCategoryCalls, equals(0));

        // Enter invalid sort order
        await tester.enterText(textFields.at(0), 'valid-cat');
        await tester.enterText(textFields.at(1), 'تصنيف تجريبي');
        await tester.enterText(textFields.at(3), '-5'); // negative sortOrder
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('أدخل رقماً صحيحاً (١ أو أكثر)'), findsOneWidget);
        expect(repo.saveCategoryCalls, equals(0));

        // Correct sortOrder and storyCount
        await tester.enterText(textFields.at(3), '2');
        await tester.enterText(textFields.at(4), '10');
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        // Successful save
        expect(repo.saveCategoryCalls, equals(1));
        expect(repo.savedCategories.first.id, equals('valid-cat'));
        expect(repo.savedCategories.first.nameAr, equals('تصنيف تجريبي'));
        expect(repo.savedCategories.first.sortOrder, equals(2));
        expect(repo.savedCategories.first.storyCount, equals(10));
      },
    );
  });

  group('VAL-ADM-02: Reference Form Validation', () {
    testWidgets(
      'Empty or invalid Reference fields show errors and block submission',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(_wrap(const ReferencesSection(), repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إضافة مرجع جديد'));
        await tester.pumpAndSettle();

        // Attempt to save empty
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('معرّف المرجع مطلوب'), findsOneWidget);
        expect(find.text('عنوان الكتاب أو المصدر مطلوب'), findsOneWidget);
        expect(find.text('اسم المؤلف أو المحقق مطلوب'), findsOneWidget);
        expect(repo.saveReferenceCalls, equals(0));

        final textFields = find.byType(TextFormField);
        // Enter invalid ID and invalid death year
        await tester.enterText(textFields.at(0), 'ref_02');
        await tester.enterText(textFields.at(2), 'البداية والنهاية');
        await tester.enterText(textFields.at(3), 'ابن كثير');
        await tester.enterText(textFields.at(4), '774 هـ');
        await tester.enterText(
          textFields.at(5),
          'abc',
        ); // non-numeric deathYearAH
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('سنة صحيحة (٠+)'), findsOneWidget);
        expect(repo.saveReferenceCalls, equals(0));

        // Correct deathYearAH
        await tester.enterText(textFields.at(5), '774');
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(repo.saveReferenceCalls, equals(1));
        expect(repo.savedReferences.first.id, equals('ref_02'));
        expect(repo.savedReferences.first.title, equals('البداية والنهاية'));
        expect(repo.savedReferences.first.author, equals('ابن كثير'));
        expect(repo.savedReferences.first.deathYearAH, equals(774));
      },
    );
  });

  group('VAL-ADM-02: Timeline Form Validation', () {
    testWidgets(
      'Empty or invalid Timeline fields show errors and block submission',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(_wrap(const TimelineSection(), repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إضافة محطة جديدة'));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        // Clear yearCE, badge, tag to verify their empty validators
        await tester.enterText(textFields.at(2), ''); // yearCE
        await tester.enterText(textFields.at(4), ''); // badge
        await tester.enterText(textFields.at(5), ''); // tag

        // Attempt to save empty
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('معرّف المحطة مطلوب'), findsOneWidget);
        expect(find.text('سنة ميلادية صحيحة مطلوبة'), findsOneWidget);
        expect(find.text('نص الشارة مطلوب'), findsOneWidget);
        expect(find.text('وسم التاريخ مطلوب'), findsOneWidget);
        expect(find.text('عنوان المحطة مطلوب'), findsOneWidget);
        expect(find.text('شرح وتفصيل الحدث مطلوب'), findsOneWidget);
        expect(repo.saveTimelineCalls, equals(0));

        // Enter invalid yearCE and negative sortOrder
        await tester.enterText(textFields.at(0), 'event-02');
        await tester.enterText(textFields.at(1), '0'); // invalid sort
        await tester.enterText(
          textFields.at(2),
          'not-a-year',
        ); // invalid yearCE
        await tester.enterText(textFields.at(4), '٢ هـ');
        await tester.enterText(textFields.at(5), '0624');
        await tester.enterText(textFields.at(6), 'غزوة بدر الكبرى');
        await tester.enterText(
          textFields.at(7),
          'يوم الفرقان بين الحق والباطل',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('رقم (١+)'), findsOneWidget);
        expect(find.text('سنة ميلادية صحيحة مطلوبة'), findsOneWidget);
        expect(repo.saveTimelineCalls, equals(0));

        // Correct valid fields
        await tester.enterText(textFields.at(1), '2');
        await tester.enterText(textFields.at(2), '624');
        await tester.enterText(textFields.at(3), '2');
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(repo.saveTimelineCalls, equals(1));
        expect(repo.savedTimeline.first.id, equals('event-02'));
        expect(repo.savedTimeline.first.yearCE, equals(624));
        expect(repo.savedTimeline.first.title, equals('غزوة بدر الكبرى'));
      },
    );
  });

  group('VAL-ADM-02: Quote Form Validation', () {
    testWidgets(
      'Empty or invalid Quote fields show errors and block submission',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(_wrap(const QuotesSection(), repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إضافة شاهد جديد'));
        await tester.pumpAndSettle();

        // Attempt to save empty
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('معرّف الشاهد مطلوب'), findsOneWidget);
        expect(
          find.text('نص الشاهد مطلوب ولا يمكن أن يكون فارغاً'),
          findsOneWidget,
        );
        expect(find.text('المصدر أو التخريج مطلوب'), findsOneWidget);
        expect(repo.saveQuoteCalls, equals(0));

        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), 'quote-02');
        await tester.enterText(textFields.at(1), 'المرء مع من أحب');
        await tester.enterText(textFields.at(2), 'صحيح البخاري ومسلم');
        await tester.enterText(textFields.at(3), '2');
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(repo.saveQuoteCalls, equals(1));
        expect(repo.savedQuotes.first.id, equals('quote-02'));
        expect(repo.savedQuotes.first.text, equals('المرء مع من أحب'));
        expect(repo.savedQuotes.first.source, equals('صحيح البخاري ومسلم'));
      },
    );
  });

  group('VAL-ADM-02: Wisdom Form Validation', () {
    testWidgets(
      'Empty or invalid Wisdom fields show errors and block submission',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(_wrap(const WisdomSection(), repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إضافة درس جديد'));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        // Clear default badge '١' to test empty badge validation
        await tester.enterText(textFields.at(1), '');

        // Attempt to save empty
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(find.text('معرّف الدرس مطلوب'), findsOneWidget);
        expect(find.text('شارة الترقيم مطلوبة'), findsOneWidget);
        expect(find.text('عنوان الدرس مطلوب'), findsOneWidget);
        expect(find.text('نص التأمل والدرس مطلوب'), findsOneWidget);
        expect(repo.saveWisdomCalls, equals(0));

        await tester.enterText(textFields.at(0), 'wisdom-02');
        await tester.enterText(textFields.at(1), '٢');
        await tester.enterText(textFields.at(2), 'الإيثار والتكافل');
        await tester.enterText(
          textFields.at(3),
          'ويؤثرون على أنفسهم ولو كان بهم خصاصة',
        );
        await tester.enterText(textFields.at(4), '2');
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(repo.saveWisdomCalls, equals(1));
        expect(repo.savedWisdom.first.id, equals('wisdom-02'));
        expect(repo.savedWisdom.first.numberBadge, equals('٢'));
        expect(repo.savedWisdom.first.title, equals('الإيثار والتكافل'));
      },
    );
  });

  group('VAL-ADM-02: Dialog Behavior & Data Preservation', () {
    testWidgets(
      'Invalid submission keeps entered values intact and repeated clicks do not call repo',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(_wrap(const CategoriesSection(), repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إضافة تصنيف جديد'));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), 'valid_id');
        await tester.enterText(textFields.at(1), '   '); // whitespace only
        await tester.enterText(textFields.at(2), 'وصف تجريبي لم يمس');

        // Click save repeatedly
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        // Errors remain visible
        expect(find.text('اسم التصنيف باللغة العربية مطلوب'), findsOneWidget);
        // Zero repo calls
        expect(repo.saveCategoryCalls, equals(0));

        // Entered values remain intact
        expect(find.text('valid_id'), findsOneWidget);
        expect(find.text('وصف تجريبي لم يمس'), findsOneWidget);

        // Now fix whitespace and save
        await tester.enterText(textFields.at(1), 'تصنيف سليم');
        await tester.tap(find.widgetWithText(ElevatedButton, 'حفظ'));
        await tester.pumpAndSettle();

        expect(repo.saveCategoryCalls, equals(1));
        expect(repo.savedCategories.first.id, equals('valid_id'));
        expect(repo.savedCategories.first.nameAr, equals('تصنيف سليم'));
        expect(
          repo.savedCategories.first.descriptionAr,
          equals('وصف تجريبي لم يمس'),
        );
      },
    );
  });
}
