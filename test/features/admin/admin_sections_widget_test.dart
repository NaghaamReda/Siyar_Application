import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/admin/domain/audit_record.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/audit_log_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/categories_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/quotes_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/users_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/wisdom_section.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

import 'admin_domain_and_repository_test.dart';

void main() {
  group('Admin Sections Widget QA (Categories, Quotes, Wisdom, Users, Audit)', () {
    late FakeAdminContentRepository fakeRepo;

    setUp(() {
      fakeRepo = FakeAdminContentRepository();

      fakeRepo.categories['kholafa'] = const Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'أئمة الهدى',
        sortOrder: 1,
        storyCount: 4,
      );

      fakeRepo.quotes['quote-01'] = const Quote(
        id: 'quote-01',
        text: 'الصحابة كالنجوم بأيهم اقتديتم اهتديتم',
        source: 'شاهد من الأثر',
        sortOrder: 1,
      );

      fakeRepo.wisdom['wisdom-01'] = const WisdomArticle(
        id: 'wisdom-01',
        numberBadge: '١',
        title: 'الثبات على المبدأ',
        body: 'من أعظم الدروس المستفادة من الرعيل الأول.',
        sortOrder: 1,
      );

      fakeRepo.auditLogs.add(
        AuditRecord(
          id: 'log-01',
          timestamp: DateTime.utc(2026, 9, 20, 10, 0),
          actorUid: 'admin-123',
          actorEmail: 'admin@siyar.org',
          action: 'CREATE',
          entityType: 'story',
          entityId: 'abu-bakr',
        ),
      );
    });

    Widget createTestHarness(Widget child) {
      return ProviderScope(
        overrides: [
          adminRepositoryProvider.overrideWithValue(fakeRepo),
          adminActorProvider.overrideWithValue((
            uid: 'admin-test-uid',
            email: 'admin@siyar.org',
          )),
        ],
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: child),
          ),
        ),
      );
    }

    testWidgets(
      '1. CategoriesSection lists categories with action buttons and opens creation dialog',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestHarness(const CategoriesSection()));
        await tester.pumpAndSettle();

        expect(find.text('إدارة التصنيفات والطبقات'), findsOneWidget);
        expect(find.text('الخلفاء الراشدون'), findsOneWidget);
        expect(find.text('أئمة الهدى'), findsOneWidget);
        expect(find.text('إضافة تصنيف جديد'), findsOneWidget);

        // Open new category dialog
        await tester.tap(find.text('إضافة تصنيف جديد').first);
        await tester.pumpAndSettle();

        expect(find.text('المعرّف الكنسي للتصنيف (ID)'), findsOneWidget);
        expect(find.text('اسم التصنيف باللغة العربية'), findsOneWidget);

        // Dismiss dialog
        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('2. QuotesSection lists quotes and displays editor modal', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestHarness(const QuotesSection()));
      await tester.pumpAndSettle();

      expect(
        find.text('الشواهد والأقوال النبوية (Hero Carousel)'),
        findsOneWidget,
      );
      expect(
        find.text('« الصحابة كالنجوم بأيهم اقتديتم اهتديتم »'),
        findsOneWidget,
      );
      expect(find.text('المصدر: شاهد من الأثر'), findsOneWidget);
      expect(find.text('إضافة شاهد جديد'), findsOneWidget);

      // Open quote dialog
      await tester.tap(find.text('إضافة شاهد جديد').first);
      await tester.pumpAndSettle();

      expect(find.text('نص الحديث أو الآية الشريفة'), findsOneWidget);

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
    });

    testWidgets('3. WisdomSection lists lessons and shows add lesson dialog', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createTestHarness(const WisdomSection()));
      await tester.pumpAndSettle();

      expect(
        find.text('الدروس والعبر والتأملات (Wisdom Articles)'),
        findsOneWidget,
      );
      expect(find.text('الثبات على المبدأ'), findsOneWidget);
      expect(
        find.text('من أعظم الدروس المستفادة من الرعيل الأول.'),
        findsOneWidget,
      );
      expect(find.text('إضافة درس جديد'), findsOneWidget);

      await tester.tap(find.text('إضافة درس جديد').first);
      await tester.pumpAndSettle();

      expect(find.text('عنوان الدرس'), findsOneWidget);

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
    });

    testWidgets(
      '4. UsersSection performs account lookup and renders sanitized metadata',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestHarness(const UsersSection()));
        await tester.pumpAndSettle();

        expect(find.text('الاستعلام عن الحسابات والمستخدمين'), findsOneWidget);

        // Enter query
        final inputField = find.byType(TextField);
        await tester.enterText(inputField, 'admin@siyar.local');

        final searchBtn = find.text('استعلام');
        await tester.tap(searchBtn);
        await tester.pumpAndSettle();

        // Check displayed metadata
        expect(find.text('معرّف UID: uid-admin-123'), findsOneWidget);
        expect(find.text('المشرف العام'), findsOneWidget);
      },
    );

    testWidgets(
      '5. AuditLogSection displays immutable audit records and actor credentials',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestHarness(const AuditLogSection()));
        await tester.pumpAndSettle();

        expect(
          find.text('سجل الرقابة والعمليات الإدارية (Audit Trail)'),
          findsOneWidget,
        );
        expect(find.text('CREATE'), findsOneWidget);
        expect(find.text('admin@siyar.org'), findsOneWidget);
        expect(find.text('abu-bakr'), findsOneWidget);
        expect(find.text('story'), findsOneWidget);
      },
    );
  });
}
