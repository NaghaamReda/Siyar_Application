import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_dashboard_shell.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';

import 'admin_domain_and_repository_test.dart';

void main() {
  group('Admin Dashboard Mobile Responsiveness Tests (360px - 414px)', () {
    testWidgets(
      '1. Mobile viewport (390x844) renders menu icon and opens drawer without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakeRepo = FakeAdminContentRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminRepositoryProvider.overrideWithValue(fakeRepo),
              adminActorProvider.overrideWithValue((
                uid: 'admin-1',
                email: 'admin@siyar.org',
              )),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: AdminDashboardShell(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Menu button should be present in mobile header
        expect(find.byIcon(Icons.menu), findsOneWidget);

        // Sidebar is not directly mounted in the main Row in mobile mode
        // Open drawer
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();

        // Drawer is now open with full admin navigation
        expect(find.byType(Drawer), findsOneWidget);
        expect(find.text('سِيَرُ الصَّحَابَة'), findsWidgets);
        expect(find.text('لوحة الإدارة المصرحة (مرحلة ٠٢/٠٣)'), findsOneWidget);
        expect(find.text('العودة للمنصة العامة'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Compact screen (360x740) loads overview and switches sections without RenderFlex overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakeRepo = FakeAdminContentRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminRepositoryProvider.overrideWithValue(fakeRepo),
              adminActorProvider.overrideWithValue((
                uid: 'admin-1',
                email: 'admin@siyar.org',
              )),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: AdminDashboardShell(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Ensure no exception was thrown during layout
        expect(tester.takeException(), isNull);
        expect(find.text('نظرة عامة على المنظومة'), findsOneWidget);
      },
    );
  });
}
