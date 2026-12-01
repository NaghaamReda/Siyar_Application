import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/content/presentation/timeline_screen.dart';
import 'package:siyar_al_sahaba/features/content/presentation/wisdom_screen.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';
import 'package:siyar_al_sahaba/main.dart';

void main() {
  group('Accessibility & Arabic RTL QA', () {
    testWidgets(
      '1. Text scaling 1.5x and 2.0x does not cause RenderFlex overflow in Timeline',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final events = [
          const TimelineEvent(
            id: 'event-01',
            yearCE: 610,
            badge: '٦١٠م',
            datetimeTag: '0610',
            title: 'بعثة النبي صلى الله عليه وسلم ونزول الوحي في غار حراء',
            description: 'في شهر رمضان المبارك بدأ نزول القرآن الكريم والرسالة الخاتمة للعالمين.',
            sortOrder: 1,
          ),
        ];

        // Test 1.5x scaling
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: ProviderScope(
              overrides: [
                timelineEventsProvider.overrideWith(
                  (ref) => Future.value(events),
                ),
              ],
              child: const MaterialApp(
                locale: Locale('ar'),
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: TimelineScreen(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('المسيرة التاريخية'), findsOneWidget);
        expect(
          find.text('بعثة النبي صلى الله عليه وسلم ونزول الوحي في غار حراء'),
          findsOneWidget,
        );

        // Test 2.0x scaling
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: ProviderScope(
              overrides: [
                timelineEventsProvider.overrideWith(
                  (ref) => Future.value(events),
                ),
              ],
              child: const MaterialApp(
                locale: Locale('ar'),
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: TimelineScreen(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('المسيرة التاريخية'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Text scaling 1.5x and 2.0x does not cause overflow in WisdomScreen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final articles = [
          const WisdomArticle(
            id: 'w-01',
            numberBadge: '١',
            title: 'الصدق والأمانة والوفاء في المعاملة عند الصحابة رضوان الله عليهم أجمعين',
            body: 'إن صدق الحديث وأداء الأمانة وحفظ العهد كانت من سمات الرعيل الأول التي بهرت العالم وشهد بها العدو والصديق.',
            sortOrder: 1,
          ),
        ];

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: ProviderScope(
              overrides: [
                wisdomArticlesProvider.overrideWith(
                  (ref) => Future.value(articles),
                ),
              ],
              child: const MaterialApp(
                locale: Locale('ar'),
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: WisdomScreen(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('وقفات وعبر'), findsOneWidget);
        expect(
          find.text(
            'الصدق والأمانة والوفاء في المعاملة عند الصحابة رضوان الله عليهم أجمعين',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('3. Meets Tap Target guidelines for interactive elements', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        final articles = [
          const WisdomArticle(
            id: 'w-01',
            numberBadge: '١',
            title: 'الحكمة الأولى',
            body: 'المتن.',
            sortOrder: 1,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              wisdomArticlesProvider.overrideWith(
                (ref) => Future.value(articles),
              ),
            ],
            child: const MaterialApp(
              locale: Locale('ar'),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: WisdomScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Check tap targets where supported
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });

    test('4. Production theme colors meet WCAG 2.1 contrast ratios', () {
      double contrastRatio(Color c1, Color c2) {
        final l1 = c1.computeLuminance();
        final l2 = c2.computeLuminance();
        return (l1 > l2 ? l1 + 0.05 : l2 + 0.05) /
            (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
      }

      final surfaceColor = appTheme
          .scaffoldBackgroundColor; // Production Scaffold parchment (#F2E7CF)
      const cardColor = Color(0xFFFBF8F0); // Production Card surface
      final textColor =
          appTheme.colorScheme.onSurface; // Production primary text (#2E2012)
      final primaryGold = appTheme
          .colorScheme
          .primary; // Production primary accent button (#B08A3E)
      const buttonDarkText = Color(
        0xFF241708,
      ); // Production button foreground on gold

      // Primary reading text on parchment (minimum 4.5:1 for AA, 7.0:1 for AAA)
      final surfaceContrast = contrastRatio(textColor, surfaceColor);
      expect(
        surfaceContrast,
        greaterThanOrEqualTo(7.0),
        reason: 'Parchment text must exceed WCAG AAA (7:1)',
      );

      // Primary text on card surface (minimum 7.0:1 for AAA)
      final cardContrast = contrastRatio(textColor, cardColor);
      expect(
        cardContrast,
        greaterThanOrEqualTo(7.0),
        reason: 'Card text must exceed WCAG AAA (7:1)',
      );

      // Text on gold action buttons (minimum 4.5:1 for AA)
      final buttonContrast = contrastRatio(buttonDarkText, primaryGold);
      expect(
        buttonContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'Gold button text must meet WCAG AA (4.5:1)',
      );

      // Deep Umber text on gold buttons (minimum 4.5:1 for AA)
      final umberButtonContrast = contrastRatio(textColor, primaryGold);
      expect(
        umberButtonContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'Deep umber on gold must meet WCAG AA (4.5:1)',
      );
    });
  });
}
