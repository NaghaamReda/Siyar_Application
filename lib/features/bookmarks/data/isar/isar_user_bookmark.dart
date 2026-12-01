import 'package:isar/isar.dart';

import '../../domain/user_bookmark.dart';

part 'isar_user_bookmark.g.dart';

/// Local offline persistence schema for user bookmarks.
///
/// Query patterns:
/// - (uid, storyId) unique bookmark check
/// - All bookmarks for a user ordered by creation time (`uid == uid sortByCreatedAtDesc()`)
@Collection()
class IsarUserBookmark {
  Id id = Isar.autoIncrement;

  /// User owner UID, with composite index on storyId ensuring uniqueness per user.
  @Index(composite: [CompositeIndex('storyId')], unique: true)
  late String uid;

  late String storyId;

  @Index()
  late DateTime createdAt;
}

class IsarUserBookmarkMapper {
  static IsarUserBookmark toIsar(String uid, UserBookmark b) {
    return IsarUserBookmark()
      ..uid = uid
      ..storyId = b.storyId
      ..createdAt = b.createdAt;
  }

  static UserBookmark toDomain(IsarUserBookmark b) {
    return UserBookmark(storyId: b.storyId, createdAt: b.createdAt);
  }
}
