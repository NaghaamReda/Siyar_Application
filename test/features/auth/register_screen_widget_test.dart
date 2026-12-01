import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_failure.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/register_screen.dart';

class FakeRegisterAuthRepository implements AuthRepository {
  AppUser? _currentUser;
  final _controller = StreamController<AppUser?>.broadcast();
  bool shouldFailWithEmailInUse = false;
  Completer<AppUser>? pendingRegister;
  String? lastRegisteredName;

  @override
  Stream<AppUser?> get authStateChanges => _controller.stream;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Future<AppUser> signInAnonymously() async => throw UnimplementedError();

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    lastRegisteredName = displayName;
    if (pendingRegister != null) {
      return pendingRegister!.future;
    }
    if (shouldFailWithEmailInUse || email == 'existing@siyar.org') {
      throw const EmailAlreadyInUseFailure();
    }
    _currentUser = AppUser(
      uid: 'user-new',
      email: email,
      displayName: displayName,
      isAnonymous: false,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> signInWithGoogle() async => throw UnimplementedError();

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

Widget createTestRegisterWidget({
  required FakeRegisterAuthRepository authRepo,
  GoRouter? router,
}) {
  final testRouter =
      router ??
      GoRouter(
        initialLocation: '/auth/register',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) =>
                const Scaffold(body: Text('Home Target')),
          ),
          GoRoute(
            path: '/auth/register',
            builder: (context, state) => const Directionality(
              textDirection: TextDirection.rtl,
              child: RegisterScreen(),
            ),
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
  group('RegisterScreen Widget Tests (Phase 12)', () {
    testWidgets('1. Initial rendering with Arabic labels and inputs', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeRegisterAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(createTestRegisterWidget(authRepo: repo));
      await tester.pumpAndSettle();

      expect(find.text('إنشاء حساب جديد'), findsOneWidget);
      expect(find.text('الاسم أو اللقب (اختياري)'), findsOneWidget);
      expect(find.text('البريد الإلكتروني'), findsOneWidget);
      expect(find.text('كلمة المرور'), findsOneWidget);
      expect(find.text('تأكيد كلمة المرور'), findsOneWidget);
      expect(find.text('إنشاء الحساب'), findsOneWidget);
      expect(find.text('لديك حساب بالفعل؟'), findsOneWidget);
      expect(find.text('تسجيل الدخول'), findsOneWidget);
    });

    testWidgets('2. Validation on empty submit and password mismatch', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeRegisterAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(createTestRegisterWidget(authRepo: repo));
      await tester.pumpAndSettle();

      // Submit empty
      final submitButton = find.widgetWithText(ElevatedButton, 'إنشاء الحساب');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('يرجى إدخال البريد الإلكتروني'), findsOneWidget);
      expect(find.text('يجب أن لا تقل كلمة المرور عن ٦ أحرف'), findsOneWidget);

      // Fill mismatched passwords
      await tester.enterText(
        find.widgetWithText(TextFormField, 'البريد الإلكتروني'),
        'user@siyar.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'كلمة المرور'),
        'pass123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'تأكيد كلمة المرور'),
        'pass456',
      );
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    });

    testWidgets('3. Duplicate email error banner is displayed', (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeRegisterAuthRepository();
      repo.shouldFailWithEmailInUse = true;
      addTearDown(repo.dispose);

      await tester.pumpWidget(createTestRegisterWidget(authRepo: repo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'البريد الإلكتروني'),
        'existing@siyar.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'كلمة المرور'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'تأكيد كلمة المرور'),
        'password123',
      );

      final submitButton = find.widgetWithText(ElevatedButton, 'إنشاء الحساب');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(
        find.text(const EmailAlreadyInUseFailure().toArabicMessage()),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('4. Successful registration navigates to Home Target', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeRegisterAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(createTestRegisterWidget(authRepo: repo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'الاسم أو اللقب (اختياري)'),
        'عمر بن الخطاب',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'البريد الإلكتروني'),
        'umar@siyar.org',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'كلمة المرور'),
        'strongpass123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'تأكيد كلمة المرور'),
        'strongpass123',
      );

      final submitButton = find.widgetWithText(ElevatedButton, 'إنشاء الحساب');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(repo.lastRegisteredName, equals('عمر بن الخطاب'));
      expect(repo.currentUser?.email, equals('umar@siyar.org'));
      expect(find.text('Home Target'), findsOneWidget);
    });
  });
}
