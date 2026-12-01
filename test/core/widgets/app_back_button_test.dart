import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/core/widgets/app_back_button.dart';

void main() {
  group('AppBackButton Tests', () {
    testWidgets('AppBackButton enforces >= 48x48 minimum touch target', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(56),
              child: AppBackButton(),
            ),
          ),
        ),
      );

      final buttonFinder = find.byType(AppBackButton);
      expect(buttonFinder, findsOneWidget);

      final size = tester.getSize(buttonFinder);
      expect(size.width, greaterThanOrEqualTo(48.0));
      expect(size.height, greaterThanOrEqualTo(48.0));
    });

    testWidgets('AppBackButton has accessible semantic label and tooltip', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(56),
              child: AppBackButton(tooltip: 'العودة للرئيسية'),
            ),
          ),
        ),
      );

      expect(find.byTooltip('العودة للرئيسية'), findsOneWidget);
      final semantics = tester.getSemantics(find.byType(AppBackButton));
      expect(semantics.label, contains('العودة للرئيسية'));
    });

    testWidgets('AppBackButton renders semantic directional arrow for RTL and LTR', (tester) async {
      // 1. In RTL (Arabic), back arrow renders Icons.arrow_back which Flutter mirrors automatically
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: AppBackButton(),
            ),
          ),
        ),
      );

      final rtlIconFinder = find.byType(Icon);
      expect(rtlIconFinder, findsOneWidget);
      final rtlIcon = tester.widget<Icon>(rtlIconFinder);
      expect(rtlIcon.icon, Icons.arrow_back);
      expect(rtlIcon.icon!.matchTextDirection, isTrue);

      // 2. In LTR, back arrow renders Icons.arrow_back
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.ltr,
            child: Scaffold(
              body: AppBackButton(),
            ),
          ),
        ),
      );

      final ltrIcon = tester.widget<Icon>(rtlIconFinder);
      expect(ltrIcon.icon, Icons.arrow_back);
      expect(ltrIcon.icon!.matchTextDirection, isTrue);
    });

    testWidgets('AppBackButton navigates to fallbackRoute when cannot pop', (tester) async {
      final router = GoRouter(
        initialLocation: '/detail',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/detail',
            builder: (context, state) => const Scaffold(
              body: AppBackButton(fallbackRoute: '/'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsNothing);
      expect(find.byType(AppBackButton), findsOneWidget);

      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();

      // Because there was no history, it safely navigated to fallbackRoute '/'
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('AppBackButton pops history when route history exists', (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: ElevatedButton(
                onPressed: () => context.push('/detail'),
                child: const Text('Go to Detail'),
              ),
            ),
          ),
          GoRoute(
            path: '/detail',
            builder: (context, state) => const Scaffold(
              body: AppBackButton(fallbackRoute: '/fallback'),
            ),
          ),
          GoRoute(
            path: '/fallback',
            builder: (context, state) => const Scaffold(body: Text('Fallback')),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      // Tap to push detail screen onto history stack
      await tester.tap(find.text('Go to Detail'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBackButton), findsOneWidget);

      // Now tap AppBackButton: should pop back to '/'
      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();

      expect(find.text('Go to Detail'), findsOneWidget);
      expect(find.text('Fallback'), findsNothing);
    });

    testWidgets('AppBackButton invokes custom onPressed when provided', (tester) async {
      bool customPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppBackButton(
              onPressed: () {
                customPressed = true;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byType(AppBackButton));
      expect(customPressed, isTrue);
    });
  });
}
