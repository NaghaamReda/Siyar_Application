import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/config/app_environment.dart';

void main() {
  group('AppConfig & Environment Resolution Tests', () {
    test('1. AppConfig.development defaults to local emulators and disabled Crashlytics', () {
      final config = AppConfig.development();
      expect(config.environment, equals(AppEnvironment.development));
      expect(config.useEmulator, isTrue);
      expect(config.emulatorHost, equals('localhost'));
      expect(config.enableCrashlytics, isFalse);
      expect(config.enableAnalytics, isFalse);
      expect(config.enableAppCheck, isFalse);
    });

    test('2. AppConfig.development allows custom emulator host (e.g. Android 10.0.2.2)', () {
      final config = AppConfig.development(emulatorHost: '10.0.2.2');
      expect(config.environment, equals(AppEnvironment.development));
      expect(config.useEmulator, isTrue);
      expect(config.emulatorHost, equals('10.0.2.2'));
    });

    test(
      '3. AppConfig.production disables emulators and enables observability',
      () {
        final config = AppConfig.production(
          enableAppCheck: true,
          recaptchaV3SiteKey: 'recaptcha-test-key',
        );
        expect(config.environment, equals(AppEnvironment.production));
        expect(config.useEmulator, isFalse);
        expect(config.emulatorHost, isEmpty);
        expect(config.enableCrashlytics, isTrue);
        expect(config.enableAnalytics, isTrue);
        expect(config.enableAppCheck, isTrue);
        expect(config.recaptchaV3SiteKey, equals('recaptcha-test-key'));
      },
    );

    test('4. AppConfig.fromEnvironment resolves production when explicitly specified', () {
      final config = AppConfig.fromEnvironment(
        explicitEnvironment: 'production',
      );
      expect(config.environment, equals(AppEnvironment.production));
      expect(config.useEmulator, isFalse);
      expect(config.enableCrashlytics, isTrue);
      expect(config.enableAnalytics, isTrue);
    });

    test('5. AppConfig.fromEnvironment resolves staging correctly', () {
      final config = AppConfig.fromEnvironment(
        explicitEnvironment: 'staging',
        explicitUseEmulator: false,
        explicitEnableAppCheck: true,
      );
      expect(config.environment, equals(AppEnvironment.staging));
      expect(config.useEmulator, isFalse);
      expect(config.enableCrashlytics, isTrue);
      expect(config.enableAnalytics, isTrue);
      expect(config.enableAppCheck, isTrue);
    });

    test(
      '6. AppConfig.fromEnvironment resolves development with custom host',
      () {
        final config = AppConfig.fromEnvironment(
          explicitEnvironment: 'development',
          explicitEmulatorHost: '192.168.1.100',
        );
        expect(config.environment, equals(AppEnvironment.development));
        expect(config.useEmulator, isTrue);
        expect(config.emulatorHost, equals('192.168.1.100'));
        expect(config.enableCrashlytics, isFalse);
      },
    );
  });
}
