import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/core/router/app_router.dart';
import 'package:siyar_al_sahaba/core/widgets/app_directional_icons.dart';
import 'package:siyar_al_sahaba/core/widgets/safe_back_scope.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_dashboard_shell.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_failure.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/main.dart';

import '../admin/admin_domain_and_repository_test.dart';

class Step11MockAuthRepository implements AuthRepository {
  AppUser? _user;
  final _streamController = StreamController<AppUser?>.broadcast();
  int anonymousSignInCalls = 0;

  Step11MockAuthRepository(this._user);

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
  Future<AppUser> signInAnonymously() async {
    anonymousSignInCalls++;
    final anonUser = AppUser(
      uid: 'anon-guest-123',
      isAnonymous: true,
      isAdmin: false,
      createdAt: DateTime.now(),
      lastSignInAt: DateTime.now(),
    );
    _user = anonUser;
    _streamController.add(anonUser);
    return anonUser;
  }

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
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('STEP 11 — P0-01: Admin Route & Custom Claims Access Path', () {
    testWidgets('Valid admin user is granted access to /admin', (tester) async {
      final adminUser = AppUser(
        uid: 'admin-uid-1',
        email: 'admin@siyar.test',
        isAdmin: true,
        isAnonymous: false,
        createdAt: DateTime(2025, 1, 1),
        lastSignInAt: DateTime.now(),
      );
      final fakeAuth = Step11MockAuthRepository(adminUser);
      final fakeContent = FakeAdminContentRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            adminRepositoryProvider.overrideWithValue(fakeContent),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                routerConfig: router,
                locale: const Locale('ar'),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      final router = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(appRouterProvider);

      router.go('/admin');
      await tester.pumpAndSettle();

      expect(find.byType(AdminDashboardShell), findsOneWidget);
      expect(find.text('سِيَرُ الصَّحَابَة'), findsOneWidget);
    });

    testWidgets('Non-admin user is rejected from /admin and redirected to root', (tester) async {
      final normalUser = AppUser(
        uid: 'user-uid-2',
        email: 'user@siyar.test',
        isAdmin: false,
        isAnonymous: false,
        createdAt: DateTime(2025, 1, 1),
        lastSignInAt: DateTime.now(),
      );
      final fakeAuth = Step11MockAuthRepository(normalUser);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                routerConfig: router,
                locale: const Locale('ar'),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      final router = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(appRouterProvider);

      router.go('/admin');
      await tester.pumpAndSettle();

      expect(find.byType(AdminDashboardShell), findsNothing);
      expect(router.state.matchedLocation, '/');
    });

    testWidgets('Unauthenticated user is redirected from /admin to login', (tester) async {
      final fakeAuth = Step11MockAuthRepository(null);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                routerConfig: router,
                locale: const Locale('ar'),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      final router = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(appRouterProvider);

      router.go('/admin');
      await tester.pumpAndSettle();

      expect(find.byType(AdminDashboardShell), findsNothing);
      expect(router.state.matchedLocation, '/auth/login');
    });
  });

  group('STEP 11 — P0-02: Google Sign-In Android Prerequisite Audit', () {
    test('google-services.json matches registered application ID', () {
      final configFile = File('android/app/google-services.json');
      expect(configFile.existsSync(), isTrue);

      final content = configFile.readAsStringSync();
      final json = jsonDecode(content) as Map<String, dynamic>;

      final client = (json['client'] as List).first as Map<String, dynamic>;
      final clientInfo = client['client_info'] as Map<String, dynamic>;
      final androidInfo = clientInfo['android_client_info'] as Map<String, dynamic>;

      expect(androidInfo['package_name'], 'com.siyar.alsahaba.siyar_al_sahaba');
      expect(json['project_info']['project_id'], 'siyar-sahaba');
    });

    test('Release keystore exists for Google Play signing verification', () {
      final keystoreFile = File('android/app/upload-keystore.jks');
      expect(keystoreFile.existsSync(), isTrue);
      expect(keystoreFile.lengthSync(), greaterThan(1000));
    });

    test('AuthFailure maps Google Sign-In cancellation and server failures cleanly', () {
      const cancelFailure = AuthCancelledFailure();
      expect(cancelFailure.toArabicMessage(), 'تم إلغاء عملية تسجيل الدخول.');

      const serverFailure = ServerAuthFailure();
      expect(serverFailure.toArabicMessage(), contains('حدث خطأ في خادم المصادقة'));
    });
  });

  group('STEP 11 — P0-03: System Back / Navigation Stack Audit', () {
    testWidgets('SafeBackScope intercepts system back and navigates to fallback route', (tester) async {
      final testRouter = GoRouter(
        initialLocation: '/story/abu-bakr',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Home Screen')),
          ),
          GoRoute(
            path: '/stories',
            builder: (context, state) => const Scaffold(body: Text('Stories Screen')),
          ),
          GoRoute(
            path: '/story/:id',
            builder: (context, state) => const SafeBackScope(
              fallbackRoute: '/stories',
              child: Scaffold(body: Text('Story Detail Screen')),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: testRouter,
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Story Detail Screen'), findsOneWidget);

      // Simulate Android hardware back button / pop route invocation
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Rather than exiting the app, SafeBackScope navigates to /stories!
      expect(find.text('Stories Screen'), findsOneWidget);
    });

    testWidgets('SafeBackScope pops normally when prior routes exist on stack', (tester) async {
      final testRouter = GoRouter(
        initialLocation: '/stories',
        routes: [
          GoRoute(
            path: '/stories',
            builder: (context, state) => Scaffold(
              body: ElevatedButton(
                onPressed: () => context.push('/story/umar'),
                child: const Text('Open Story'),
              ),
            ),
          ),
          GoRoute(
            path: '/story/:id',
            builder: (context, state) => const SafeBackScope(
              fallbackRoute: '/stories',
              child: Scaffold(body: Text('Umar Detail')),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: testRouter,
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Open Story'), findsOneWidget);

      // Push story onto stack
      await tester.tap(find.text('Open Story'));
      await tester.pumpAndSettle();
      expect(find.text('Umar Detail'), findsOneWidget);

      // Simulate Android hardware back
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Pops back to Stories screen
      expect(find.text('Open Story'), findsOneWidget);
    });
  });

  group('STEP 11 — P1-04: Guest & Anonymous User Session Persistence', () {
    test('ensureActiveUserSession automatically establishes anonymous session for guests', () async {
      final fakeAuth = Step11MockAuthRepository(null);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuth),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(authStateChangesProvider).asData?.value, isNull);

      final user = await ensureActiveUserSession(container);

      expect(user, isNotNull);
      expect(user!.isAnonymous, isTrue);
      expect(user.uid, 'anon-guest-123');
      expect(fakeAuth.anonymousSignInCalls, 1);
    });

    test('ensureActiveUserSession reuses existing authenticated user without creating duplicate session', () async {
      final existingUser = AppUser(
        uid: 'existing-uid-456',
        email: 'user@siyar.test',
        isAnonymous: false,
        isAdmin: false,
        createdAt: DateTime.now(),
        lastSignInAt: DateTime.now(),
      );
      final fakeAuth = Step11MockAuthRepository(existingUser);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuth),
        ],
      );
      addTearDown(container.dispose);

      final user = await ensureActiveUserSession(container);

      expect(user, isNotNull);
      expect(user!.uid, 'existing-uid-456');
      expect(fakeAuth.anonymousSignInCalls, 0);
    });
  });

  group('STEP 11 — P1-05: Login & Logout RTL Directionality', () {
    testWidgets('AppDirectionalIcons flips login and logout icons in RTL context', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (context) {
                final loginWidget = AppDirectionalIcons.login(context);
                final logoutWidget = AppDirectionalIcons.logout(context);

                expect(loginWidget, isA<Transform>());
                expect(logoutWidget, isA<Transform>());

                return Row(
                  children: [loginWidget, logoutWidget],
                );
              },
            ),
          ),
        ),
      );

      expect(find.byType(Transform), findsNWidgets(2));
    });

    testWidgets('AppDirectionalIcons leaves login and logout un-flipped in LTR context', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                final loginWidget = AppDirectionalIcons.login(context);
                final logoutWidget = AppDirectionalIcons.logout(context);

                expect(loginWidget, isA<Icon>());
                expect(logoutWidget, isA<Icon>());

                return Row(
                  children: [loginWidget, logoutWidget],
                );
              },
            ),
          ),
        ),
      );

      expect(find.byType(Transform), findsNothing);
      expect(find.byType(Icon), findsNWidgets(2));
    });

    testWidgets('SiyarAlSahabaApp root configures Arabic locale and supportedLocales', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(Step11MockAuthRepository(null)),
          ],
          child: const SiyarAlSahabaApp(),
        ),
      );

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.locale, const Locale('ar'));
      expect(materialApp.supportedLocales, contains(const Locale('ar')));
    });
  });
}
