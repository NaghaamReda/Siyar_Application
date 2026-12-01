import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/utils/arabic_normalizer.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../bookmarks/domain/bookmark_repository.dart';
import '../../categories/domain/category.dart';
import '../../progress/domain/user_progress.dart';
import '../../quotes/domain/quote.dart';
import '../../stories/domain/story.dart';
import '../../stories/domain/story_summary.dart';

/// Available sorting strategies for companion biographies.

enum StorySortOption {
  /// Authentic curated classical sequence (1 to 127).
  sortOrder,

  /// Alphabetical Arabic sorting by companion name.
  alphabetical,
}

/// In-memory filter and search state for the Home Screen.
@immutable
class HomeFilterState {
  /// Raw search query input by the user.
  final String searchQuery;

  /// Selected canonical category ID, or null if showing all categories.
  final String? selectedCategoryId;

  /// Whether to filter and display only bookmarked / favorite stories.
  final bool showFavoritesOnly;

  /// Selected sorting option.
  final StorySortOption sortBy;

  const HomeFilterState({
    this.searchQuery = '',
    this.selectedCategoryId,
    this.showFavoritesOnly = false,
    this.sortBy = StorySortOption.sortOrder,
  });

  HomeFilterState copyWith({
    String? searchQuery,
    String? selectedCategoryId,
    bool clearCategory = false,
    bool? showFavoritesOnly,
    StorySortOption? sortBy,
  }) {
    return HomeFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      showFavoritesOnly: showFavoritesOnly ?? this.showFavoritesOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeFilterState &&
          runtimeType == other.runtimeType &&
          searchQuery == other.searchQuery &&
          selectedCategoryId == other.selectedCategoryId &&
          showFavoritesOnly == other.showFavoritesOnly &&
          sortBy == other.sortBy;

  @override
  int get hashCode =>
      Object.hash(searchQuery, selectedCategoryId, showFavoritesOnly, sortBy);
}

/// State notifier managing the interactive search and category filter.
class HomeFilterNotifier extends Notifier<HomeFilterState> {
  @override
  HomeFilterState build() => const HomeFilterState();

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void selectCategory(String? categoryId) {
    if (categoryId == null ||
        categoryId == 'all' ||
        categoryId == 'الكل' ||
        categoryId.trim().isEmpty) {
      state = state.copyWith(clearCategory: true);
    } else if (state.selectedCategoryId == categoryId) {
      // Toggle off if already selected
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategoryId: categoryId);
    }
  }

  void toggleFavorites() {
    state = state.copyWith(showFavoritesOnly: !state.showFavoritesOnly);
  }

  void toggleFavoritesOnly() => toggleFavorites();

  void setFavoritesOnly(bool value) {
    state = state.copyWith(showFavoritesOnly: value);
  }

  void setSortBy(StorySortOption option) {
    state = state.copyWith(sortBy: option);
  }

  void reset() {
    state = const HomeFilterState();
  }
}

/// Central provider for the Home filter state.
final homeFilterProvider =
    NotifierProvider<HomeFilterNotifier, HomeFilterState>(
      HomeFilterNotifier.new,
    );

/// Reactive stream of published companion biographies from the local offline-first repository.
final watchPublishedStoriesProvider = StreamProvider<List<Story>>((ref) {
  try {
    final storyRepo = ref.watch(storyRepositoryProvider);
    return storyRepo.watchPublishedStories();
  } catch (_) {
    return Stream.value(const <Story>[]);
  }
});

/// Reactive stream of published lightweight discovery projections ([StorySummary]) from the local offline-first repository.
final watchPublishedStorySummariesProvider = StreamProvider<List<StorySummary>>(
  (ref) {
    try {
      final storyRepo = ref.watch(storyRepositoryProvider);
      return storyRepo.watchPublishedStorySummaries();
    } catch (_) {
      return Stream.value(const <StorySummary>[]);
    }
  },
);

/// Reactive stream of active categories ordered by curated sortOrder.
final watchActiveCategoriesProvider = StreamProvider<List<Category>>((ref) {
  try {
    final categoryRepo = ref.watch(categoryRepositoryProvider);
    return categoryRepo.watchActiveCategories();
  } catch (_) {
    return Stream.value(const <Category>[]);
  }
});

/// Memoized map of category ID to Arabic display name for fast lookup.
final categoryNameMapProvider = Provider<Map<String, String>>((ref) {
  final catsAsync = ref.watch(watchActiveCategoriesProvider);
  final cats = catsAsync.asData?.value ?? const [];
  return {for (final c in cats) c.id: c.nameAr};
});

/// Provider for hero reflection quotes read from local content storage.
final homeQuotesProvider = FutureProvider<List<Quote>>((ref) async {
  try {
    final contentRepo = ref.watch(offlineFirstContentRepositoryProvider);
    return await contentRepo.getQuotes();
  } catch (_) {
    return const <Quote>[];
  }
});

/// Map of category ID to published story counts.
final categoryStoryCountsProvider = Provider<Map<String, int>>((ref) {
  final summaries = ref
      .watch(watchPublishedStorySummariesProvider)
      .asData
      ?.value;
  final List<dynamic> items;
  if (summaries != null && summaries.isNotEmpty) {
    items = summaries;
  } else {
    items = ref.watch(watchPublishedStoriesProvider).asData?.value ?? const [];
  }

  final counts = <String, int>{'all': items.length};
  for (final item in items) {
    for (final catId in item.categoryIds as List<String>) {
      counts[catId] = (counts[catId] ?? 0) + 1;
    }
  }
  return counts;
});

/// Count of current user's favorites/bookmarks.
final favoriteStoriesCountProvider = Provider<int>((ref) {
  final bookmarks =
      ref.watch(userBookmarksMapProvider).asData?.value ?? const <String>{};
  return bookmarks.length;
});

/// Derived provider producing the filtered, normalized, and sorted stories.
///
/// Invariant protections:
/// - Normalizes only the user's input query via [ArabicSearchNormalizer.normalize].
/// - Matches query against derived [Story.normalizedName], [Story.laqab], [Story.teaser], and [Story.searchKeywords].
/// - Historical source prose ([Story.name], [Story.teaser], etc.) is NEVER modified or normalized.
/// - Unsaved or draft stories ([Story.isPublished] == false) are strictly excluded.
final filteredStoriesProvider = Provider<AsyncValue<List<Story>>>((ref) {
  final storiesAsync = ref.watch(watchPublishedStoriesProvider);
  final filter = ref.watch(homeFilterProvider);
  final userBookmarks =
      ref.watch(userBookmarksMapProvider).asData?.value ?? const <String>{};

  return storiesAsync.whenData((stories) {
    final rawQuery = filter.searchQuery.trim();
    final normalizedQuery = ArabicSearchNormalizer.normalize(rawQuery);
    final queryTokens = normalizedQuery.isNotEmpty
        ? normalizedQuery.split(' ').where((t) => t.isNotEmpty).toList()
        : const <String>[];

    final filtered = stories.where((story) {
      // Must be published
      if (!story.isPublished) return false;

      // Favorites filter
      if (filter.showFavoritesOnly && !userBookmarks.contains(story.id)) {
        return false;
      }

      // Category filter
      if (filter.selectedCategoryId != null &&
          !story.categoryIds.contains(filter.selectedCategoryId)) {
        return false;
      }

      // Search filter adhering strictly to legacy js/main.js invariant
      if (normalizedQuery.isNotEmpty) {
        final nameNorm = story.normalizedName;
        final laqabNorm = ArabicSearchNormalizer.normalize(story.laqab);
        final teaserNorm = ArabicSearchNormalizer.normalize(story.teaser);
        final fullHaystack =
            '$nameNorm $laqabNorm $teaserNorm ${story.searchKeywords.join(" ")}';

        if (!fullHaystack.contains(normalizedQuery)) {
          if (queryTokens.isEmpty ||
              !queryTokens.every((token) => fullHaystack.contains(token))) {
            return false;
          }
        }
      }

      return true;
    }).toList();

    // Sorting
    switch (filter.sortBy) {
      case StorySortOption.sortOrder:
        filtered.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        break;
      case StorySortOption.alphabetical:
        filtered.sort((a, b) => a.name.compareTo(b.name));
        break;
    }

    return filtered;
  });
});

/// Derived provider producing the filtered, normalized, and sorted lightweight discovery projections ([StorySummary]).
///
/// Invariant protections:
/// - Normalizes only the user's input query via [ArabicSearchNormalizer.normalize].
/// - Matches query against derived [StorySummary.normalizedName], [StorySummary.laqab], [StorySummary.teaser], and [StorySummary.searchKeywords].
/// - Historical source prose ([StorySummary.name], [StorySummary.teaser], etc.) is NEVER modified or normalized.
/// - Unsaved or draft stories ([StorySummary.isPublished] == false) are strictly excluded.
final filteredStorySummariesProvider = Provider<AsyncValue<List<StorySummary>>>(
  (ref) {
    final summariesAsync = ref.watch(watchPublishedStorySummariesProvider);
    final filter = ref.watch(homeFilterProvider);
    final userBookmarks =
        ref.watch(userBookmarksMapProvider).asData?.value ?? const <String>{};

    return summariesAsync.whenData((stories) {
      final rawQuery = filter.searchQuery.trim();
      final normalizedQuery = ArabicSearchNormalizer.normalize(rawQuery);
      final queryTokens = normalizedQuery.isNotEmpty
          ? normalizedQuery.split(' ').where((t) => t.isNotEmpty).toList()
          : const <String>[];

      final filtered = stories.where((story) {
        // Must be published
        if (!story.isPublished) return false;

        // Favorites filter
        if (filter.showFavoritesOnly && !userBookmarks.contains(story.id)) {
          return false;
        }

        // Category filter
        if (filter.selectedCategoryId != null &&
            !story.categoryIds.contains(filter.selectedCategoryId)) {
          return false;
        }

        // Search filter adhering strictly to legacy js/main.js invariant
        if (normalizedQuery.isNotEmpty) {
          final nameNorm = story.normalizedName;
          final laqabNorm = ArabicSearchNormalizer.normalize(story.laqab);
          final teaserNorm = ArabicSearchNormalizer.normalize(story.teaser);
          final fullHaystack =
              '$nameNorm $laqabNorm $teaserNorm ${story.searchKeywords.join(" ")}';

          if (!fullHaystack.contains(normalizedQuery)) {
            if (queryTokens.isEmpty ||
                !queryTokens.every((token) => fullHaystack.contains(token))) {
              return false;
            }
          }
        }

        return true;
      }).toList();

      // Sorting
      switch (filter.sortBy) {
        case StorySortOption.sortOrder:
          filtered.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          break;
        case StorySortOption.alphabetical:
          filtered.sort((a, b) => a.name.compareTo(b.name));
          break;
      }

      return filtered;
    });
  },
);

/// Reactive set of bookmarked story IDs for the active user identity.
final userBookmarksMapProvider = StreamProvider<Set<String>>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  final user = authState.asData?.value;
  if (user == null) {
    return Stream.value(const <String>{});
  }

  try {
    final bookmarkRepo =
        ref.watch(progressRepositoryProvider) as BookmarkRepository;
    return bookmarkRepo
        .watchBookmarks(user.uid)
        .map((bookmarks) => bookmarks.map((b) => b.storyId).toSet());
  } catch (_) {
    return Stream.value(const <String>{});
  }
});

/// Reactive stream of all reading progress records for the active user identity.
final userProgressStreamProvider = StreamProvider<List<UserProgress>>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  final user = authState.asData?.value;
  if (user == null) {
    return Stream.value(const <UserProgress>[]);
  }

  try {
    final progressRepo = ref.watch(progressRepositoryProvider);
    return progressRepo.watchAllProgress(user.uid);
  } catch (_) {
    return Stream.value(const <UserProgress>[]);
  }
});

/// Reactive set of completed story IDs for the active user.
final userCompletedStoryIdsProvider = Provider<Set<String>>((ref) {
  final progressAsync = ref.watch(userProgressStreamProvider);
  final progressList = progressAsync.asData?.value ?? const [];
  return progressList.where((p) => p.isCompleted).map((p) => p.storyId).toSet();
});

/// Reactive list of completed progress records sorted by completion time descending.
final userCompletedProgressListProvider = Provider<List<UserProgress>>((ref) {
  final progressAsync = ref.watch(userProgressStreamProvider);
  final progressList = progressAsync.asData?.value ?? const [];
  final completed = progressList.where((p) => p.isCompleted).toList();
  completed.sort((a, b) {
    final aTime = a.completedAt ?? a.updatedAt;
    final bTime = b.completedAt ?? b.updatedAt;
    if (aTime == null && bTime == null) return 0;
    if (aTime == null) return 1;
    if (bTime == null) return -1;
    return bTime.compareTo(aTime);
  });
  return completed;
});

/// Reactive list of completed Story objects with full metadata for Reading History.
final completedStoriesProvider = FutureProvider<List<Story>>((ref) async {
  final completedProgress = ref.watch(userCompletedProgressListProvider);
  if (completedProgress.isEmpty) return const [];

  final storyRepo = ref.watch(storyRepositoryProvider);
  final List<Story> result = [];
  for (final prog in completedProgress) {
    final story = await storyRepo.getStoryById(prog.storyId);
    if (story != null && story.isPublished) {
      result.add(story);
    }
  }
  return result;
});

/// Provider for the active companion biography to continue reading.
///
/// Hardened Invariants:
/// - Scoped exclusively to active authenticated/guest UID.
/// - Reactively updates when user progress changes (immediately clears on story completion).
/// - Safely handles nullable [UserProgress.lastReadAt].
/// - Valid timestamps sort before nulls, breaking ties with [UserProgress.updatedAt].
/// - Stories marked unpublished ([Story.isPublished] == false) or deleted are excluded.
final continueReadingStoryProvider = FutureProvider<Story?>((ref) async {
  final authState = ref.watch(authStateChangesProvider);
  final user = authState.asData?.value;
  if (user == null) return null;

  try {
    final progressAsync = ref.watch(userProgressStreamProvider);
    final allProgress = progressAsync.asData?.value ??
        await ref.watch(progressRepositoryProvider).getAllProgress(user.uid);

    // Started and uncompleted progress items
    final uncompleted = allProgress
        .where((p) => p.isStarted && !p.isCompleted)
        .toList();
    if (uncompleted.isEmpty) return null;

    // Sort: non-null lastReadAt first (newest to oldest), fallback to updatedAt
    uncompleted.sort((a, b) {
      final aTime = a.lastReadAt ?? a.updatedAt;
      final bTime = b.lastReadAt ?? b.updatedAt;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return bTime.compareTo(aTime);
    });

    final storyRepo = ref.watch(storyRepositoryProvider);
    for (final item in uncompleted) {
      final story = await storyRepo.getStoryById(item.storyId);
      if (story != null && story.isPublished) {
        return story;
      }
    }
    return null;
  } catch (_) {
    return null;
  }
});

/// Reactive list of uncompleted progress records sorted by last reading activity descending.
final userUnfinishedProgressListProvider = Provider<List<UserProgress>>((ref) {
  final progressAsync = ref.watch(userProgressStreamProvider);
  final progressList = progressAsync.asData?.value ?? const [];
  final unfinished = progressList.where((p) => p.isStarted && !p.isCompleted).toList();
  unfinished.sort((a, b) {
    final aTime = a.lastReadAt ?? a.updatedAt;
    final bTime = b.lastReadAt ?? b.updatedAt;
    if (aTime == null && bTime == null) return 0;
    if (aTime == null) return 1;
    if (bTime == null) return -1;
    return bTime.compareTo(aTime);
  });
  return unfinished;
});

/// Reactive list of uncompleted Story objects with full metadata for Continue Reading full list.
final unfinishedStoriesProvider = FutureProvider<List<Story>>((ref) async {
  final unfinishedProgress = ref.watch(userUnfinishedProgressListProvider);
  if (unfinishedProgress.isEmpty) return const [];

  final storyRepo = ref.watch(storyRepositoryProvider);
  final List<Story> result = [];
  for (final prog in unfinishedProgress) {
    final story = await storyRepo.getStoryById(prog.storyId);
    if (story != null && story.isPublished) {
      result.add(story);
    }
  }
  return result;
});
