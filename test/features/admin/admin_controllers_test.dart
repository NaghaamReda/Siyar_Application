import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/admin/domain/admin_exceptions.dart';
import 'package:siyar_al_sahaba/features/admin/presentation/admin_providers.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

import 'admin_domain_and_repository_test.dart';

void main() {
  group('Phase 06: Admin Riverpod State Notifiers', () {
    late FakeAdminContentRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeAdminContentRepository();

      fakeRepo.categories['kholafa'] = const Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'أئمة الهدى',
        sortOrder: 1,
        storyCount: 1,
      );

      fakeRepo.stories['abu-bakr'] = const Story(
        id: 'abu-bakr',
        legacyId: 'abu-bakr',
        name: 'أبو بكر الصديق',
        normalizedName: 'ابو بكر الصديق',
        searchKeywords: ['ابو', 'بكر'],
        medallion: 'أ',
        teaser: 'أول الخلفاء الراشدين',
        categoryIds: ['kholafa'],
        summary: 'خليفة رسول الله',
        sections: [StorySection(title: 'إسلامه', body: 'المتن التراثي الأصلي')],
        citations: [],
        sortOrder: 1,
        isPublished: true,
      );

      container = ProviderContainer(
        overrides: [
          adminRepositoryProvider.overrideWithValue(fakeRepo),
          adminActorProvider.overrideWithValue((
            uid: 'admin-uid-1',
            email: 'admin@siyar.local',
          )),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('1. adminMetricsProvider reads live data from repository', () async {
      final metrics = await container.read(adminMetricsProvider.future);
      expect(metrics.totalStories, 1);
      expect(metrics.publishedStories, 1);
      expect(metrics.draftStories, 0);
      expect(metrics.totalCategories, 1);
    });

    test(
      '2. adminStoriesProvider togglePublish changes state and updates metrics',
      () async {
        // Toggle publish to false
        await container
            .read(adminStoriesProvider.notifier)
            .togglePublish('abu-bakr', false);

        final stories = await container.read(adminStoriesProvider.future);
        expect(stories.first.isPublished, isFalse);

        final metrics = await container.read(adminMetricsProvider.future);
        expect(metrics.publishedStories, 0);
        expect(metrics.draftStories, 1);
      },
    );

    test('3. adminStoriesProvider saveStory blocks historical prose modifications without confirmation', () async {
      final existing = fakeRepo.stories['abu-bakr']!;
      final modified = existing.copyWith(
        sections: const [
          StorySection(title: 'إسلامه', body: 'تحريف غير معتمد للمتن'),
        ],
      );

      expect(
        () => container
            .read(adminStoriesProvider.notifier)
            .saveStory(modified, confirmHistoricalProseEdit: false),
        throwsA(isA<HistoricalProseProtectedException>()),
      );

      // With confirmation flag
      await container
          .read(adminStoriesProvider.notifier)
          .saveStory(modified, confirmHistoricalProseEdit: true);

      final stories = await container.read(adminStoriesProvider.future);
      expect(stories.first.sections.first.body, 'تحريف غير معتمد للمتن');
    });

    test('4. adminCategoriesProvider save and delete with referential integrity', () async {
      // New category
      const newCat = Category(
        id: 'new-cat',
        nameAr: 'تصنيف جديد',
        descriptionAr: 'شرح',
        sortOrder: 10,
        storyCount: 0,
      );

      await container
          .read(adminCategoriesProvider.notifier)
          .saveCategory(newCat);
      var cats = await container.read(adminCategoriesProvider.future);
      expect(cats.any((c) => c.id == 'new-cat'), isTrue);

      // Delete unused category succeeds
      await container
          .read(adminCategoriesProvider.notifier)
          .deleteCategory('new-cat');
      cats = await container.read(adminCategoriesProvider.future);
      expect(cats.any((c) => c.id == 'new-cat'), isFalse);

      // Delete category used by abu-bakr throws referential integrity exception
      expect(
        () => container
            .read(adminCategoriesProvider.notifier)
            .deleteCategory('kholafa'),
        throwsA(isA<ReferentialIntegrityException>()),
      );
    });

    test(
      '5. adminUserLookupProvider manages loading, data, and error states',
      () async {
        final notifier = container.read(adminUserLookupProvider.notifier);

        expect(container.read(adminUserLookupProvider).value, isNull);

        // Perform lookup
        await notifier.lookup('admin@siyar.local');
        final user = container.read(adminUserLookupProvider).value;
        expect(user, isNotNull);
        expect(user!['email'], 'admin@siyar.local');

        // Reset
        notifier.reset();
        expect(container.read(adminUserLookupProvider).value, isNull);

        // Failed lookup
        await notifier.lookup('unknown@user.com');
        expect(container.read(adminUserLookupProvider).hasError, isTrue);
      },
    );
  });
}
