import 'story.dart';
import 'story_summary.dart';

/// Abstract contract for retrieving and synchronizing biography stories.
abstract class StoryRepository {
  /// Fetches published stories ordered chronologically/curated by [Story.sortOrder].
  Future<List<Story>> getPublishedStories({int? limit, int? offset});

  /// Fetches published lightweight discovery projections ([StorySummary]) without heavy prose/sections/citations.
  Future<List<StorySummary>> getPublishedStorySummaries({
    int? limit,
    int? offset,
  });

  /// Fetches published stories filtered by category token (e.g. `kholafa`).
  Future<List<Story>> getStoriesByCategory(String categoryId);

  /// Retrieves a single story by canonical ID or legacy alias (`bura-a` or `bura'a`).
  Future<Story?> getStoryById(String idOrLegacy);

  /// Performs delta-query check for stories modified after [sinceTimestamp].
  Future<List<Story>> getStoriesUpdatedSince(
    DateTime sinceTimestamp, {
    int limit = 150,
  });

  /// Real-time stream of published stories.
  Stream<List<Story>> watchPublishedStories();

  /// Real-time stream of published lightweight discovery projections ([StorySummary]).
  Stream<List<StorySummary>> watchPublishedStorySummaries();
}
