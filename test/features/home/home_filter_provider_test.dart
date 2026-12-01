import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/home/presentation/home_providers.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

void main() {
  group('Phase 08: Arabic Search Normalization & Non-Mutation Tests', () {
    const citation = StoryCitation(rawText: 'المصدر التاريخي');
    const section = StorySection(title: 'إسلامه', body: 'نص إسلامه المبارك.');

    final s1 = Story(
      id: 'abu-bakr',
      legacyId: 'abu-bakr',
      name: 'أبو بكرٍ الصِّدِّيق',
      normalizedName: 'ابو بكر الصديق',
      searchKeywords: const ['ابو', 'بكر', 'الصديق', 'عتيق'],
      laqab: 'الصديق',
      medallion: 'أ',
      teaser: 'أول الخلفاء الراشدين ورفيق النبي في الهجرة.',
      categoryIds: const ['kholafa', 'muhajir'],
      summary: 'مقدمة الصديق',
      sections: const [section],
      citations: const [citation],
      sortOrder: 1,
      isPublished: true,
      version: 1,
    );

    final s2 = Story(
      id: 'umar',
      legacyId: 'umar',
      name: 'عُمَرُ بنُ الخطَّاب',
      normalizedName: 'عمر بن الخطاب',
      searchKeywords: const ['عمر', 'الخطاب', 'الفاروق'],
      laqab: 'الفاروق',
      medallion: 'ع',
      teaser: 'ثاني الخلفاء الراشدين قاهر كسرى وقيصر.',
      categoryIds: const ['kholafa', 'muhajir'],
      summary: 'مقدمة عمر',
      sections: const [section],
      citations: const [citation],
      sortOrder: 2,
      isPublished: true,
      version: 1,
    );

    final s3 = Story(
      id: 'fatima',
      legacyId: 'fatima',
      name: 'فَاطِمَةُ الزَّهْرَاء',
      normalizedName: 'فاطمه الزهراء',
      searchKeywords: const ['فاطمه', 'الزهراء', 'بنت', 'محمد'],
      laqab: 'سيدة نساء العالمين',
      medallion: 'ف',
      teaser: 'سيدة نساء أهل الجنة وبنت المصطفى صلى الله عليه وسلم.',
      categoryIds: const ['nisaa'],
      summary: 'مقدمة فاطمة',
      sections: const [section],
      citations: const [citation],
      sortOrder: 5,
      isPublished: true,
      version: 1,
    );

    final sDraft = Story(
      id: 'draft-companion',
      legacyId: 'draft-companion',
      name: 'مسودة لم تنشر',
      normalizedName: 'مسوده لم تنشر',
      searchKeywords: const ['مسوده'],
      medallion: 'م',
      teaser: 'مسودة لا يجب ظهورها',
      categoryIds: const ['kholafa'],
      summary: '',
      sections: const [],
      citations: const [],
      sortOrder: 99,
      isPublished: false, // Draft / unpublished
      version: 1,
    );

    final catKholafa = Category(
      id: 'kholafa',
      nameAr: 'الخلفاء الراشدون',
      descriptionAr: 'الخلفاء الأربعة',
      sortOrder: 1,
      storyCount: 4,
    );

    final catNisaa = Category(
      id: 'nisaa',
      nameAr: 'النساء',
      descriptionAr: 'صحابيات جليلات',
      sortOrder: 6,
      storyCount: 27,
    );

    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          watchPublishedStoriesProvider.overrideWithValue(
            AsyncData([s1, s2, s3, sDraft]),
          ),
          watchActiveCategoriesProvider.overrideWithValue(
            AsyncData([catKholafa, catNisaa]),
          ),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('1. Query-only normalization matches without mutating source prose', () {
      // Search with tashkeel / diacritics: "عُمَرُ"
      container.read(homeFilterProvider.notifier).setSearchQuery('عُمَرُ');
      final result = container.read(filteredStoriesProvider).asData?.value;

      expect(result, isNotNull);
      expect(result!.length, 1);
      final matched = result.first;
      expect(matched.id, 'umar');

      // CRITICAL INVARIANT: The authentic source prose is completely UNTOUCHED
      expect(matched.name, 'عُمَرُ بنُ الخطَّاب');
      expect(matched.teaser, 'ثاني الخلفاء الراشدين قاهر كسرى وقيصر.');
      expect(matched.sections.first.body, 'نص إسلامه المبارك.');
    });

    test('2. Alef normalization matches variants (أ / إ / آ -> ا)', () {
      // Search with bare alef "ابو بكر"
      container.read(homeFilterProvider.notifier).setSearchQuery('ابو بكر');
      final result = container.read(filteredStoriesProvider).asData?.value;

      expect(result, isNotNull);
      expect(result!.length, 1);
      expect(result.first.id, 'abu-bakr');
      expect(result.first.name, 'أبو بكرٍ الصِّدِّيق'); // Preserved
    });

    test('3. Taa Marbuta normalization matches (ة -> ه)', () {
      // Search with haa "فاطمه"
      container.read(homeFilterProvider.notifier).setSearchQuery('فاطمه');
      final result = container.read(filteredStoriesProvider).asData?.value;

      expect(result, isNotNull);
      expect(result!.length, 1);
      expect(result.first.id, 'fatima');
      expect(result.first.name, 'فَاطِمَةُ الزَّهْرَاء'); // Preserved
    });

    test('4. Category filtering returns exact members and respects unpublished flag', () {
      container.read(homeFilterProvider.notifier).selectCategory('kholafa');
      final result = container.read(filteredStoriesProvider).asData?.value;

      expect(result, isNotNull);
      // s1 and s2 are kholafa; sDraft also has kholafa but isPublished == false
      expect(result!.length, 2);
      expect(result.map((s) => s.id), containsAll(['abu-bakr', 'umar']));
      expect(result.map((s) => s.id), isNot(contains('draft-companion')));
    });

    test('5. Compound filtering: Category AND Search query', () {
      // Select kholafa category
      container.read(homeFilterProvider.notifier).selectCategory('kholafa');
      // Search for "عمر"
      container.read(homeFilterProvider.notifier).setSearchQuery('عمر');

      final result = container.read(filteredStoriesProvider).asData?.value;
      expect(result, isNotNull);
      expect(result!.length, 1);
      expect(result.first.id, 'umar');

      // Search for "فاطمة" inside kholafa category -> should return empty
      container.read(homeFilterProvider.notifier).setSearchQuery('فاطمة');
      final emptyResult = container.read(filteredStoriesProvider).asData?.value;
      expect(emptyResult, isNotNull);
      expect(emptyResult!.isEmpty, isTrue);
    });

    test('6. Reset restores all published stories', () {
      container.read(homeFilterProvider.notifier).selectCategory('nisaa');
      container.read(homeFilterProvider.notifier).setSearchQuery('غير موجود');
      expect(
        container.read(filteredStoriesProvider).asData?.value.isEmpty,
        isTrue,
      );

      container.read(homeFilterProvider.notifier).reset();
      final restored = container.read(filteredStoriesProvider).asData?.value;
      expect(restored, isNotNull);
      expect(restored!.length, 3); // s1, s2, s3 (sDraft excluded)
    });

    test('7. StorySortOption: curated sortOrder vs alphabetical', () {
      // Default sortOrder: abu-bakr (1), umar (2), fatima (5)
      container
          .read(homeFilterProvider.notifier)
          .setSortBy(StorySortOption.sortOrder);
      final bySort = container.read(filteredStoriesProvider).asData!.value;
      expect(bySort[0].id, 'abu-bakr');
      expect(bySort[1].id, 'umar');
      expect(bySort[2].id, 'fatima');

      // Alphabetical: abu-bakr (أبو...), umar (عُمَر...), fatima (فَاطِمَة...)
      container
          .read(homeFilterProvider.notifier)
          .setSortBy(StorySortOption.alphabetical);
      final byAlpha = container.read(filteredStoriesProvider).asData!.value;
      expect(byAlpha[0].id, 'abu-bakr');
      expect(byAlpha[1].id, 'umar');
      expect(byAlpha[2].id, 'fatima');
    });

    test('8. Category story counts computed accurately', () {
      final counts = container.read(categoryStoryCountsProvider);
      expect(counts['all'], 4); // all 4 including draft in raw stream
      expect(counts['kholafa'], 3); // s1, s2, sDraft
      expect(counts['nisaa'], 1);
      expect(counts['muhajir'], 2);
    });

    test('9. Category All bug: selectCategory(null) clears filter and restores all stories', () {
      // 1. Select specific category
      container.read(homeFilterProvider.notifier).selectCategory('kholafa');
      expect(container.read(homeFilterProvider).selectedCategoryId, 'kholafa');
      expect(container.read(filteredStoriesProvider).asData?.value.length, 2);

      // 2. Select 'All' via null (as done by "الكل" chip)
      container.read(homeFilterProvider.notifier).selectCategory(null);
      expect(container.read(homeFilterProvider).selectedCategoryId, isNull);
      expect(container.read(filteredStoriesProvider).asData?.value.length, 3);
    });

    test('10. Semantic All identifiers ("all", "الكل") clear category filter', () {
      container.read(homeFilterProvider.notifier).selectCategory('nisaa');
      expect(container.read(homeFilterProvider).selectedCategoryId, 'nisaa');
      expect(container.read(filteredStoriesProvider).asData?.value.length, 1);

      // Select via 'all'
      container.read(homeFilterProvider.notifier).selectCategory('all');
      expect(container.read(homeFilterProvider).selectedCategoryId, isNull);
      expect(container.read(filteredStoriesProvider).asData?.value.length, 3);

      // Select another category
      container.read(homeFilterProvider.notifier).selectCategory('kholafa');
      expect(container.read(homeFilterProvider).selectedCategoryId, 'kholafa');

      // Select via 'الكل'
      container.read(homeFilterProvider.notifier).selectCategory('الكل');
      expect(container.read(homeFilterProvider).selectedCategoryId, isNull);
      expect(container.read(filteredStoriesProvider).asData?.value.length, 3);
    });

    test('11. Category A -> Category B -> All -> Category A transitions maintain reactive consistency', () {
      final notifier = container.read(homeFilterProvider.notifier);

      // A: kholafa
      notifier.selectCategory('kholafa');
      expect(container.read(filteredStoriesProvider).asData?.value.length, 2);

      // B: nisaa
      notifier.selectCategory('nisaa');
      expect(container.read(filteredStoriesProvider).asData?.value.length, 1);

      // All: null
      notifier.selectCategory(null);
      expect(container.read(filteredStoriesProvider).asData?.value.length, 3);

      // A: kholafa
      notifier.selectCategory('kholafa');
      expect(container.read(filteredStoriesProvider).asData?.value.length, 2);

      // Toggle off kholafa by tapping same category again
      notifier.selectCategory('kholafa');
      expect(container.read(homeFilterProvider).selectedCategoryId, isNull);
      expect(container.read(filteredStoriesProvider).asData?.value.length, 3);
    });
  });
}
