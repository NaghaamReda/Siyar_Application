import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// Provider exposing the abstract [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository();
});

/// Stream provider listening to real-time authentication state changes.
final authStateChangesProvider = StreamProvider<AppUser?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges;
});

/// Helper ensuring an active authenticated user session exists.
///
/// If unauthenticated, it seamlessly signs in anonymously so that personalized
/// features (bookmarks, reading progress, quiz state) persist locally and to Firestore
/// under the anonymous UID, respecting security rules, user isolation, and upgrade pathways.
Future<AppUser?> ensureActiveUserSession(dynamic ref) async {
  try {
    // 1. Check if an active user already exists in reactive auth state
    try {
      final dynamic rawState = ref.read(authStateChangesProvider);
      if (rawState is AsyncValue<AppUser?>) {
        final stateUser = rawState.asData?.value;
        if (stateUser != null) return stateUser;
      }
    } catch (_) {}

    // 2. Check auth repository currentUser
    try {
      final dynamic repoRaw = ref.read(authRepositoryProvider);
      if (repoRaw is AuthRepository) {
        final repoUser = repoRaw.currentUser;
        if (repoUser != null) return repoUser;
        return await repoRaw.signInAnonymously();
      }
    } catch (_) {}

    return null;
  } catch (_) {
    return null;
  }
}

/// State controller managing interactive authentication actions and loading/error states.
final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<AppUser?>>(AuthController.new);


/// Controller handling UI-triggered authentication flows.
class AuthController extends Notifier<AsyncValue<AppUser?>> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AsyncValue<AppUser?> build() {
    // Initial state synchronized with current user
    return AsyncValue.data(_repository.currentUser);
  }

  /// Signs in as an anonymous guest.
  Future<bool> signInAnonymously() async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.signInAnonymously();
      state = AsyncValue.data(user);
      return true;
    } on AuthFailure catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(ServerAuthFailure(e.toString()), st);
      return false;
    }
  }

  /// Signs in using email and password.
  Future<bool> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      state = AsyncValue.data(user);
      return true;
    } on AuthFailure catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(ServerAuthFailure(e.toString()), st);
      return false;
    }
  }

  /// Registers a new user with email and password.
  Future<bool> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.signUpWithEmailAndPassword(
        email: email,
        password: password,
        displayName: displayName,
      );
      state = AsyncValue.data(user);
      return true;
    } on AuthFailure catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(ServerAuthFailure(e.toString()), st);
      return false;
    }
  }

  /// Signs in using Google.
  Future<bool> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.signInWithGoogle();
      state = AsyncValue.data(user);
      return true;
    } on AuthFailure catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(ServerAuthFailure(e.toString()), st);
      return false;
    }
  }

  /// Upgrades an anonymous guest account to an email account, preserving the UID.
  Future<bool> linkWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.linkWithEmailAndPassword(
        email: email,
        password: password,
      );
      state = AsyncValue.data(user);
      return true;
    } on AuthFailure catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(ServerAuthFailure(e.toString()), st);
      return false;
    }
  }

  /// Upgrades an anonymous guest account to Google, preserving the UID.
  Future<bool> linkWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final user = await _repository.linkWithGoogle();
      state = AsyncValue.data(user);
      return true;
    } on AuthFailure catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(ServerAuthFailure(e.toString()), st);
      return false;
    }
  }

  /// Sends a password reset email.
  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      await _repository.sendPasswordResetEmail(email);
      return true;
    } on AuthFailure catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(ServerAuthFailure(e.toString()), st);
      return false;
    }
  }

  /// Signs out of the current session.
  Future<void> signOut() async {
    state = const AsyncValue.loading();
    await _repository.signOut();
    state = const AsyncValue.data(null);
  }

  /// Clears any transient error state in the controller.
  void clearError() {
    if (state.hasError) {
      state = AsyncValue.data(_repository.currentUser);
    }
  }
}
