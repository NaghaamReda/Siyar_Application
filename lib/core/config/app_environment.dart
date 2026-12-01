import 'package:flutter/foundation.dart';

/// Represents the execution environment of the application.
enum AppEnvironment { development, staging, production }

/// Global environment configuration parameters.
class AppConfig {
  final AppEnvironment environment;
  final bool useEmulator;
  final String emulatorHost;
  final bool enableCrashlytics;
  final bool enableAnalytics;

  /// Whether App Check is activated.
  /// IMPORTANT: Keep false in production until apps are registered in Firebase Console
  /// with valid Play Integrity, DeviceCheck, and reCAPTCHA keys.
  final bool enableAppCheck;

  /// Web reCAPTCHA v3 or Enterprise Site Key.
  final String? recaptchaV3SiteKey;

  const AppConfig({
    required this.environment,
    this.useEmulator = false,
    this.emulatorHost = 'localhost',
    this.enableCrashlytics = false,
    this.enableAnalytics = false,
    this.enableAppCheck = false,
    this.recaptchaV3SiteKey,
  });

  /// Development configuration using local Firebase emulators.
  factory AppConfig.development({String emulatorHost = 'localhost'}) {
    return AppConfig(
      environment: AppEnvironment.development,
      useEmulator: true,
      emulatorHost: emulatorHost,
      enableCrashlytics: false,
      enableAnalytics: false,
      enableAppCheck: false,
    );
  }

  /// Production configuration connecting to live Firebase services.
  ///
  /// Notice: [enableAppCheck] is disabled by default until the apps are
  /// registered in the Firebase Console to prevent blocking client requests.
  factory AppConfig.production({
    bool enableAppCheck = false,
    String? recaptchaV3SiteKey,
  }) {
    return AppConfig(
      environment: AppEnvironment.production,
      useEmulator: false,
      emulatorHost: '',
      enableCrashlytics: true,
      enableAnalytics: true,
      enableAppCheck: enableAppCheck,
      recaptchaV3SiteKey: recaptchaV3SiteKey,
    );
  }

  /// Resolves configuration dynamically from compilation flags and build modes.
  ///
  /// Environment resolution precedence:
  /// 1. Explicit [explicitEnvironment] argument if provided.
  /// 2. `--dart-define=ENVIRONMENT=production|staging|development`
  /// 3. If unspecified:
  ///    - [kReleaseMode] -> defaults safely to [AppEnvironment.production]
  ///    - [kDebugMode] or [kProfileMode] -> defaults to [AppEnvironment.development]
  factory AppConfig.fromEnvironment({
    String? explicitEnvironment,
    bool? explicitUseEmulator,
    String? explicitEmulatorHost,
    bool? explicitEnableAppCheck,
    String? explicitRecaptchaV3SiteKey,
  }) {
    const envString = String.fromEnvironment('ENVIRONMENT', defaultValue: '');
    const bool appCheckDefine = bool.fromEnvironment(
      'ENABLE_APP_CHECK',
      defaultValue: false,
    );
    const String recaptchaDefine = String.fromEnvironment(
      'RECAPTCHA_SITE_KEY',
      defaultValue: '',
    );
    const String hostDefine = String.fromEnvironment(
      'EMULATOR_HOST',
      defaultValue: 'localhost',
    );

    final resolvedEnvName =
        explicitEnvironment?.toLowerCase() ??
        (envString.isNotEmpty
            ? envString.toLowerCase()
            : (kReleaseMode ? 'production' : 'development'));

    final enableAppCheck = explicitEnableAppCheck ?? appCheckDefine;
    final recaptchaKey =
        explicitRecaptchaV3SiteKey ??
        (recaptchaDefine.isNotEmpty ? recaptchaDefine : null);

    if (resolvedEnvName == 'production') {
      return AppConfig.production(
        enableAppCheck: enableAppCheck,
        recaptchaV3SiteKey: recaptchaKey,
      );
    } else if (resolvedEnvName == 'staging') {
      return AppConfig(
        environment: AppEnvironment.staging,
        useEmulator: explicitUseEmulator ?? false,
        emulatorHost:
            explicitEmulatorHost ?? (hostDefine.isNotEmpty ? hostDefine : ''),
        enableCrashlytics: true,
        enableAnalytics: true,
        enableAppCheck: enableAppCheck,
        recaptchaV3SiteKey: recaptchaKey,
      );
    } else {
      return AppConfig.development(
        emulatorHost:
            explicitEmulatorHost ??
            (hostDefine.isNotEmpty ? hostDefine : 'localhost'),
      );
    }
  }
}
