import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'core/config/app_environment.dart';
import 'core/database/isar_database_service.dart';
import 'core/firebase/firebase_initializer.dart';
import 'core/router/app_router.dart';
import 'core/sync/sync_providers.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/onboarding/data/local_onboarding_repository.dart';
import 'features/onboarding/presentation/onboarding_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with dynamic environment configuration (development vs production)
  final config = AppConfig.fromEnvironment();
  try {
    await FirebaseInitializer.initialize(config);
  } catch (e) {
    debugPrint('Firebase initialization encountered an issue: $e');
  }

  // Initialize local Isar database on native platforms for offline caching
  if (!kIsWeb) {
    try {
      final dir = await getApplicationDocumentsDirectory();
      await IsarDatabaseService().open(directory: dir.path);
    } catch (e) {
      debugPrint('Isar initialization error: $e');
    }
  }

  // Initialize persistent local onboarding repository (guarantees zero flicker / zero race condition)
  final onboardingRepo = LocalOnboardingRepository(defaultCompleted: false);
  try {
    await onboardingRepo.init();
  } catch (e) {
    debugPrint('Onboarding initialization error: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
      ],
      child: const SiyarAlSahabaApp(),
    ),
  );
}

class SiyarAlSahabaApp extends ConsumerWidget {
  const SiyarAlSahabaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    if (!kIsWeb) {
      ref.watch(syncEngineProvider);
    }

    return MaterialApp.router(
      title: 'سير الصحابة',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      // Arabic RTL configuration
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
    );
  }
}

/// Backwards compatibility alias for tests referencing appTheme
final appTheme = AppTheme.light;
