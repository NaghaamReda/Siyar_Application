import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/main.dart';

/// Minimal mock of [AuthRepository] for widget smoke testing.
class MockAuthRepository implements AuthRepository {
  AppUser? _user;

  @override
  Stream<AppUser?> get authStateChanges => Stream.value(_user);

  @override
  AppUser? get currentUser => _user;

  @override
  Future<AppUser> signInAnonymously() async {
    _user = const AppUser(uid: 'guest_123', isAnonymous: true);
    return _user!;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _user = AppUser(uid: 'user_123', email: email, isAnonymous: false);
    return _user!;
  }

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _user = AppUser(
      uid: 'user_123',
      email: email,
      displayName: displayName,
      isAnonymous: false,
    );
    return _user!;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    _user = const AppUser(
      uid: 'google_123',
      email: 'user@gmail.com',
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
      uid: _user?.uid ?? 'guest_123',
      email: email,
      isAnonymous: false,
    );
    return _user!;
  }

  @override
  Future<AppUser> linkWithGoogle() async {
    _user = AppUser(
      uid: _user?.uid ?? 'guest_123',
      email: 'google@gmail.com',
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

void main() {
  testWidgets('Siyar Al-Sahaba root app smoke test with GoRouter', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepository()),
        ],
        child: const SiyarAlSahabaApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Arabic brand text renders on HomeScreen
    expect(find.textContaining('سِيَرُ الصَّحَابَة'), findsWidgets);
  });
}
