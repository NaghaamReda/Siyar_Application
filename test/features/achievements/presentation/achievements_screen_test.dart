import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement_repository.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_screen.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/widgets/achievement_card.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';

class _FakeProgressRepository implements ProgressRepository {
  @override
  Future<List<UserProgress>> getAllProgress(String uid) async => const [];
  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async => const [];
  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async => null;
  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {}
  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(null);
  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(const []);
  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(const []);
}

class _FakeAchievementRepository implements AchievementRepository {
  final List<UserAchievement> userAchievements;
  _FakeAchievementRepository(this.userAchievements);

  @override
  Future<List<Achievement>> getSystemAchievements() async =>
      SystemAchievements.all;

  @override
  Future<List<UserAchievement>> getUserAchievements(String uid) async =>
      userAchievements;

  @override
  Future<void> saveUserAchievement(
    String uid,
    UserAchievement achievement,
  ) async {}

  @override
  Stream<List<Achievement>> watchAchievements() =>
      Stream.value(SystemAchievements.all);

  @override
  Stream<List<UserAchievement>> watchUserAchievements(String uid) =>
      Stream.value(userAchievements);
}

void main() {
  group('AchievementsScreen Widget Tests', () {
    const testUser = AppUser(
      uid: 'u-1',
      email: 'user@test.com',
      displayName: 'Reader',
      isAnonymous: false,
      isAdmin: false,
    );

    Widget buildTestScreen(List<UserAchievement> achievements) {
      return ProviderScope(
        overrides: [
          authStateChangesProvider.overrideWith(
            (ref) => Stream.value(testUser),
          ),
          progressRepositoryProvider.overrideWithValue(
            _FakeProgressRepository(),
          ),
          achievementRepositoryProvider.overrideWithValue(
            _FakeAchievementRepository(achievements),
          ),
        ],
        child: const MaterialApp(home: AchievementsScreen()),
      );
    }

    testWidgets(
      '1. Renders title, overview card, and all achievement cards',
      (tester) async {
        await tester.pumpWidget(buildTestScreen(const []));
        await tester.pumpAndSettle();

        expect(find.text('لوحة الأوسمة والإنجازات'), findsOneWidget);
        expect(find.text('حصاد المسيرة والأثر'), findsOneWidget);
        expect(find.text('0 من 21 أوسمة محققة'), findsOneWidget);

        // Verify AchievementCards exist
        expect(find.byType(AchievementCard), findsWidgets);
        expect(find.text('الخطوة الأولى'), findsOneWidget);
        expect(find.text('طالب الأثر'), findsOneWidget);
        expect(find.text('خلفاء الهدى'), findsOneWidget);
      },
    );

    testWidgets('2. Displays unlocked badge and status correctly', (
      tester,
    ) async {
      final unlockedList = [
        UserAchievement(
          achievementId: 'first_story',
          isUnlocked: true,
          unlockedAt: DateTime.utc(2026, 9, 20),
          progressValue: 1,
          targetValue: 1,
        ),
      ];

      await tester.pumpWidget(buildTestScreen(unlockedList));
      await tester.pumpAndSettle();

      expect(find.text('1 من 21 أوسمة محققة'), findsOneWidget);
      expect(find.text('مُحقَّق'), findsOneWidget);
      expect(find.text('تم الإنجاز: 2026/09/20'), findsOneWidget);
    });

    testWidgets(
      '3. Filter chips toggle between All, Unlocked, and In-Progress',
      (tester) async {
        final unlockedList = [
          UserAchievement(
            achievementId: 'first_story',
            isUnlocked: true,
            unlockedAt: DateTime.utc(2026, 9, 20),
            progressValue: 1,
            targetValue: 1,
          ),
        ];

        await tester.pumpWidget(buildTestScreen(unlockedList));
        await tester.pumpAndSettle();

        // Tap 'المحققة (1)' filter
        await tester.tap(find.text('المحققة (1)'));
        await tester.pumpAndSettle();

        expect(find.byType(AchievementCard), findsNWidgets(1));
        expect(find.text('الخطوة الأولى'), findsOneWidget);
        expect(find.text('طالب الأثر'), findsNothing);

        // Tap 'قيد الإنجاز (20)' filter
        await tester.tap(find.text('قيد الإنجاز (20)'));
        await tester.pumpAndSettle();

        expect(find.byType(AchievementCard), findsNWidgets(20));
        expect(find.text('الخطوة الأولى'), findsNothing);
        expect(find.text('طالب الأثر'), findsOneWidget);
      },
    );

    testWidgets('4. Category group tabs filter achievements by group', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestScreen(const []));
      await tester.pumpAndSettle();

      // Initially 'جميع الأقسام' is selected: 21 cards
      expect(find.byType(AchievementCard), findsNWidgets(21));

      // Tap 'إنجازات التعلم' tab via ValueKey
      await tester.tap(find.byKey(const ValueKey('group_chip_learning')));
      await tester.pumpAndSettle();

      // Only the 7 learning achievement cards are shown
      expect(find.byType(AchievementCard), findsNWidgets(7));
      expect(find.text('أول خطوة'), findsOneWidget);
      expect(find.text('الخطوة الأولى'), findsNothing);

      // Tap 'سير الصحابة' tab via ValueKey
      await tester.tap(find.byKey(const ValueKey('group_chip_general')));
      await tester.pumpAndSettle();

      // Only the 14 general achievement cards are shown
      expect(find.byType(AchievementCard), findsNWidgets(14));
      expect(find.text('الخطوة الأولى'), findsOneWidget);
      expect(find.text('أول خطوة'), findsNothing);
    });

    testWidgets(
      '5. Non-color indicators: lock icons for locked and check/trophy for unlocked',
      (tester) async {
        final unlockedList = [
          UserAchievement(
            achievementId: 'first_story',
            isUnlocked: true,
            unlockedAt: DateTime.utc(2026, 9, 20),
            progressValue: 1,
            targetValue: 1,
          ),
        ];

        await tester.pumpWidget(buildTestScreen(unlockedList));
        await tester.pumpAndSettle();

        // Unlocked card has trophy / emoji_events icon and check icon
        expect(find.byIcon(Icons.emoji_events), findsWidgets);
        expect(find.byIcon(Icons.check), findsOneWidget);

        // Locked cards have lock_outline icon
        expect(find.byIcon(Icons.lock_outline), findsWidgets);
      },
    );
  });
}
