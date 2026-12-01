import 'package:isar/isar.dart';

import '../../features/achievements/data/isar/isar_achievement.dart';
import '../../features/bookmarks/data/isar/isar_user_bookmark.dart';
import '../../features/categories/data/isar/isar_category.dart';
import '../../features/content/data/isar/isar_content_models.dart';
import '../../features/learning/data/isar/isar_user_learning_progress.dart';
import '../../features/progress/data/isar/isar_user_progress.dart';
import '../../features/stories/data/isar/isar_story.dart';
import 'isar/isar_sync_metadata.dart';
import 'isar/isar_sync_queue_item.dart';

/// Central service managing the local Isar database lifecycle.
///
/// Serves as the Single Source of Truth (SSOT) for mobile presentation and offline reads.
class IsarDatabaseService {
  static const String defaultDbName = 'siyar_db';
  static Isar? _sharedIsar;
  Isar? _isar;

  IsarDatabaseService([this._isar]);

  /// Returns whether the database instance is open and accessible.
  bool get isOpen {
    final instance = _isar ?? _sharedIsar ?? Isar.getInstance(defaultDbName);
    return instance != null && instance.isOpen;
  }

  /// Returns active Isar instance or throws if not initialized.
  Isar get isar {
    final instance = _isar ?? _sharedIsar ?? Isar.getInstance(defaultDbName);
    if (instance == null) {
      throw StateError('Isar database is not opened. Call open() first.');
    }
    return instance;
  }

  /// Clears the static shared instance reference (useful for testing teardowns).
  static void resetSharedInstance() {
    _sharedIsar = null;
  }

  /// Opens the Isar database in the provided directory.
  Future<Isar> open({
    required String directory,
    String name = defaultDbName,
  }) async {
    if (_isar != null && _isar!.isOpen) {
      _sharedIsar = _isar;
      return _isar!;
    }

    final existing = Isar.getInstance(name);
    if (existing != null && existing.isOpen) {
      _isar = existing;
      _sharedIsar = existing;
      return _isar!;
    }

    _isar = await Isar.open(
      [
        IsarStorySchema,
        IsarCategorySchema,
        IsarTimelineEventSchema,
        IsarReferenceWorkSchema,
        IsarWisdomArticleSchema,
        IsarQuoteSchema,
        IsarUserProgressSchema,
        IsarUserBookmarkSchema,
        IsarSyncQueueItemSchema,
        IsarSyncMetadataSchema,
        IsarAchievementSchema,
        IsarUserAchievementSchema,
        IsarUserLearningProgressSchema,
      ],
      directory: directory,
      name: name,
      inspector: false,
    );
    _sharedIsar = _isar;

    return _isar!;
  }

  /// Closes the active Isar instance.
  Future<void> close() async {
    final target = _isar ?? _sharedIsar;
    if (target != null && target.isOpen) {
      await target.close();
      _isar = null;
      _sharedIsar = null;
    }
  }
}
