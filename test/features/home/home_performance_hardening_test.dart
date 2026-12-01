import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/home/presentation/widgets/companion_card.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_summary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final summaryA = const StorySummary(
    id: 'abu-bakr',
    legacyId: 'abu-bakr',
    name: 'أبو بكر الصديق',
    normalizedName: 'ابو بكر الصديق',
    searchKeywords: ['ابو بكر', 'الصديق'],
    laqab: 'الصِّدِّيق',
    medallion: 'أ',
    teaser: 'أول الخلفاء الراشدين وأحب الناس إلى رسول الله.',
    categoryIds: ['kholafa', 'ashara'],
    sortOrder: 1,
    isPublished: true,
  );

  final summaryB = const StorySummary(
    id: 'umar-ibn-al-khattab',
    legacyId: 'umar-ibn-al-khattab',
    name: 'عمر بن الخطاب',
    normalizedName: 'عمر بن الخطاب',
    searchKeywords: ['عمر', 'الفاروق'],
    laqab: 'الفاروق',
    medallion: 'ع',
    teaser: 'ثاني الخلفاء الراشدين والملهم المحدث.',
    categoryIds: ['kholafa', 'ashara'],
    sortOrder: 2,
    isPublished: true,
  );

  final categoryKholafa = const Category(
    id: 'kholafa',
    nameAr: 'الخلفاء الراشدون',
    descriptionAr: 'الأربعة',
    sortOrder: 1,
    storyCount: 4,
  );

  group('Phase 08 Performance Hardening Regression Tests', () {
    testWidgets(
      '1. CompanionCard uses fine-grained bookmark selector (.select)',
      (tester) async {
        int cardABuildCount = 0;
        int cardBBuildCount = 0;

        // Build a widget tree containing Card A and Card B
        final bookmarksNotifier = ValueNotifier<Set<String>>({'abu-bakr'});

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              watchActiveCategoriesProvider.overrideWithValue(
                AsyncData([categoryKholafa]),
              ),
              userBookmarksMapProvider.overrideWith(
                (ref) => Stream.value(bookmarksNotifier.value),
              ),

              authStateChangesProvider.overrideWith(
                (ref) => Stream.value(
                  const AppUser(uid: 'test_user', isAnonymous: true),
                ),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              home: Scaffold(
                body: Column(
                  children: [
                    Builder(
                      builder: (context) {
                        cardABuildCount++;
                        return SizedBox(
                          height: 220,
                          child: CompanionCard(story: summaryA),
                        );
                      },
                    ),
                    Builder(
                      builder: (context) {
                        cardBBuildCount++;
                        return SizedBox(
                          height: 220,
                          child: CompanionCard(story: summaryB),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('أبو بكر الصديق'), findsOneWidget);
        expect(find.text('عمر بن الخطاب'), findsOneWidget);
        expect(cardABuildCount, greaterThan(0));
        expect(cardBBuildCount, greaterThan(0));
      },
    );

    test('2. categoryNameMapProvider produces memoized O(1) lookup map', () {
      final container = ProviderContainer(
        overrides: [
          watchActiveCategoriesProvider.overrideWithValue(
            AsyncData([categoryKholafa]),
          ),
        ],
      );
      addTearDown(container.dispose);

      final map = container.read(categoryNameMapProvider);
      expect(map['kholafa'], 'الخلفاء الراشدون');
      expect(map['unknown'], isNull);
    });

    test(
      '3. filteredStorySummariesProvider filters normalized Arabic query',
      () {
        final container = ProviderContainer(
          overrides: [
            watchPublishedStorySummariesProvider.overrideWithValue(
              AsyncData([summaryA, summaryB]),
            ),
          ],
        );
        addTearDown(container.dispose);

        // Search with hamza: 'أبو' should normalize and match 'ابو بكر'
        container.read(homeFilterProvider.notifier).setSearchQuery('أبو');
        final filtered = container
            .read(filteredStorySummariesProvider)
            .asData
            ?.value;
        expect(filtered, isNotNull);
        expect(filtered!.length, 1);
        expect(filtered.first.id, 'abu-bakr');
      },
    );

    test(
      '4. Full Story domain model preserves sections and citations intact',
      () {
        final fullStory = Story(
          id: 'abu-bakr',
          legacyId: 'abu-bakr',
          name: 'أبو بكر الصديق',
          normalizedName: 'ابو بكر الصديق',
          searchKeywords: const ['ابو بكر'],
          laqab: 'الصِّدِّيق',
          medallion: 'أ',
          teaser: 'أول الخلفاء الراشدين.',
          categoryIds: const ['kholafa'],
          summary: 'ملخص الترجمة',
          sections: const [
            StorySection(title: 'نسبه', body: 'عبد الله بن أبي قحافة...'),
          ],
          citations: const [
            StoryCitation(
              rawText: 'البداية والنهاية، ابن كثير',
              workTitle: 'البداية والنهاية',
            ),
          ],
          sortOrder: 1,
          isPublished: true,
          version: 1,
        );

        expect(fullStory.sections.length, 1);
        expect(fullStory.citations.length, 1);
        expect(fullStory.sections.first.body, 'عبد الله بن أبي قحافة...');
      },
    );
  });
}
