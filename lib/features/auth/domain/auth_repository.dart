import 'app_user.dart';

/// Contract defining all authentication and identity management operations.
abstract class AuthRepository {
  /// Stream emitting updates whenever the authentication state changes.
  Stream<AppUser?> get authStateChanges;

  /// Returns the current active user, or null if unauthenticated.
  AppUser? get currentUser;

  /// Signs in the user anonymously as a guest.
  Future<AppUser> signInAnonymously();

  /// Authenticates using email and password.
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Registers a new account using email and password.
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  });

  /// Authenticates using Google Sign-In.
  Future<AppUser> signInWithGoogle();

  /// Upgrades an active anonymous guest account to an email/password account,
  /// preserving the current UID and associated local progress.
  Future<AppUser> linkWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Upgrades an active anonymous guest account to a Google account,
  /// preserving the current UID and associated local progress.
  Future<AppUser> linkWithGoogle();

  /// Sends a password reset email to the specified address.
  Future<void> sendPasswordResetEmail(String email);

  /// Signs the user out of the current session.
  Future<void> signOut();

  /// Forces a token refresh to update custom claims (e.g. admin status).
  Future<AppUser?> refreshUser();

  /// Permanently deletes the current user account and authentication record.
  Future<void> deleteAccount();
}
