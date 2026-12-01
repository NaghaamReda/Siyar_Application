import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/story_editor_screen.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/widgets/historical_prose_warning_dialog.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

import 'admin_domain_and_repository_test.dart';

void main() {
  group('StoryEditorScreen Widget QA (Form, Required Fields, Historical Warning, Save)', () {
    late FakeAdminContentRepository fakeRepo;

    final initialMigratedStory = Story(
      id: 'abu-bakr',
      legacyId: 'abu-bakr',
      name: 'أبو بكر الصديق',
      normalizedName: 'ابو بكر الصديق',
      searchKeywords: const ['ابو', 'بكر'],
      laqab: 'الصِّدِّيق',
      medallion: 'أ',
      teaser: 'أول الخلفاء الراشدين.',
      categoryIds: const ['kholafa'],
      summary: 'سيرة الصديق رضي الله عنه.',
      sections: const [
        StorySection(
          title: 'إسلامه المبارك',
          body: 'المتن التاريخي المحفوظ الأصلي.',
        ),
      ],
      citations: const [StoryCitation(rawText: 'سير أعلام النبلاء للذهبي')],
      sortOrder: 1,
      isPublished: true,
      version: 1,
    );

    setUp(() {
      fakeRepo = FakeAdminContentRepository();
      fakeRepo.categories['kholafa'] = const Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'أئمة الهدى',
        sortOrder: 1,
        storyCount: 1,
      );
      fakeRepo.stories['abu-bakr'] = initialMigratedStory;
    });

    Widget createWidgetUnderTest({Story? story, required VoidCallback onBack}) {
      return ProviderScope(
        overrides: [
          adminRepositoryProvider.overrideWithValue(fakeRepo),
          adminActorProvider.overrideWithValue((
            uid: 'admin-tester-uid',
            email: 'admin@siyar.org',
          )),
        ],
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: StoryEditorScreen(initialStory: story, onBack: onBack),
            ),
          ),
        ),
      );
    }

    testWidgets(
      '1. Renders editor form with existing story metadata and disabled canonical ID',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          createWidgetUnderTest(story: initialMigratedStory, onBack: () {}),
        );
        await tester.pumpAndSettle();

        expect(find.text('تعديل سيرة: أبو بكر الصديق'), findsOneWidget);
        expect(
          find.text(
            'المعرّف الكنسي (abu-bakr) والمعرّف المرجعي (abu-bakr) ثابتان غير قابلين للتغيير لحماية الروابط وتاريخ الترحيل.',
          ),
          findsOneWidget,
        );
        expect(find.text('البيانات التوثيقية والتعريفية'), findsOneWidget);
        expect(find.text('أبو بكر الصديق'), findsWidgets);
        expect(find.text('الصِّدِّيق'), findsOneWidget);
        expect(find.text('حفظ التغييرات'), findsOneWidget);
      },
    );

    testWidgets('2. New story form enforces required fields validation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        createWidgetUnderTest(story: null, onBack: () {}),
      );
      await tester.pumpAndSettle();

      expect(find.text('إضافة سيرة صحابي جديد'), findsOneWidget);

      // Attempt save with empty form
      final saveBtn = find.widgetWithText(ElevatedButton, 'حفظ التغييرات');
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('المعرّف الكنسي مطلوب'), findsOneWidget);
      expect(find.text('اسم الصحابي مطلوب'), findsOneWidget);
    });

    testWidgets(
      '3. Modifying historical prose triggers HistoricalProseWarningDialog',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        bool onBackCalled = false;
        await tester.pumpWidget(
          createWidgetUnderTest(
            story: initialMigratedStory,
            onBack: () {
              onBackCalled = true;
            },
          ),
        );
        await tester.pumpAndSettle();

        // Add a new section to modify historical prose list
        final addSectionBtn = find.text('إضافة قسم جديد');
        await tester.scrollUntilVisible(
          addSectionBtn,
          500,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(addSectionBtn);
        await tester.pumpAndSettle();

        final saveBtn = find.widgetWithText(ElevatedButton, 'حفظ التغييرات');
        await tester.scrollUntilVisible(
          saveBtn,
          -500,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        // Warning dialog should appear
        expect(find.byType(HistoricalProseWarningDialog), findsOneWidget);
        expect(
          find.text('تنبيه: تعديل النصوص التاريخية المهاجرة'),
          findsOneWidget,
        );
        expect(find.text('إلغاء التعديل'), findsOneWidget);

        // Cancel edit
        await tester.tap(find.text('إلغاء التعديل'));
        await tester.pumpAndSettle();

        expect(find.byType(HistoricalProseWarningDialog), findsNothing);
        expect(onBackCalled, isFalse);
      },
    );

    testWidgets(
      '4. Confirming historical prose edit saves story and executes onBack',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        bool onBackCalled = false;
        await tester.pumpWidget(
          createWidgetUnderTest(
            story: initialMigratedStory,
            onBack: () {
              onBackCalled = true;
            },
          ),
        );
        await tester.pumpAndSettle();

        // Add a new section to modify historical prose list
        final addSectionBtn = find.text('إضافة قسم جديد');
        await tester.scrollUntilVisible(
          addSectionBtn,
          500,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(addSectionBtn);
        await tester.pumpAndSettle();

        final saveBtn = find.widgetWithText(ElevatedButton, 'حفظ التغييرات');
        await tester.scrollUntilVisible(
          saveBtn,
          -500,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        // Confirm checkbox in dialog
        final checkboxFinder = find.byType(Checkbox);
        await tester.tap(checkboxFinder);
        await tester.pumpAndSettle();

        // Click proceed
        final proceedBtn = find.text('متابعة وحفظ التعديل');
        await tester.tap(proceedBtn);
        await tester.pumpAndSettle();

        expect(onBackCalled, isTrue);
      },
    );
  });
}
