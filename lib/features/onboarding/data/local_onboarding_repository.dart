import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/onboarding_repository.dart';

/// Local filesystem-backed implementation of [OnboardingRepository].
///
/// Stores onboarding completion in a lightweight `onboarding_state.json` file inside
/// the application documents directory without introducing new third-party dependencies.
///
/// Includes safe upgrade migration: If the app already has an active authenticated session
/// from an earlier version, onboarding is automatically marked as completed so returning
/// users are never disrupted.
class LocalOnboardingRepository implements OnboardingRepository {
  bool _hasCompletedOnboarding;
  final File? storageFile;
  final FirebaseAuth? firebaseAuth;

  LocalOnboardingRepository({
    bool defaultCompleted = false,
    this.storageFile,
    this.firebaseAuth,
  }) : _hasCompletedOnboarding = defaultCompleted;

  @override
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;

  /// Internal helper to resolve the persistence file.
  Future<File?> _resolveFile() async {
    if (storageFile != null) return storageFile;
    if (kIsWeb) return null;

    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/onboarding_state.json');
    } catch (e) {
      debugPrint('Warning: Could not resolve documents directory for onboarding: $e');
      return null;
    }
  }

  @override
  Future<void> init() async {
    try {
      final file = await _resolveFile();
      if (file != null && await file.exists()) {
        final content = await file.readAsString();
        final data = jsonDecode(content) as Map<String, dynamic>;
        _hasCompletedOnboarding = data['hasCompletedOnboarding'] == true;
      }
    } catch (e) {
      debugPrint('Warning: Error reading onboarding state file: $e');
    }

    // Safe upgrade migration:
    // If not marked completed locally, check if user already possesses an active session.
    if (!_hasCompletedOnboarding) {
      try {
        final auth = firebaseAuth ?? FirebaseAuth.instance;
        if (auth.currentUser != null) {
          debugPrint('Existing session detected on launch; marking onboarding completed for upgrade.');
          _hasCompletedOnboarding = true;
          await _persistState(true);
        }
      } catch (_) {
        // In environments without Firebase (e.g. isolated unit tests), ignore gracefully
      }
    }
  }

  @override
  Future<void> completeOnboarding() async {
    _hasCompletedOnboarding = true;
    await _persistState(true);
  }

  @override
  Future<void> resetOnboarding() async {
    _hasCompletedOnboarding = false;
    await _persistState(false);
  }

  Future<void> _persistState(bool completed) async {
    try {
      final file = await _resolveFile();
      if (file != null) {
        final data = {
          'hasCompletedOnboarding': completed,
          'updatedAt': DateTime.now().toIso8601String(),
        };
        await file.writeAsString(jsonEncode(data), flush: true);
      }
    } catch (e) {
      debugPrint('Warning: Could not persist onboarding state to disk: $e');
    }
  }
}
