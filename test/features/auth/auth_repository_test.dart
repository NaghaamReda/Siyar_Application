import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_failure.dart';
import 'package:siyar_al_sahaba/features/auth/domain/auth_repository.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';

/// Test double simulating the core business logic of [AuthRepository],
/// validating account linking, UID preservation, and conflict rules.
class FakeAuthRepository implements AuthRepository {
  AppUser? _current;
  final _controller = StreamController<AppUser?>.broadcast();
  final Set<String> _registeredEmails = {'existing@test.com'};

  FakeAuthRepository([this._current]) {
    _controller.add(_current);
  }

  @override
  Stream<AppUser?> get authStateChanges => _controller.stream;

  @override
  AppUser? get currentUser => _current;

  @override
  Future<AppUser> signInAnonymously() async {
    _current = const AppUser(uid: 'guest_uid_12345', isAnonymous: true);
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (email == 'error@test.com' || password == 'wrong') {
      throw const InvalidCredentialsFailure();
    }
    _current = AppUser(
      uid: 'user_${email.hashCode}',
      email: email,
      isAnonymous: false,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (_registeredEmails.contains(email)) {
      throw const EmailAlreadyInUseFailure();
    }
    if (password.length < 6) {
      throw const WeakPasswordFailure();
    }
    _registeredEmails.add(email);
    _current = AppUser(
      uid: 'user_${email.hashCode}',
      email: email,
      displayName: displayName,
      isAnonymous: false,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    _current = const AppUser(
      uid: 'google_uid_98765',
      email: 'sahabi@gmail.com',
      displayName: 'باحث السيرة',
      isAnonymous: false,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AppUser> linkWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (_current == null) {
      throw const InvalidCredentialsFailure('No user to link.');
    }
    if (_registeredEmails.contains(email)) {
      // Conflict: Attempted to link an email that already owns an independent account
      throw const CredentialAlreadyLinkedFailure();
    }
    _registeredEmails.add(email);
    // Preserves the existing guest UID!
    _current = _current!.copyWith(email: email, isAnonymous: false);
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AppUser> linkWithGoogle() async {
    if (_current == null) {
      throw const InvalidCredentialsFailure('No user to link.');
    }
    // Preserves the existing guest UID!
    _current = _current!.copyWith(
      email: 'linked_google@gmail.com',
      displayName: 'المستخدم المرقى',
      isAnonymous: false,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (!email.contains('@')) {
      throw const InvalidCredentialsFailure();
    }
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  @override
  Future<AppUser?> refreshUser() async => _current;

  @override
  Future<void> deleteAccount() async {
    _current = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  group('AuthRepository & Lifecycle Tests', () {
    late FakeAuthRepository repo;

    setUp(() {
      repo = FakeAuthRepository();
    });

    tearDown(() {
      repo.dispose();
    });

    test('1. Anonymous sign-in assigns guest UID and emits state', () async {
      final user = await repo.signInAnonymously();
      expect(user.uid, 'guest_uid_12345');
      expect(user.isAnonymous, isTrue);
      expect(repo.currentUser?.isAnonymous, isTrue);
    });

    test('2. Guest account linking preserves the original guest UID', () async {
      // First, user enters as guest
      final guest = await repo.signInAnonymously();
      final originalUid = guest.uid;

      // User chooses to upgrade/link with Email
      final linkedUser = await repo.linkWithEmailAndPassword(
        email: 'upgraded@test.com',
        password: 'password123',
      );

      // Crucial requirement: UID is identical, preventing loss of local progress
      expect(linkedUser.uid, originalUid);
      expect(linkedUser.isAnonymous, isFalse);
      expect(linkedUser.email, 'upgraded@test.com');
      expect(repo.currentUser?.uid, originalUid);
    });

    test('3. Guest linking with already registered email triggers CredentialAlreadyLinkedFailure', () async {
      await repo.signInAnonymously();

      // existing@test.com is already registered
      expect(
        () => repo.linkWithEmailAndPassword(
          email: 'existing@test.com',
          password: 'password123',
        ),
        throwsA(isA<CredentialAlreadyLinkedFailure>()),
      );
    });

    test(
      '4. Email sign up throws EmailAlreadyInUseFailure for duplicate email',
      () async {
        expect(
          () => repo.signUpWithEmailAndPassword(
            email: 'existing@test.com',
            password: 'password123',
          ),
          throwsA(isA<EmailAlreadyInUseFailure>()),
        );
      },
    );

    test('5. Invalid credentials throw InvalidCredentialsFailure with Arabic message', () async {
      try {
        await repo.signInWithEmailAndPassword(
          email: 'error@test.com',
          password: 'wrong',
        );
        fail('Should throw InvalidCredentialsFailure');
      } catch (e) {
        expect(e, isA<InvalidCredentialsFailure>());
        final failure = e as InvalidCredentialsFailure;
        expect(
          failure.toArabicMessage(),
          contains('البريد الإلكتروني أو كلمة المرور غير صحيحة'),
        );
      }
    });

    test('6. Google sign-in creates permanent authenticated user', () async {
      final user = await repo.signInWithGoogle();
      expect(user.email, 'sahabi@gmail.com');
      expect(user.isAnonymous, isFalse);
      expect(user.displayName, 'باحث السيرة');
    });

    test('7. Sign out clears current user and emits null', () async {
      await repo.signInAnonymously();
      expect(repo.currentUser, isNotNull);

      await repo.signOut();
      expect(repo.currentUser, isNull);
    });
  });

  group('AuthController Riverpod Integration', () {
    late FakeAuthRepository repo;

    setUp(() {
      repo = FakeAuthRepository();
    });

    tearDown(() {
      repo.dispose();
    });

    test(
      'AuthController manages state transitions and error clearing',
      () async {
        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);

        final controller = container.read(authControllerProvider.notifier);
        expect(container.read(authControllerProvider).value, isNull);

        // Sign in anonymously
        final success = await controller.signInAnonymously();
        expect(success, isTrue);
        expect(
          container.read(authControllerProvider).value?.isAnonymous,
          isTrue,
        );

        // Trigger an error
        final failed = await controller.signInWithEmailAndPassword(
          email: 'error@test.com',
          password: 'wrong',
        );
        expect(failed, isFalse);
        expect(container.read(authControllerProvider).hasError, isTrue);
        expect(
          container.read(authControllerProvider).error,
          isA<InvalidCredentialsFailure>(),
        );

        // Clear error
        controller.clearError();
        expect(container.read(authControllerProvider).hasError, isFalse);
      },
    );
  });
}
