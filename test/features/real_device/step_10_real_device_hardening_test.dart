import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/core/widgets/app_directional_icons.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';

void main() {
  group('STEP 10 — Real Device Release Hardening Regression Tests', () {
    testWidgets('AppDirectionalIcons return standard icons with matchTextDirection: true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              final backIcon = AppDirectionalIcons.back(context);
              final forwardIcon = AppDirectionalIcons.forward(context);
              final chevronForward = AppDirectionalIcons.chevronForward(context);
              final chevronBack = AppDirectionalIcons.chevronBack(context);

              expect(backIcon, Icons.arrow_back);
              expect(backIcon.matchTextDirection, isTrue);

              expect(forwardIcon, Icons.arrow_forward);
              expect(forwardIcon.matchTextDirection, isTrue);

              expect(chevronForward, Icons.arrow_forward_ios);
              expect(chevronForward.matchTextDirection, isTrue);

              expect(chevronBack, Icons.arrow_back_ios);
              expect(chevronBack.matchTextDirection, isTrue);

              return const SizedBox();
            },
          ),
        ),
      );
    });

    test('Sync providers gracefully fall back to safe repository when Isar is not open', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final dbService = container.read(isarDatabaseServiceProvider);
      expect(dbService.isOpen, isFalse);

      final storyRepo = container.read(storyRepositoryProvider);
      expect(storyRepo, isA<StoryRepository>());
    });

    test('Android launcher icons exist for all density buckets and splash resources are valid', () {
      final resDir = Directory('android/app/src/main/res');
      expect(resDir.existsSync(), isTrue);

      final densities = ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'];
      for (final density in densities) {
        final iconFile = File('android/app/src/main/res/mipmap-$density/ic_launcher.png');
        expect(iconFile.existsSync(), isTrue, reason: 'Missing ic_launcher.png for $density');
        expect(iconFile.lengthSync(), greaterThan(1000), reason: 'Icon in $density is placeholder or empty');
      }

      final splashLogo = File('android/app/src/main/res/drawable/splash_logo.png');
      expect(splashLogo.existsSync(), isTrue);
      expect(splashLogo.lengthSync(), greaterThan(5000));

      final colorsXml = File('android/app/src/main/res/values/colors.xml');
      expect(colorsXml.existsSync(), isTrue);
      expect(colorsXml.readAsStringSync(), contains('splash_background'));

      final launchBg = File('android/app/src/main/res/drawable/launch_background.xml');
      expect(launchBg.existsSync(), isTrue);
      final launchContent = launchBg.readAsStringSync();
      expect(launchContent, contains('splash_background'));
      expect(launchContent, contains('splash_logo'));

      final launchV21 = File('android/app/src/main/res/drawable-v21/launch_background.xml');
      expect(launchV21.existsSync(), isTrue);
      final v21Content = launchV21.readAsStringSync();
      expect(v21Content, contains('splash_background'));
      expect(v21Content, contains('splash_logo'));
    });
  });
}
