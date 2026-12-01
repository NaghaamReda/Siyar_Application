import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/account_screen.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/continue_reading_list_screen.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/reading_history_screen.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

void main() {
  const citation = StoryCitation(rawText: 'المصدر');
  const section = StorySection(title: 'نسبه', body: 'محتوى السيرة');

  final story1 = Story(
    id: 'story-1',
    legacyId: '1',
    name: 'أبو بكر الصديق',
    normalizedName: 'ابو بكر الصديق',
    searchKeywords: const ['صديق'],
    laqab: 'الصديق',
    medallion: 'ض',
    teaser: 'أول الخلفاء الراشدين',
    categoryIds: const ['caliphs'],
    summary: 'مقدمة',
    sortOrder: 1,
    isPublished: true,
    sections: const [section],
    citations: const [citation],
    version: 1,
  );

  final story2 = Story(
    id: 'story-2',
    legacyId: '2',
    name: 'عمر بن الخطاب',
    normalizedName: 'عمر بن الخطاب',
    searchKeywords: const ['فاروق'],
    laqab: 'الفاروق',
    medallion: 'ف',
    teaser: 'ثاني الخلفاء الراشدين',
    categoryIds: const ['caliphs'],
    summary: 'مقدمة',
    sortOrder: 2,
    isPublished: true,
    sections: const [section],
    citations: const [citation],
    version: 1,
  );

  final story3 = Story(
    id: 'story-3',
    legacyId: '3',
    name: 'عثمان بن عفان',
    normalizedName: 'عثمان بن عفان',
    searchKeywords: const ['ذو النورين'],
    laqab: 'ذو النورين',
    medallion: 'ن',
    teaser: 'ثالث الخلفاء الراشدين',
    categoryIds: const ['caliphs'],
    summary: 'مقدمة',
    sortOrder: 3,
    isPublished: true,
    sections: const [section],
    citations: const [citation],
    version: 1,
  );

  const testUser = AppUser(
    uid: 'user-1',
    email: 'test@example.com',
    isAnonymous: false,
  );

  group('STEP 17B — Account Screen Reading Previews & Architecture', () {
    testWidgets('Reading history with 0 items shows empty state and no View All', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateChangesProvider.overrideWithValue(const AsyncData(testUser)),
            completedStoriesProvider.overrideWith((ref) => Future.value([])),
            continueReadingStoryProvider.overrideWith((ref) => Future.value(null)),
            userUnfinishedProgressListProvider.overrideWithValue([]),
            favoriteStoriesCountProvider.overrideWithValue(0),
            achievementsOverviewProvider.overrideWith((ref) => const AsyncData([])),
          ],
          child: const MaterialApp(home: AccountScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('سجل القراءة (0)'), findsOneWidget);
      expect(find.text('لم تكمل قراءة أي سيرة بعد. عندما تتم قراءة سيرة صحابي وتضغط «إتمام القراءة»، ستُوثق هنا في سجلك المبارك.'), findsOneWidget);
      expect(find.text('عرض الكل'), findsNothing);
    });

    testWidgets('Reading history with 3 items shows only latest 2 and shows View All', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateChangesProvider.overrideWithValue(const AsyncData(testUser)),
            completedStoriesProvider.overrideWith((ref) => Future.value([story1, story2, story3])),
            continueReadingStoryProvider.overrideWith((ref) => Future.value(null)),
            userUnfinishedProgressListProvider.overrideWithValue([]),
            favoriteStoriesCountProvider.overrideWithValue(0),
            achievementsOverviewProvider.overrideWith((ref) => const AsyncData([])),
          ],
          child: const MaterialApp(home: AccountScreen()),
        ),
      );

      await tester.pumpAndSettle();

      // Header shows total count 3 and 'عرض الكل' button
      expect(find.text('سجل القراءة (3)'), findsOneWidget);
      expect(find.text('عرض الكل'), findsOneWidget);

      // Only first 2 are rendered in the preview!
      expect(find.text('أبو بكر الصديق'), findsOneWidget);
      expect(find.text('عمر بن الخطاب'), findsOneWidget);
      expect(find.text('عثمان بن عفان'), findsNothing); // 3rd is omitted from preview!

      // Compact footer shows remaining count
      expect(find.text('عرض باقي السجل (1 سيرة أخرى)'), findsOneWidget);
    });

    testWidgets('Continue reading with 0 unfinished shows empty state and no View All', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateChangesProvider.overrideWithValue(const AsyncData(testUser)),
            completedStoriesProvider.overrideWith((ref) => Future.value([])),
            continueReadingStoryProvider.overrideWith((ref) => Future.value(null)),
            userUnfinishedProgressListProvider.overrideWithValue([]),
            favoriteStoriesCountProvider.overrideWithValue(0),
            achievementsOverviewProvider.overrideWith((ref) => const AsyncData([])),
          ],
          child: const MaterialApp(home: AccountScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('مواصلة القراءة'), findsOneWidget);
      expect(find.text('لم تبدأ قراءة أي سيرة بعد. ابدأ بقراءة سيرة لتتمكن من متابعتها هنا.'), findsOneWidget);
      expect(find.textContaining('عرض الكل ('), findsNothing);
    });

    testWidgets('Continue reading with multiple unfinished shows most recent and View All', (tester) async {
      final sampleUnfinished = [
        UserProgress(storyId: 'story-2', isStarted: true, isCompleted: false, lastReadAt: DateTime.now()),
        UserProgress(storyId: 'story-1', isStarted: true, isCompleted: false, lastReadAt: DateTime.now().subtract(const Duration(days: 1))),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateChangesProvider.overrideWithValue(const AsyncData(testUser)),
            completedStoriesProvider.overrideWith((ref) => Future.value([])),
            continueReadingStoryProvider.overrideWith((ref) => Future.value(story2)),
            userUnfinishedProgressListProvider.overrideWithValue(sampleUnfinished),
            favoriteStoriesCountProvider.overrideWithValue(0),
            achievementsOverviewProvider.overrideWith((ref) => const AsyncData([])),
          ],
          child: const MaterialApp(home: AccountScreen()),
        ),
      );

      await tester.pumpAndSettle();

      // Header shows View All with total count
      expect(find.text('عرض الكل (2)'), findsOneWidget);

      // Card shows only the most recent story (story2: عمر بن الخطاب)
      expect(find.text('عمر بن الخطاب'), findsOneWidget);
      expect(find.text('متابعة'), findsOneWidget);
      expect(find.text('أبو بكر الصديق'), findsNothing); // Other unfinished story not rendered here
    });

    testWidgets('Full ReadingHistoryScreen renders all completed stories', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            completedStoriesProvider.overrideWith((ref) => Future.value([story1, story2, story3])),
          ],
          child: const MaterialApp(home: ReadingHistoryScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('سجل القراءة الكامل'), findsOneWidget);
      expect(find.text('إجمالي السير المكتملة (3)'), findsOneWidget);
      expect(find.text('أبو بكر الصديق'), findsOneWidget);
      expect(find.text('عمر بن الخطاب'), findsOneWidget);
      expect(find.text('عثمان بن عفان'), findsOneWidget);
    });

    testWidgets('Full ContinueReadingListScreen renders all in-progress stories', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            unfinishedStoriesProvider.overrideWith((ref) => Future.value([story1, story2])),
          ],
          child: const MaterialApp(home: ContinueReadingListScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('السير قيد القراءة'), findsOneWidget);
      expect(find.text('سير قيد المتابعة (2)'), findsOneWidget);
      expect(find.text('أبو بكر الصديق'), findsOneWidget);
      expect(find.text('عمر بن الخطاب'), findsOneWidget);
    });
  });
}
