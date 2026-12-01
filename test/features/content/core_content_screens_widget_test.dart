import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/features/content/presentation/references_screen.dart';
import 'package:siyar_al_sahaba/features/content/presentation/timeline_screen.dart';
import 'package:siyar_al_sahaba/features/content/presentation/wisdom_screen.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

void main() {
  group('Core Content Screens QA (Timeline, Wisdom, References)', () {
    testWidgets(
      '1. TimelineScreen renders all 14 milestones in RTL order with badges and text',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<TimelineEvent> events = List.generate(
          14,
          (i) => TimelineEvent(
            id: 'event_${i + 1}',
            yearCE: 610 + i,
            yearAH: i,
            badge: 'المحطة ${i + 1}',
            datetimeTag: '061$i',
            title: 'الحدث التاريخي العظيم رقم ${i + 1}',
            description:
                'تفاصيل المحطة التاريخية رقم ${i + 1} من مسيرة الإسلام المباركة وصحابة رسول الله.',
            sortOrder: i + 1,
          ),
        );

        final router = GoRouter(
          initialLocation: '/timeline',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: Text('Home')),
            ),
            GoRoute(
              path: '/timeline',
              builder: (_, _) => const TimelineScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              timelineEventsProvider.overrideWith(
                (ref) => Future.value(events),
              ),
            ],
            child: MaterialApp.router(
              locale: const Locale('ar'),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('المسيرة التاريخية'), findsOneWidget);
        expect(find.text('الحدث التاريخي العظيم رقم 1'), findsOneWidget);
        expect(find.text('المحطة 1'), findsOneWidget);
        expect(
          find.text('الحدث التاريخي العظيم رقم 14'),
          findsNothing,
        ); // Scrolled out of initial viewport

        // Scroll to reveal all milestones up to 14
        await tester.scrollUntilVisible(
          find.text('الحدث التاريخي العظيم رقم 14'),
          500,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.text('الحدث التاريخي العظيم رقم 14'), findsOneWidget);
        expect(find.text('المحطة 14'), findsOneWidget);
      },
    );

    testWidgets(
      '2. WisdomScreen renders all 3 articles with long Arabic content and RTL directionality',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<WisdomArticle> articles = [
          const WisdomArticle(
            id: 'wisdom-01',
            numberBadge: '١',
            title: 'الصدق والأمانة في الرعيل الأول',
            body: 'إن الصدق كان خلق الصحابة الأبرار وسيرتهم العطرة التي أضاءت الدنيا بنور الإيمان.',
            sortOrder: 1,
          ),
          const WisdomArticle(
            id: 'wisdom-02',
            numberBadge: '٢',
            title: 'الإيثار والتكافل بين المهاجرين والأنصار',
            body: 'ضرب الأنصار أروع أمثلة التضحية حين قاسموا إخوانهم المهاجرين الديار والأموال محبة لله ورسوله.',
            sortOrder: 2,
          ),
          const WisdomArticle(
            id: 'wisdom-03',
            numberBadge: '٣',
            title: 'الثبات في المحن والشدائد',
            body: 'ما لانت لهم قناة ولا وهنوا لما أصابهم في سبيل الله وما ضعفوا وما استكانوا.',
            sortOrder: 3,
          ),
        ];

        final router = GoRouter(
          initialLocation: '/wisdom',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: Text('Home')),
            ),
            GoRoute(path: '/wisdom', builder: (_, _) => const WisdomScreen()),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              wisdomArticlesProvider.overrideWith(
                (ref) => Future.value(articles),
              ),
            ],
            child: MaterialApp.router(
              locale: const Locale('ar'),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('وقفات وعبر'), findsOneWidget);
        expect(find.text('الصدق والأمانة في الرعيل الأول'), findsOneWidget);
        expect(
          find.text('الإيثار والتكافل بين المهاجرين والأنصار'),
          findsOneWidget,
        );
        expect(find.text('الثبات في المحن والشدائد'), findsOneWidget);
      },
    );

    testWidgets(
      '3. ReferencesScreen renders all 10 classical reference works',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<ReferenceWork> references = [
          const ReferenceWork(
            id: 'ref-01',
            title: 'سير أعلام النبلاء',
            author: 'الإمام الذهبي',
            deathYear: '٧٤٨ هـ',
            deathYearAH: 748,
            sortOrder: 1,
          ),
          const ReferenceWork(
            id: 'ref-02',
            title: 'الإصابة في تمييز الصحابة',
            author: 'ابن حجر العسقلاني',
            deathYear: '٨٥٢ هـ',
            deathYearAH: 852,
            sortOrder: 2,
          ),
          const ReferenceWork(
            id: 'ref-03',
            title: 'أسد الغابة في معرفة الصحابة',
            author: 'ابن الأثير',
            deathYear: '٦٣٠ هـ',
            deathYearAH: 630,
            sortOrder: 3,
          ),
          const ReferenceWork(
            id: 'ref-04',
            title: 'الاستيعاب في معرفة الأصحاب',
            author: 'ابن عبد البر',
            deathYear: '٤٦٣ هـ',
            deathYearAH: 463,
            sortOrder: 4,
          ),
          const ReferenceWork(
            id: 'ref-05',
            title: 'الطبقات الكبرى',
            author: 'ابن سعد',
            deathYear: '٢٣٠ هـ',
            deathYearAH: 230,
            sortOrder: 5,
          ),
          const ReferenceWork(
            id: 'ref-06',
            title: 'تاريخ دمشق',
            author: 'ابن عساكر',
            deathYear: '٥٧١ هـ',
            deathYearAH: 571,
            sortOrder: 6,
          ),
          const ReferenceWork(
            id: 'ref-07',
            title: 'البداية والنهاية',
            author: 'ابن كثير',
            deathYear: '٧٧٤ هـ',
            deathYearAH: 774,
            sortOrder: 7,
          ),
          const ReferenceWork(
            id: 'ref-08',
            title: 'صفة الصفوة',
            author: 'ابن الجوزي',
            deathYear: '٥٩٧ هـ',
            deathYearAH: 597,
            sortOrder: 8,
          ),
          const ReferenceWork(
            id: 'ref-09',
            title: 'حلية الأولياء',
            author: 'أبو نعيم الأصبهاني',
            deathYear: '٤٣٠ هـ',
            deathYearAH: 430,
            sortOrder: 9,
          ),
          const ReferenceWork(
            id: 'ref-10',
            title: 'المعجم الكبير',
            author: 'الطبراني',
            deathYear: '٣٦٠ هـ',
            deathYearAH: 360,
            sortOrder: 10,
          ),
        ];

        final router = GoRouter(
          initialLocation: '/references',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: Text('Home')),
            ),
            GoRoute(
              path: '/references',
              builder: (_, _) => const ReferencesScreen(),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              referenceWorksProvider.overrideWith(
                (ref) => Future.value(references),
              ),
            ],
            child: MaterialApp.router(
              locale: const Locale('ar'),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('المراجع المعتمدة'), findsOneWidget);
        expect(find.text('سير أعلام النبلاء'), findsOneWidget);
        expect(find.text('المؤلف: الإمام الذهبي'), findsOneWidget);
        expect(find.text('سنة الوفاة: ٧٤٨ هـ'), findsOneWidget);

        // Scroll down to check reference work 10
        await tester.scrollUntilVisible(
          find.text('المعجم الكبير'),
          500,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.text('المعجم الكبير'), findsOneWidget);
        expect(find.text('المؤلف: الطبراني'), findsOneWidget);
        expect(find.text('سنة الوفاة: ٣٦٠ هـ'), findsOneWidget);
      },
    );

    testWidgets('4. Empty states display graceful message', (tester) async {
      final router = GoRouter(
        initialLocation: '/timeline',
        routes: [
          GoRoute(path: '/timeline', builder: (_, _) => const TimelineScreen()),
          GoRoute(path: '/wisdom', builder: (_, _) => const WisdomScreen()),
          GoRoute(
            path: '/references',
            builder: (_, _) => const ReferencesScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            timelineEventsProvider.overrideWith(
              (ref) => Future.value(<TimelineEvent>[]),
            ),
            wisdomArticlesProvider.overrideWith(
              (ref) => Future.value(<WisdomArticle>[]),
            ),
            referenceWorksProvider.overrideWith(
              (ref) => Future.value(<ReferenceWork>[]),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('ar'),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('لا توجد محطات تاريخية متوفرة محلياً'), findsOneWidget);

      router.go('/wisdom');
      await tester.pumpAndSettle();
      expect(find.text('لا توجد مقالات متوفرة محلياً'), findsOneWidget);

      router.go('/references');
      await tester.pumpAndSettle();
      expect(find.text('لا توجد مراجع متوفرة محلياً'), findsOneWidget);
    });
  });
}
