import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_failure.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/login_screen.dart';

class FakeLoginAuthRepository implements AuthRepository {
  AppUser? _currentUser;
  final _controller = StreamController<AppUser?>.broadcast();
  bool shouldFailWithInvalidCreds = false;
  Completer<AppUser>? pendingLogin;

  @override
  Stream<AppUser?> get authStateChanges => _controller.stream;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Future<AppUser> signInAnonymously() async {
    _currentUser = const AppUser(uid: 'guest-123', isAnonymous: true);
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (pendingLogin != null) {
      return pendingLogin!.future;
    }
    if (shouldFailWithInvalidCreds || password == 'wrongpass') {
      throw const InvalidCredentialsFailure();
    }
    _currentUser = AppUser(uid: 'user-123', email: email, isAnonymous: false);
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async => throw UnimplementedError();

  @override
  Future<AppUser> signInWithGoogle() async {
    _currentUser = const AppUser(
      uid: 'google-123',
      email: 'user@gmail.com',
      isAnonymous: false,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> linkWithEmailAndPassword({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AppUser> linkWithGoogle() async => throw UnimplementedError();

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<AppUser?> refreshUser() async => _currentUser;

  @override
  Future<void> deleteAccount() async {
    _currentUser = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}

Widget createTestLoginWidget({
  required FakeLoginAuthRepository authRepo,
  GoRouter? router,
}) {
  final testRouter =
      router ??
      GoRouter(
        initialLocation: '/auth/login',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) =>
                const Scaffold(body: Text('Home Target')),
          ),
          GoRoute(
            path: '/auth/login',
            builder: (context, state) => const Directionality(
              textDirection: TextDirection.rtl,
              child: LoginScreen(),
            ),
          ),
          GoRoute(
            path: '/auth/register',
            builder: (context, state) =>
                const Scaffold(body: Text('Register Target')),
          ),
        ],
      );

  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
    child: MaterialApp.router(
      locale: const Locale('ar'),
      routerConfig: testRouter,
    ),
  );
}

void main() {
  group('LoginScreen Widget Tests (Phase 12)', () {
    testWidgets(
      '1. Initial rendering with Arabic labels, emblems, and inputs',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeLoginAuthRepository();
        addTearDown(repo.dispose);

        await tester.pumpWidget(createTestLoginWidget(authRepo: repo));
        await tester.pumpAndSettle();

        expect(find.text('۞'), findsOneWidget);
        expect(find.text('سِيَرُ الصَّحَابَة'), findsOneWidget);
        expect(find.text('تسجيل الدخول'), findsWidgets);
        expect(find.text('البريد الإلكتروني'), findsOneWidget);
        expect(find.text('كلمة المرور'), findsOneWidget);
        expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
        expect(find.text('المتابعة كزائر (بدون حساب)'), findsOneWidget);
        expect(find.text('ليس لديك حساب بعد؟'), findsOneWidget);
        expect(find.text('إنشاء حساب جديد'), findsOneWidget);
      },
    );

    testWidgets('2. Email and password validation on empty submission', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeLoginAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(createTestLoginWidget(authRepo: repo));
      await tester.pumpAndSettle();

      final submitButton = find.widgetWithText(ElevatedButton, 'تسجيل الدخول');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('يرجى إدخال البريد الإلكتروني'), findsOneWidget);
      expect(find.text('يرجى إدخال كلمة المرور'), findsOneWidget);
    });

    testWidgets('3. Invalid email format validation', (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeLoginAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(createTestLoginWidget(authRepo: repo));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
      await tester.enterText(find.byType(TextFormField).last, 'secret123');

      final submitButton = find.widgetWithText(ElevatedButton, 'تسجيل الدخول');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('صيغة البريد الإلكتروني غير صالحة'), findsOneWidget);
    });

    testWidgets(
      '4. Invalid credentials displays user-friendly Arabic error banner',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeLoginAuthRepository();
        repo.shouldFailWithInvalidCreds = true;
        addTearDown(repo.dispose);

        await tester.pumpWidget(createTestLoginWidget(authRepo: repo));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'valid@siyar.org',
        );
        await tester.enterText(find.byType(TextFormField).last, 'wrongpass');

        final submitButton = find.widgetWithText(
          ElevatedButton,
          'تسجيل الدخول',
        );
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        expect(
          find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
      },
    );

    testWidgets(
      '5. Loading state renders spinner and transitions to Home Target on success',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeLoginAuthRepository();
        repo.pendingLogin = Completer<AppUser>();
        addTearDown(repo.dispose);

        await tester.pumpWidget(createTestLoginWidget(authRepo: repo));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'valid@siyar.org',
        );
        await tester.enterText(find.byType(TextFormField).last, 'correctpass');

        final submitButton = find.widgetWithText(
          ElevatedButton,
          'تسجيل الدخول',
        );
        await tester.tap(submitButton);
        await tester.pump(); // Pump frame for in-flight request

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // Complete login
        repo.pendingLogin!.complete(
          const AppUser(
            uid: 'user-1',
            email: 'valid@siyar.org',
            isAnonymous: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home Target'), findsOneWidget);
      },
    );

    testWidgets(
      '6. Guest login button signs in anonymously and transitions to Home Target',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeLoginAuthRepository();
        addTearDown(repo.dispose);

        await tester.pumpWidget(createTestLoginWidget(authRepo: repo));
        await tester.pumpAndSettle();

        final guestButton = find.text('المتابعة كزائر (بدون حساب)');
        await tester.ensureVisible(guestButton);
        await tester.tap(guestButton);
        await tester.pumpAndSettle();

        expect(repo.currentUser?.isAnonymous, isTrue);
        expect(repo.currentUser?.uid, equals('guest-123'));
        expect(find.text('Home Target'), findsOneWidget);
      },
    );
  });
}
