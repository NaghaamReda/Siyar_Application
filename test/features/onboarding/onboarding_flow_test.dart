import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/router/app_router.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/login_screen.dart';
import 'package:siyar_al_sahaba/features/onboarding/data/local_onboarding_repository.dart';
import 'package:siyar_al_sahaba/features/onboarding/domain/onboarding_repository.dart';
import 'package:siyar_al_sahaba/features/onboarding/presentation/onboarding_providers.dart';
import 'package:siyar_al_sahaba/features/onboarding/presentation/onboarding_screen.dart';

class MockTestAuthRepo implements AuthRepository {
  AppUser? _user;
  MockTestAuthRepo([this._user]);

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get authStateChanges => Stream.value(_user);

  @override
  Future<AppUser> signInAnonymously() async {
    _user = const AppUser(uid: 'guest-uid-123', isAnonymous: true);
    return _user!;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _user = AppUser(uid: 'user-email-123', email: email, isAnonymous: false);
    return _user!;
  }

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _user = AppUser(
      uid: 'user-new-123',
      email: email,
      displayName: displayName,
      isAnonymous: false,
    );
    return _user!;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    _user = const AppUser(
      uid: 'user-google-123',
      email: 'test@gmail.com',
      displayName: 'Google User',
      isAnonymous: false,
    );
    return _user!;
  }

  @override
  Future<AppUser> linkWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _user = AppUser(
      uid: _user?.uid ?? 'guest-uid-123',
      email: email,
      isAnonymous: false,
    );
    return _user!;
  }

  @override
  Future<AppUser> linkWithGoogle() async {
    _user = AppUser(
      uid: _user?.uid ?? 'guest-uid-123',
      email: 'google@test.com',
      isAnonymous: false,
    );
    return _user!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<AppUser?> refreshUser() async => _user;

  @override
  Future<void> deleteAccount() async {
    _user = null;
  }
}

class MemoryOnboardingRepo implements OnboardingRepository {
  bool completed;
  MemoryOnboardingRepo({this.completed = false});

  @override
  bool get hasCompletedOnboarding => completed;

  @override
  Future<void> completeOnboarding() async {
    completed = true;
  }

  @override
  Future<void> init() async {}

  @override
  Future<void> resetOnboarding() async {
    completed = false;
  }
}

Widget createTestOnboardingApp({
  required OnboardingRepository onboardingRepo,
  AuthRepository? authRepo,
}) {
  final effectiveAuthRepo = authRepo ?? MockTestAuthRepo();

  return ProviderScope(
    overrides: [
      onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
      authRepositoryProvider.overrideWithValue(effectiveAuthRepo),
      authStateChangesProvider.overrideWith(
        (ref) => effectiveAuthRepo.authStateChanges,
      ),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ar'),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    ),
  );
}

void main() {
  group('STEP 17: Onboarding & First-Launch Auth Entry Flow Tests', () {
    testWidgets('1. First launch (incomplete) loads OnboardingScreen at /onboarding', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: false);
      await tester.pumpWidget(
        createTestOnboardingApp(onboardingRepo: onboardingRepo),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('سِيَرُ الصَّحَابَة'), findsWidgets);
      expect(find.text('تعرّف على سِيَر الصحابة الأجلاء، واستلهم من مواقفهم الخالدة وتضحياتهم.'), findsOneWidget);
      expect(find.textContaining('127'), findsNothing);
      expect(find.textContaining('١٢٧'), findsNothing);
      expect(find.text('تخطي'), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);
    });

    testWidgets('2. Next advances through slides correctly', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: false);
      await tester.pumpWidget(
        createTestOnboardingApp(onboardingRepo: onboardingRepo),
      );
      await tester.pumpAndSettle();

      // Slide 1
      expect(find.text('سِيَرُ الصَّحَابَة'), findsWidgets);

      // Tap Next to Slide 2
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();

      expect(find.text('تبويب دقيق واستكشاف شامل'), findsOneWidget);

      // Tap Next to Slide 3
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();

      expect(find.text('تعلم الأطفال ومسابقات تفاعلية'), findsOneWidget);
      expect(find.text('ابدأ الآن'), findsOneWidget);
    });

    testWidgets('3. Back button on slides navigates backward', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: false);
      await tester.pumpWidget(
        createTestOnboardingApp(onboardingRepo: onboardingRepo),
      );
      await tester.pumpAndSettle();

      // Advance to slide 2
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('تبويب دقيق واستكشاف شامل'), findsOneWidget);

      // Advance to slide 3
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('تعلم الأطفال ومسابقات تفاعلية'), findsOneWidget);

      // Tap Previous button
      await tester.tap(find.text('السابق'));
      await tester.pumpAndSettle();
      expect(find.text('تبويب دقيق واستكشاف شامل'), findsOneWidget);
    });

    testWidgets('4. Skip marks onboarding complete and navigates to Auth Entry (/auth/login)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: false);
      await tester.pumpWidget(
        createTestOnboardingApp(onboardingRepo: onboardingRepo),
      );
      await tester.pumpAndSettle();

      expect(onboardingRepo.hasCompletedOnboarding, isFalse);

      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      expect(onboardingRepo.hasCompletedOnboarding, isTrue);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('تسجيل الدخول'), findsWidgets);
      expect(find.text('المتابعة كزائر (بدون حساب)'), findsOneWidget);
    });

    testWidgets('5. Get Started on final slide marks complete and navigates to /auth/login', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: false);
      await tester.pumpWidget(
        createTestOnboardingApp(onboardingRepo: onboardingRepo),
      );
      await tester.pumpAndSettle();

      // Advance to slide 3
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();

      // Tap Get Started
      await tester.tap(find.text('ابدأ الآن'));
      await tester.pumpAndSettle();

      expect(onboardingRepo.hasCompletedOnboarding, isTrue);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('6. Completed onboarding is not shown on subsequent launch', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: true);
      final authRepo = MockTestAuthRepo(
        const AppUser(uid: 'returning-user-1', isAnonymous: true),
      );

      await tester.pumpWidget(
        createTestOnboardingApp(
          onboardingRepo: onboardingRepo,
          authRepo: authRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should land on Home ('/') and not OnboardingScreen
      expect(find.byType(OnboardingScreen), findsNothing);
    });

    testWidgets('7. Guest login from Auth Entry creates session and opens Home', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: true);
      final authRepo = MockTestAuthRepo(null); // Unauthenticated at start

      await tester.pumpWidget(
        createTestOnboardingApp(
          onboardingRepo: onboardingRepo,
          authRepo: authRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should be at Auth Entry (/auth/login)
      expect(find.byType(LoginScreen), findsOneWidget);

      final guestFinder = find.text('المتابعة كزائر (بدون حساب)');
      await tester.ensureVisible(guestFinder);
      await tester.tap(guestFinder);
      await tester.pumpAndSettle();

      // User session established and navigated to Home
      expect(authRepo.currentUser, isNotNull);
      expect(authRepo.currentUser!.isAnonymous, isTrue);
      expect(authRepo.currentUser!.uid, equals('guest-uid-123'));
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('8. System back on first onboarding slide does not crash or navigate away', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final onboardingRepo = MemoryOnboardingRepo(completed: false);
      await tester.pumpWidget(
        createTestOnboardingApp(onboardingRepo: onboardingRepo),
      );
      await tester.pumpAndSettle();

      // PopScope should intercept
      final popScope = tester.widget<PopScope<dynamic>>(
        find.byWidgetPredicate((w) => w is PopScope),
      );
      expect(popScope.canPop, isFalse);
    });

    test('9. LocalOnboardingRepository filesystem persistence roundtrip test', () async {
      final tempDir = await Directory.systemTemp.createTemp('onboarding_test_');
      final tempFile = File('${tempDir.path}/onboarding_state.json');

      try {
        final repo1 = LocalOnboardingRepository(
          defaultCompleted: false,
          storageFile: tempFile,
        );
        expect(repo1.hasCompletedOnboarding, isFalse);
        await repo1.init();
        expect(repo1.hasCompletedOnboarding, isFalse);

        await repo1.completeOnboarding();
        expect(repo1.hasCompletedOnboarding, isTrue);
        expect(await tempFile.exists(), isTrue);

        // Simulate app restart by instantiating repo2 with the same file
        final repo2 = LocalOnboardingRepository(
          defaultCompleted: false,
          storageFile: tempFile,
        );
        expect(repo2.hasCompletedOnboarding, isFalse);
        await repo2.init();
        expect(repo2.hasCompletedOnboarding, isTrue); // Persisted!
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}
