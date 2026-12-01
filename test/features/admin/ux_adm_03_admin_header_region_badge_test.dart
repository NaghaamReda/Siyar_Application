import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/config/firebase_regions.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_dashboard_shell.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';

import 'admin_domain_and_repository_test.dart';

void main() {
  group('UX-ADM-03: Admin Header Region Badge Verification', () {
    test(
      '1. FirebaseRegions source of truth defines correct production regions',
      () {
        expect(FirebaseRegions.functionsRegion, equals('me-central1'));
        expect(FirebaseRegions.firestoreRegion, equals('me-central2'));
        expect(FirebaseRegions.storageRegion, equals('me-central1'));
      },
    );

    testWidgets(
      '2. AdminDashboardShell displays FirebaseRegions.functionsRegion on wide viewports',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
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

        // Must display the active functions/compute region from source of truth
        expect(find.text(FirebaseRegions.functionsRegion), findsOneWidget);
        expect(find.text('me-central1'), findsOneWidget);

        // Header region pill must have clarifying tooltip detailing both services
        expect(
          find.byTooltip(
            'منطقة الخدمات السحابية: الحوسبة (${FirebaseRegions.functionsRegion}) | البيانات (${FirebaseRegions.firestoreRegion})',
          ),
          findsOneWidget,
        );

        // Unrelated cloud regions must not be present
        expect(find.text('us-central1'), findsNothing);
        expect(find.text('europe-west1'), findsNothing);
      },
    );

    testWidgets(
      '3. Region badge is hidden on compact viewports to prevent overflow',
      (tester) async {
        // Width 780: Header content constraint is 780 - 260 = 520 (< 600, triggering isCompact)
        tester.view.physicalSize = const Size(780, 800);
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

        // In compact mode, the header hides the region pill
        expect(find.text(FirebaseRegions.functionsRegion), findsNothing);
      },
    );
  });
}
