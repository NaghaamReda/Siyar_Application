import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../config/app_environment.dart';
import 'firebase_options.dart';

/// Centralized manager for initializing and wiring Firebase services.
class FirebaseInitializer {
  static bool _initialized = false;

  /// Returns true if Firebase has already been initialized.
  static bool get isInitialized => _initialized;

  /// Checks if Firebase Crashlytics is natively supported on the active platform.
  ///
  /// Crashlytics is supported on Android, iOS, and macOS.
  /// It is NOT supported on Flutter Web, Windows, or Linux.
  static bool get isCrashlyticsSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  /// Initializes all configured Firebase services according to [config].
  static Future<void> initialize(AppConfig config) async {
    if (_initialized) return;

    // 1. Core Firebase Initialization
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // 2. Local Emulator Integration for Development
    if (config.useEmulator) {
      await _configureEmulators(config.emulatorHost);
    }

    // 3. App Check Configuration
    // Only configure when explicitly enabled and not running against local emulators
    if (config.enableAppCheck && !config.useEmulator) {
      await _configureAppCheck(config);
    } else {
      debugPrint('Firebase App Check: skipped (not active in this mode)');
    }

    // 4. Observability & Error Handling
    _configureObservability(config);

    _initialized = true;
    debugPrint(
      'Firebase initialized successfully [Environment: ${config.environment.name}, Emulators: ${config.useEmulator}]',
    );
  }

  static Future<void> _configureEmulators(String host) async {
    try {
      // Connect Auth emulator
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);

      // Connect Firestore emulator with persistence enabled
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );

      // Connect Storage emulator
      await FirebaseStorage.instance.useStorageEmulator(host, 9199);

      // Connect Cloud Functions emulator
      FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);

      debugPrint('Connected Firebase clients to local emulators on $host');
    } catch (e) {
      debugPrint('Warning: Failed to connect to Firebase emulators: $e');
    }
  }

  static Future<void> _configureAppCheck(AppConfig config) async {
    try {
      if (kIsWeb) {
        final siteKey = config.recaptchaV3SiteKey;
        if (siteKey == null || siteKey.trim().isEmpty) {
          debugPrint(
            'Firebase App Check (Web): Skipped because no valid reCAPTCHA site key was provided.',
          );
          return;
        }
        await FirebaseAppCheck.instance.activate(
          providerWeb: ReCaptchaV3Provider(siteKey),
        );
      } else {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleDeviceCheckProvider(),
        );
      }
      debugPrint('Firebase App Check activated');
    } catch (e) {
      debugPrint('Warning: Failed to activate Firebase App Check: $e');
    }
  }

  static void _configureObservability(AppConfig config) {
    if (isCrashlyticsSupported && config.enableCrashlytics) {
      // Platform supports native Crashlytics (Android, iOS, macOS)
      FlutterError.onError = (errorDetails) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      debugPrint('Firebase Crashlytics error observation wired');
    } else {
      // Platform does not support Crashlytics (e.g. Flutter Web, Desktop)
      // Provide robust fallback using Flutter error handler & Analytics logging
      FlutterError.onError = (errorDetails) {
        FlutterError.presentError(errorDetails);
        if (config.enableAnalytics) {
          FirebaseAnalytics.instance.logEvent(
            name: 'app_error',
            parameters: {
              'type': 'flutter_error',
              'message': errorDetails.exceptionAsString().substring(
                0,
                errorDetails.exceptionAsString().length.clamp(0, 100),
              ),
            },
          );
        }
      };
      debugPrint(
        'Crashlytics not supported on this platform. Observability handled via standard diagnostics and Analytics.',
      );
    }
  }
}
