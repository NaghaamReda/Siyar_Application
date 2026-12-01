import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// Firebase-backed implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  FirebaseAuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn();

  AppUser? _cachedAppUser;

  @override
  Stream<AppUser?> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncMap(_mapFirebaseUserToAppUser);
  }

  @override
  AppUser? get currentUser {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      _cachedAppUser = null;
      return null;
    }
    if (_cachedAppUser != null && _cachedAppUser!.uid == user.uid) {
      return _cachedAppUser;
    }
    return _mapFirebaseUserSync(user);
  }

  @override
  Future<AppUser> signInAnonymously() async {
    try {
      final credential = await _firebaseAuth.signInAnonymously();
      final user = credential.user;
      if (user == null) {
        throw const ServerAuthFailure(
          'Failed to obtain anonymous user credentials.',
        );
      }
      await _syncUserProfile(
        user,
        isNewUser: credential.additionalUserInfo?.isNewUser ?? true,
      );
      return await _mapFirebaseUserToAppUser(user) ??
          _mapFirebaseUserSync(user);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const ServerAuthFailure(
          'User record missing after successful authentication.',
        );
      }
      await _syncUserProfile(user, isNewUser: false);
      return await _mapFirebaseUserToAppUser(user) ??
          _mapFirebaseUserSync(user);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  @override
  Future<AppUser> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const ServerAuthFailure(
          'User record missing after registration.',
        );
      }

      if (displayName != null && displayName.trim().isNotEmpty) {
        await user.updateDisplayName(displayName.trim());
      }

      await _syncUserProfile(user, isNewUser: true);
      return await _mapFirebaseUserToAppUser(user) ??
          _mapFirebaseUserSync(user);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      final UserCredential userCredential;
      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider();
        userCredential = await _firebaseAuth.signInWithPopup(googleProvider);
      } else {
        final googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          throw const AuthCancelledFailure();
        }

        final googleAuth = await googleUser.authentication;
        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        userCredential = await _firebaseAuth.signInWithCredential(credential);
      }

      final user = userCredential.user;
      if (user == null) {
        throw const ServerAuthFailure(
          'User record missing after Google authentication.',
        );
      }

      await _syncUserProfile(
        user,
        isNewUser: userCredential.additionalUserInfo?.isNewUser ?? false,
      );
      return await _mapFirebaseUserToAppUser(user) ??
          _mapFirebaseUserSync(user);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  @override
  Future<AppUser> linkWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final current = _firebaseAuth.currentUser;
    if (current == null) {
      throw const InvalidCredentialsFailure('No active user session to link.');
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email.trim(),
        password: password,
      );

      // Link credentials to the existing anonymous user, preserving UID
      final userCredential = await current.linkWithCredential(credential);
      final linkedUser = userCredential.user;
      if (linkedUser == null) {
        throw const ServerAuthFailure('Failed to retrieve user after linking.');
      }

      // Update Firestore user document reflecting permanent status
      await _syncUserProfile(linkedUser, isNewUser: false);
      return await _mapFirebaseUserToAppUser(linkedUser) ??
          _mapFirebaseUserSync(linkedUser);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  @override
  Future<AppUser> linkWithGoogle() async {
    final current = _firebaseAuth.currentUser;
    if (current == null) {
      throw const InvalidCredentialsFailure('No active user session to link.');
    }

    try {
      final UserCredential userCredential;
      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider();
        userCredential = await current.linkWithPopup(googleProvider);
      } else {
        final googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          throw const AuthCancelledFailure();
        }

        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        userCredential = await current.linkWithCredential(credential);
      }

      final linkedUser = userCredential.user;
      if (linkedUser == null) {
        throw const ServerAuthFailure(
          'Failed to retrieve user after Google linking.',
        );
      }

      await _syncUserProfile(linkedUser, isNewUser: false);
      return await _mapFirebaseUserToAppUser(linkedUser) ??
          _mapFirebaseUserSync(linkedUser);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await Future.wait([_firebaseAuth.signOut(), _googleSignIn.signOut()]);
    } catch (e) {
      debugPrint('Warning during signOut: $e');
      // Always guarantee local Firebase sign-out even if Google disconnect fails
      await _firebaseAuth.signOut();
    }
  }

  @override
  Future<AppUser?> refreshUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;
    await user.reload();
    return await _mapFirebaseUserToAppUser(_firebaseAuth.currentUser);
  }

  @override
  Future<void> deleteAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;
    try {
      final uid = user.uid;
      await user.delete();
      // Clean up top-level user document
      await _firestore.collection('users').doc(uid).delete();
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw ServerAuthFailure(e.toString());
    }
  }

  /// Synchronizes non-sensitive profile state to Firestore `users/{uid}`.
  Future<void> _syncUserProfile(User user, {required bool isNewUser}) async {
    try {
      final docRef = _firestore.collection('users').doc(user.uid);
      final payload = <String, dynamic>{
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'photoUrl': user.photoURL,
        'isAnonymous': user.isAnonymous,
        'lastSignInAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isNewUser) {
        payload['createdAt'] = FieldValue.serverTimestamp();
      }

      await docRef.set(payload, SetOptions(merge: true));
    } catch (e) {
      // Non-blocking in offline mode or during emulator start
      debugPrint('Notice: User profile sync deferred/failed: $e');
    }
  }

  /// Asynchronously maps a Firebase [User] to domain [AppUser], checking Custom Claims.
  Future<AppUser?> _mapFirebaseUserToAppUser(User? user) async {
    if (user == null) {
      _cachedAppUser = null;
      return null;
    }

    bool isAdmin = false;
    try {
      final idTokenResult = await user.getIdTokenResult(true);
      isAdmin = idTokenResult.claims?['admin'] == true;
    } catch (e) {
      debugPrint('Warning: Failed to fetch ID token claims: $e');
    }

    final mapped = AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isAnonymous: user.isAnonymous,
      isAdmin: isAdmin,
      createdAt: user.metadata.creationTime,
      lastSignInAt: user.metadata.lastSignInTime,
    );
    _cachedAppUser = mapped;
    return mapped;
  }

  /// Synchronous fallback mapping without awaiting token claims.
  AppUser _mapFirebaseUserSync(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isAnonymous: user.isAnonymous,
      isAdmin: false,
      createdAt: user.metadata.creationTime,
      lastSignInAt: user.metadata.lastSignInTime,
    );
  }

  /// Maps Firebase error codes to domain [AuthFailure] types.
  AuthFailure _mapFirebaseAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return InvalidCredentialsFailure(e.message ?? 'Invalid credentials.');
      case 'email-already-in-use':
        return EmailAlreadyInUseFailure(
          e.message ?? 'Email already registered.',
        );
      case 'weak-password':
        return WeakPasswordFailure(e.message ?? 'Password too weak.');
      case 'credential-already-in-use':
      case 'provider-already-linked':
        return CredentialAlreadyLinkedFailure(
          e.message ?? 'Credential already associated with another account.',
        );
      case 'network-request-failed':
        return AuthNetworkFailure(e.message ?? 'Network error.');
      case 'popup-closed-by-user':
      case 'cancelled':
        return const AuthCancelledFailure('تم إلغاء عملية تسجيل الدخول.');
      case 'operation-not-allowed':
        return const ServerAuthFailure('طريقة تسجيل الدخول غير مفعلة حالياً في النظام.');
      case 'user-disabled':
        return UserDisabledFailure(e.message ?? 'User account disabled.');
      default:
        return ServerAuthFailure(e.message ?? e.code);
    }
  }
}
