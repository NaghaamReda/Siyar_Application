import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/core/router/app_router.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_dashboard_shell.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';

import 'admin_domain_and_repository_test.dart';

class RouterTestAuthRepository implements AuthRepository {
  AppUser? _user;
  final _streamController = StreamController<AppUser?>.broadcast();

  RouterTestAuthRepository(this._user);

  void updateUser(AppUser? user) {
    _user = user;
    _streamController.add(user);
  }

  @override
  Stream<AppUser?> get authStateChanges async* {
    yield _user;
    yield* _streamController.stream;
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Future<AppUser> signInAnonymously() async => _user!;

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async => _user!;

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async => _user!;

  @override
  Future<AppUser> signInWithGoogle() async => _user!;

  @override
  Future<AppUser> linkWithEmailAndPassword({
    required String email,
    required String password,
  }) async => _user!;

  @override
  Future<AppUser> linkWithGoogle() async => _user!;

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    _user = null;
    _streamController.add(null);
  }

  @override
  Future<AppUser?> refreshUser() async => _user;

  @override
  Future<void> deleteAccount() async {
    _user = null;
    _streamController.add(null);
  }

  void dispose() {
    _streamController.close();
  }
}

void main() {
  group('Phase 12: Production Admin Router & Security Boundary Tests', () {
    test('1. Production appRouterProvider declares /admin with AdminDashboardShell', () {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            RouterTestAuthRepository(null),
          ),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(appRouterProvider);
      final routes = router.configuration.routes;

      final adminRoute = routes.whereType<GoRoute>().firstWhere(
        (r) => r.path == '/admin',
        orElse: () => throw StateError(
          'Missing /admin route in production appRouterProvider',
        ),
      );

      expect(adminRoute.path, equals('/admin'));
      expect(adminRoute.name, equals('admin'));
    });

    testWidgets(
      '2. Unauthenticated user navigating to /admin redirects to /auth/login',
      (tester) async {
        final authRepo = RouterTestAuthRepository(null);
        addTearDown(authRepo.dispose);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to /admin
        router.go('/admin');
        await tester.pumpAndSettle();

        // Verified redirect to /auth/login
        expect(router.state.uri.path, equals('/auth/login'));
        expect(find.byType(AdminDashboardShell), findsNothing);
      },
    );

    testWidgets(
      '3. Guest user (anonymous) navigating to /admin redirects to /',
      (tester) async {
        final authRepo = RouterTestAuthRepository(
          const AppUser(uid: 'guest-1', isAnonymous: true, isAdmin: false),
        );
        addTearDown(authRepo.dispose);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        router.go('/admin');
        await tester.pumpAndSettle();

        // Verified redirect to /
        expect(router.state.uri.path, equals('/'));
        expect(find.byType(AdminDashboardShell), findsNothing);
      },
    );

    testWidgets(
      '4. Authenticated non-admin navigating to /admin redirects to /',
      (tester) async {
        final authRepo = RouterTestAuthRepository(
          const AppUser(
            uid: 'user-1',
            email: 'regular@siyar.org',
            isAnonymous: false,
            isAdmin: false,
          ),
        );
        addTearDown(authRepo.dispose);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        router.go('/admin');
        await tester.pumpAndSettle();

        expect(router.state.uri.path, equals('/'));
        expect(find.byType(AdminDashboardShell), findsNothing);
      },
    );

    testWidgets(
      '5. Verified admin navigating to /admin is granted access and mounts AdminDashboardShell',
      (tester) async {
        final authRepo = RouterTestAuthRepository(
          const AppUser(
            uid: 'admin-1',
            email: 'admin@siyar.org',
            isAnonymous: false,
            isAdmin: true,
          ),
        );
        addTearDown(authRepo.dispose);

        final fakeAdminRepo = FakeAdminContentRepository();

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            adminRepositoryProvider.overrideWithValue(fakeAdminRepo),
            adminActorProvider.overrideWithValue((
              uid: 'admin-1',
              email: 'admin@siyar.org',
            )),
          ],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        router.go('/admin');
        await tester.pumpAndSettle();

        expect(router.state.uri.path, equals('/admin'));
        expect(find.byType(AdminDashboardShell), findsOneWidget);
      },
    );

    testWidgets(
      '6. Stale admin claim / sign-out while on /admin redirects user out',
      (tester) async {
        final authRepo = RouterTestAuthRepository(
          const AppUser(
            uid: 'admin-1',
            email: 'admin@siyar.org',
            isAnonymous: false,
            isAdmin: true,
          ),
        );
        addTearDown(authRepo.dispose);

        final fakeAdminRepo = FakeAdminContentRepository();

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            adminRepositoryProvider.overrideWithValue(fakeAdminRepo),
            adminActorProvider.overrideWithValue((
              uid: 'admin-1',
              email: 'admin@siyar.org',
            )),
          ],
        );
        addTearDown(container.dispose);

        final router = container.read(appRouterProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        router.go('/admin');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, equals('/admin'));

        // Admin logs out or admin claim is revoked
        authRepo.updateUser(null);
        router.refresh();
        await tester.pumpAndSettle();

        // Guard immediately invalidates access and redirects to /auth/login
        expect(router.state.uri.path, equals('/auth/login'));
        expect(find.byType(AdminDashboardShell), findsNothing);
      },
    );

    testWidgets('7. AdminDashboardShell builds properly in RTL', (
      tester,
    ) async {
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
              email: 'admin@siyar.local',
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

      expect(find.text('سِيَرُ الصَّحَابَة'), findsWidgets);
      expect(find.text('لوحة الإدارة المصرحة (مرحلة ٠٢/٠٣)'), findsOneWidget);
      expect(find.text('نظرة عامة'), findsWidgets);
      expect(find.text('سِيَرُ الصحابة'), findsOneWidget);
      expect(find.text('التصنيفات والطبقات'), findsOneWidget);
    });
  });
}
