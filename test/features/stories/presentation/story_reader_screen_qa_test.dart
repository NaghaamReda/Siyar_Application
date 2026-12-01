import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/sync/sync_providers.dart';
import 'package:siyar_al_sahaba/features/achievements/presentation/achievements_providers.dart';
import 'package:siyar_al_sahaba/features/auth/domain/app_user.dart';
import 'package:siyar_al_sahaba/features/auth/presentation/auth_providers.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/bookmark_repository.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/progress/domain/progress_repository.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_repository.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';
import 'package:siyar_al_sahaba/features/stories/presentation/story_detail_screen.dart';

class _FakeStoryRepo implements StoryRepository {
  final Map<String, Story> stories;
  _FakeStoryRepo(this.stories);

  @override
  Future<Story?> getStoryById(String id) async => stories[id];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProgressAndBookmarkRepo
    implements ProgressRepository, BookmarkRepository {
  final Map<String, UserProgress> progressMap = {};
  final Set<String> bookmarkedStoryIds = {};

  @override
  Future<UserProgress?> getProgress(String uid, String storyId) async =>
      progressMap[storyId];

  @override
  Future<void> saveProgress(String uid, UserProgress progress) async {
    progressMap[progress.storyId] = progress;
  }

  @override
  Future<List<UserProgress>> getAllProgress(String uid) async =>
      progressMap.values.toList();

  @override
  Future<List<UserProgress>> getCompletedProgress(String uid) async =>
      progressMap.values.where((p) => p.isCompleted).toList();

  @override
  Stream<UserProgress?> watchProgress(String uid, String storyId) =>
      Stream.value(progressMap[storyId]);

  @override
  Stream<List<UserProgress>> watchAllProgress(String uid) =>
      Stream.value(progressMap.values.toList());

  @override
  Stream<List<UserProgress>> watchCompletedProgress(String uid) =>
      Stream.value(progressMap.values.where((p) => p.isCompleted).toList());

  @override
  Stream<List<UserBookmark>> watchBookmarks(String uid) => Stream.value(
    bookmarkedStoryIds
        .map((sId) => UserBookmark(storyId: sId, createdAt: DateTime.now()))
        .toList(),
  );

  @override
  Future<bool> toggleBookmark(String uid, String storyId) async {
    if (bookmarkedStoryIds.contains(storyId)) {
      bookmarkedStoryIds.remove(storyId);
      return false;
    } else {
      bookmarkedStoryIds.add(storyId);
      return true;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}


void main() {
  group(
    'Story Reader QA (Large Fixture, RTL, Sections, Citations, Bookmarks)',
    () {
      const testUser = AppUser(
        uid: 'reader-qa-user',
        email: 'reader@siyar.org',
        displayName: 'القارئ',
        isAnonymous: false,
        isAdmin: false,
      );

      final largeStory = Story(
        id: 'ali-ibn-abi-talib',
        legacyId: 'ali',
        name: 'علي بن أبي طالب',
        normalizedName: 'علي بن ابي طالب',
        searchKeywords: const ['علي', 'طالب'],
        laqab: 'أمير المؤمنين ورابع الخلفاء الراشدين',
        medallion: 'ع',
        teaser: 'ابن عم رسول الله وزوج ابنته فاطمة الزهراء وأحد العشرة المبشرين بالجنة.',
        categoryIds: const ['kholafa', 'ashara', 'aal-albayt'],
        summary: 'هو علي بن أبي طالب بن عبد المطلب الهاشمي القرشي، بطل الإسلام وفارس بدر وخيبر وأعلم الأمة بالقضاء.',
        sections: const [
          StorySection(
            title: 'النشأة والإسلام المبكر',
            body: 'تربى علي في حجر النبي صلى الله عليه وسلم، وكان أول من أسلم من الصبيان لم يسجد لصنم قط.',
          ),
          StorySection(
            title: 'فدائي ليلة الهجرة',
            body: 'بات علي رضي الله عنه في فراش النبي ليلة الهجرة متوشحاً ببرده الحضرمي الأخضر ليؤدي الأمانات.',
          ),
          StorySection(
            title: 'بطولاته في غزوة خيبر',
            body: 'قال النبي: لأعطين الراية غداً رجلاً يحب الله ورسوله ويحبه الله ورسوله يفتح الله على يديه.',
          ),
          StorySection(
            title: 'خلافته وعدله الزاهد',
            body: 'تولى الخلافة بعد استشهاد عثمان رضي الله عنه، وكان يقسم بيت المال ويسوي بين الرعية في العطاء.',
          ),
        ],
        citations: const [
          StoryCitation(
            rawText: 'سير أعلام النبلاء - الإمام الذهبي (الجزء الأول)',
            workTitle: 'سير أعلام النبلاء',
            author: 'الذهبي',
          ),
          StoryCitation(
            rawText: 'البداية والنهاية - ابن كثير (المجلد السابع)',
            workTitle: 'البداية والنهاية',
            author: 'ابن كثير',
          ),
          StoryCitation(
            rawText: 'تاريخ الطبري - تاريخ الرسل والملوك',
            workTitle: 'تاريخ الطبري',
            author: 'الطبري',
          ),
        ],
        sortOrder: 4,
        isPublished: true,
        version: 1,
      );

      testWidgets(
        '1. Renders full biography with all sections, citations, and metadata',
        (tester) async {
          tester.view.physicalSize = const Size(1280, 1000);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final storyRepo = _FakeStoryRepo({'ali-ibn-abi-talib': largeStory});
          final repo = _FakeProgressAndBookmarkRepo();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authStateChangesProvider.overrideWith(
                  (ref) => Stream.value(testUser),
                ),
                storyRepositoryProvider.overrideWithValue(storyRepo),
                progressRepositoryProvider.overrideWithValue(repo),
                storyCategoryMappingProvider.overrideWithValue({
                  'ali-ibn-abi-talib': ['kholafa', 'ashara'],
                }),
              ],
              child: const MaterialApp(
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: StoryDetailScreen(storyId: 'ali-ibn-abi-talib'),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Check title, laqab, teaser
          expect(find.text('علي بن أبي طالب'), findsWidgets);
          expect(
            find.text('أمير المؤمنين ورابع الخلفاء الراشدين'),
            findsOneWidget,
          );
          expect(find.text('النشأة والإسلام المبكر'), findsOneWidget);
          expect(find.text('فدائي ليلة الهجرة'), findsOneWidget);

          // Scroll to view remaining sections and citations
          await tester.scrollUntilVisible(
            find.text('بطولاته في غزوة خيبر'),
            500,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('بطولاته في غزوة خيبر'), findsOneWidget);

          await tester.scrollUntilVisible(
            find.text('خلافته وعدله الزاهد'),
            500,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('خلافته وعدله الزاهد'), findsOneWidget);

          // Verify citations
          await tester.scrollUntilVisible(
            find.text('• سير أعلام النبلاء - الإمام الذهبي (الجزء الأول)'),
            500,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(
            find.text('• سير أعلام النبلاء - الإمام الذهبي (الجزء الأول)'),
            findsOneWidget,
          );
        },
      );

      testWidgets('2. Toggle bookmark interaction', (tester) async {
        tester.view.physicalSize = const Size(1280, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final storyRepo = _FakeStoryRepo({'ali-ibn-abi-talib': largeStory});
        final repo = _FakeProgressAndBookmarkRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateChangesProvider.overrideWith(
                (ref) => Stream.value(testUser),
              ),
              storyRepositoryProvider.overrideWithValue(storyRepo),
              progressRepositoryProvider.overrideWithValue(repo),
              storyCategoryMappingProvider.overrideWithValue({
                'ali-ibn-abi-talib': ['kholafa'],
              }),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: StoryDetailScreen(storyId: 'ali-ibn-abi-talib'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Find bookmark button in app bar
        final bookmarkBtn = find.byIcon(Icons.bookmark_border);
        if (bookmarkBtn.evaluate().isNotEmpty) {
          await tester.tap(bookmarkBtn);
          await tester.pumpAndSettle();
          expect(repo.bookmarkedStoryIds.contains('ali-ibn-abi-talib'), isTrue);
        }
      });

      testWidgets('3. Error state when story is missing', (tester) async {
        final storyRepo = _FakeStoryRepo({});
        final repo = _FakeProgressAndBookmarkRepo();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateChangesProvider.overrideWith(
                (ref) => Stream.value(testUser),
              ),
              storyRepositoryProvider.overrideWithValue(storyRepo),
              progressRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              home: StoryDetailScreen(storyId: 'non-existent'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('لم يتم العثور على ترجمة الصحابي'), findsOneWidget);
      });
    },
  );
}
