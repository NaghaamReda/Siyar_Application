import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/router/app_router.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_failure.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';

class MockRoutingAuthRepository implements AuthRepository {
  AppUser? _user;
  final _streamController = StreamController<AppUser?>.broadcast();

  MockRoutingAuthRepository(this._user) {
    _streamController.add(_user);
  }

  void setUser(AppUser? user) {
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
  group('Routing & Access Control Verification', () {
    testWidgets(
      '1. Guest / anonymous user can access home screen and sees guest experience',
      (tester) async {
        final repo = MockRoutingAuthRepository(
          const AppUser(uid: 'guest_user_999', isAnonymous: true),
        );
        addTearDown(repo.dispose);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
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

        expect(find.text('حساب زائر'), findsOneWidget);
        expect(find.text('ترقية الحساب وحفظ التقدم الدائم'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Permanent user can access home screen and sees permanent identity',
      (tester) async {
        final repo = MockRoutingAuthRepository(
          const AppUser(
            uid: 'perm_user_111',
            email: 'user@siyar.org',
            displayName: 'قارئ السيرة',
            isAnonymous: false,
          ),
        );
        addTearDown(repo.dispose);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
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

        expect(find.text('قارئ السيرة'), findsOneWidget);
        expect(find.text('user@siyar.org'), findsOneWidget);
        expect(find.text('حساب زائر'), findsNothing);
      },
    );

    testWidgets(
      '3. Unauthenticated or non-admin user is blocked from /admin by route guard',
      (tester) async {
        final repo = MockRoutingAuthRepository(
          const AppUser(
            uid: 'regular_user_222',
            email: 'regular@siyar.org',
            isAnonymous: false,
            isAdmin: false, // NOT an admin!
          ),
        );
        addTearDown(repo.dispose);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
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

        // Attempt to navigate directly to /admin
        router.go('/admin');
        await tester.pumpAndSettle();

        // Guard should redirect back to /
        expect(find.text('لوحة الإدارة المصرحة (مرحلة ٠٢/٠٣)'), findsNothing);
        expect(
          find.text('سِيَرُ الصَّحَابَة'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '4. Verified Admin (isAdmin=true via custom claims) can access /admin',
      (tester) async {
        final repo = MockRoutingAuthRepository(
          const AppUser(
            uid: 'admin_user_001',
            email: 'admin@siyar.org',
            isAnonymous: false,
            isAdmin: true, // Verified by server-side custom claims
          ),
        );
        addTearDown(repo.dispose);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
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

        // Admin navigates to /admin
        router.go('/admin');
        await tester.pumpAndSettle();

        expect(find.text('لوحة الإدارة المصرحة (مرحلة ٠٢/٠٣)'), findsOneWidget);
      },
    );
  });

  group('Authentication Security & Sanitization Verification', () {
    test('Auth error messages must be sanitized and in Arabic without leaking raw server details', () {
      const invalidCreds = InvalidCredentialsFailure(
        'internal auth code: firebase error 99',
      );
      expect(
        invalidCreds.toArabicMessage(),
        'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
      );

      const emailInUse = EmailAlreadyInUseFailure(
        'detailed backend stack trace',
      );
      expect(
        emailInUse.toArabicMessage(),
        'البريد الإلكتروني مستخدم بالفعل في حساب آخر.',
      );

      const credentialConflict = CredentialAlreadyLinkedFailure(
        'provider_already_linked code',
      );
      expect(
        credentialConflict.toArabicMessage(),
        'بيانات تسجيل الدخول هذه مرتبطة بالفعل بحساب آخر. يرجى تسجيل الدخول مباشرة لحسابك القديم أو استخدام حساب مختلف لترقية هذا الحساب الضيف.',
      );

      const weakPassword = WeakPasswordFailure();
      expect(
        weakPassword.toArabicMessage(),
        'كلمة المرور ضعيفة جدًا؛ يرجى اختيار كلمة مرور أطول وأقوى.',
      );

      const networkFailure = AuthNetworkFailure('tcp socket timeout');
      expect(
        networkFailure.toArabicMessage(),
        'تعذر الاتصال بالشبكة؛ يرجى التحقق من اتصالك بالإنترنت والمحاولة مجددًا.',
      );
    });

    test('AppUser equality and immutability preserves state without leaking passwords', () {
      const user = AppUser(
        uid: 'secure_uid_123',
        email: 'test@secure.org',
        isAnonymous: false,
        isAdmin: false,
      );

      // AppUser has no password field anywhere in its definition
      expect(user.uid, 'secure_uid_123');
      expect(user.email, 'test@secure.org');
      expect(user.isAnonymous, false);
      expect(user.isAdmin, false);

      final upgraded = user.copyWith(isAdmin: true);
      expect(upgraded.isAdmin, true);
      expect(upgraded.uid, user.uid); // UID unchanged
    });
  });
}
