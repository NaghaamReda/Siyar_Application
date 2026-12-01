import 'user_bookmark.dart';

/// Abstract contract for managing user bookmarks.
abstract class BookmarkRepository {
  /// Checks whether a specific biography is bookmarked by the user.
  Future<bool> isBookmarked(String uid, String storyId);

  /// Retrieves all bookmarks for the specified user ordered by creation time descending.
  Future<List<UserBookmark>> getAllBookmarks(String uid);

  /// Toggles a bookmark: saves if not present, removes if present. Returns new state.
  Future<bool> toggleBookmark(String uid, String storyId);

  /// Removes a bookmark.
  Future<void> removeBookmark(String uid, String storyId);

  /// Stream of bookmarks for the user.
  Stream<List<UserBookmark>> watchBookmarks(String uid);
}
