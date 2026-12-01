import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/system_achievements.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/achievements_section.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/sections/overview_section.dart';

void main() {
  group('STEP 12 — Admin Achievements Data Reconciliation Tests', () {
    const expectedCanonicalIds = [
      'first_story',
      'stories_5',
      'stories_10',
      'stories_25',
      'stories_50',
      'all_stories',
      'kholafa_complete',
      'category_explorer',
      'sahabiyat_reader',
      'ansar_reader',
      'muhajir_reader',
      'qadah_reader',
      'ulama_reader',
      'first_bookmark',
      'learning_lesson_first',
      'learning_lessons_3',
      'learning_lessons_5',
      'learning_lessons_10',
      'learning_quizzes_passed_5',
      'learning_quiz_perfect_score',
      'learning_quiz_high_scores_5',
    ];

    // =========================================================================
    // 1 & 2 & 3. Canonical Catalog Parity (Admin vs User-Facing)
    // =========================================================================
    test('1 & 2. Admin achievement provider resolves canonical achievement catalog', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final adminCatalog = await container.read(
        adminAchievementsProvider.future,
      );

      expect(adminCatalog.isNotEmpty, isTrue);
      expect(adminCatalog.length, equals(SystemAchievements.all.length));
      expect(adminCatalog.length, equals(21));
    });

    test(
      '3. User-facing achievement catalog matches Admin catalog identically',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final userCatalog = container.read(achievementsCatalogProvider);

        expect(userCatalog.length, equals(SystemAchievements.all.length));
        expect(userCatalog.length, equals(21));
        expect(
          userCatalog.map((a) => a.id).toList(),
          equals(expectedCanonicalIds),
        );
      },
    );

    // =========================================================================
    // 4. Achievement IDs remain unchanged
    // =========================================================================
    test('4. Verify all canonical achievement IDs remain unchanged', () {
      final actualIds = SystemAchievements.all.map((a) => a.id).toList();
      expect(actualIds, equals(expectedCanonicalIds));

      for (final id in expectedCanonicalIds) {
        expect(
          SystemAchievements.byId.containsKey(id),
          isTrue,
          reason: 'Missing canonical ID: $id',
        );
      }
    });

    // =========================================================================
    // 5. Learning achievements remain present
    // =========================================================================
    test('5. Verify learning achievements remain present and categorized', () {
      final learning = SystemAchievements.learningAchievements;
      expect(learning.length, equals(7));

      for (final a in learning) {
        expect(a.group, equals(Achievement.groupLearning));
        expect(a.sortOrder, inInclusiveRange(15, 21));
      }

      final general = SystemAchievements.generalAchievements;
      expect(general.length, equals(14));
      for (final a in general) {
        expect(a.group, equals(Achievement.groupGeneral));
        expect(a.sortOrder, inInclusiveRange(1, 14));
      }
    });

    // =========================================================================
    // 6. No duplicate achievement definitions exist
    // =========================================================================
    test('6. Verify no duplicate achievement definitions exist', () {
      final ids = SystemAchievements.all.map((a) => a.id).toList();
      final uniqueIds = ids.toSet();
      expect(
        ids.length,
        equals(uniqueIds.length),
        reason: 'Duplicate achievement IDs detected!',
      );

      final sortOrders = SystemAchievements.all
          .map((a) => a.sortOrder)
          .toList();
      final uniqueSortOrders = sortOrders.toSet();
      expect(
        sortOrders.length,
        equals(uniqueSortOrders.length),
        reason: 'Duplicate sort orders detected in achievements catalog!',
      );
    });

    // =========================================================================
    // 7. Admin dashboard does not report 0 when canonical catalog contains 21
    // =========================================================================
    test(
      '7. Admin metrics provider does not report 0 totalAchievements',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final metrics = await container.read(adminMetricsProvider.future);

        expect(metrics.totalAchievements, isNonZero);
        expect(metrics.totalAchievements, equals(21));
      },
    );

    // =========================================================================
    // 8. Admin UI Widget tests
    // =========================================================================
    testWidgets(
      '8. AchievementsSection renders canonical catalog, chips, and protection',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: Scaffold(body: AchievementsSection())),
          ),
        );
        await tester.pumpAndSettle();

        // Verify Header
        expect(
          find.text('الأوسمة والإنجازات (Achievements Shelf)'),
          findsOneWidget,
        );

        // Verify Canonical Banner
        expect(
          find.textContaining('الدليل الكنسي المعتمد للأوسمة: 21 وسام'),
          findsOneWidget,
        );
        expect(
          find.textContaining('14 سير الصحابة • 7 تعلم الأطفال'),
          findsOneWidget,
        );

        // Verify specific canonical achievement titles
        expect(
          find.text('الخطوة الأولى'),
          findsWidgets,
        ); // firstStory and learningLessonFirst
        expect(find.text('خلفاء الهدى'), findsOneWidget);
        expect(find.text('جامع السير'), findsOneWidget);
        expect(find.text('بطل الاختبارات'), findsOneWidget);
        expect(find.text('درجة كاملة'), findsOneWidget);

        // Verify system protected tags and group tags
        expect(find.text('نظامي معتمد'), findsWidgets);
        expect(find.text('سير الصحابة'), findsWidgets);
        expect(find.text('تعلم الأطفال'), findsWidgets);

        // Verify delete protection for core system achievements
        final deleteIcons = find.byIcon(Icons.delete_outline);
        expect(deleteIcons, findsWidgets);

        await tester.tap(deleteIcons.first);
        await tester.pumpAndSettle();

        // Verify protection snackbar is displayed
        expect(
          find.textContaining(
            'لأنه من الأوسمة الكنسية الأساسية المعتمدة للمنظومة',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '9. OverviewSection displays totalAchievements metric card with 21',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: Scaffold(body: OverviewSection())),
          ),
        );
        await tester.pumpAndSettle();

        // Find the achievements metric card
        expect(find.text('أوسمة الإنجاز'), findsOneWidget);
        expect(find.text('21'), findsOneWidget);
        expect(find.text('مسارات القراءة والختم'), findsOneWidget);
      },
    );
  });
}
