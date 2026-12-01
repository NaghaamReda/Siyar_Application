import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/achievements/data/firestore/achievement_dto.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/achievement.dart';
import 'package:siyar_al_sahaba/features/achievements/domain/user_achievement.dart';
import 'package:siyar_al_sahaba/features/bookmarks/data/firestore/bookmark_dto.dart';
import 'package:siyar_al_sahaba/features/bookmarks/domain/user_bookmark.dart';
import 'package:siyar_al_sahaba/features/progress/data/firestore/user_progress_dto.dart';
import 'package:siyar_al_sahaba/features/progress/domain/user_progress.dart';

void main() {
  group('User Data & Progress Models Tests', () {
    test(
      '1. UserProgress equality, monotonic completion, and DTO roundtrip',
      () {
        final progress = UserProgress(
          storyId: 'bura-a',
          isStarted: true,
          isCompleted: true,
          scrollPercent: 1.0,
          lastReadAt: DateTime.utc(2026, 1, 1, 10, 0),
          completedAt: DateTime.utc(2026, 1, 1, 10, 30),
          updatedAt: DateTime.utc(2026, 1, 1, 10, 30),
        );

        final copy = progress.copyWith();
        expect(progress, equals(copy));

        // Monotonic guarantee: once isCompleted is true, updating scroll position keeps isCompleted=true
        final partialRead = progress.copyWith(scrollPercent: 0.4);
        expect(partialRead.isCompleted, isTrue);

        final map = UserProgressDto.toMap(progress);
        expect(map['storyId'], 'bura-a');
        expect(map['isCompleted'], isTrue);
        expect(map['scrollPercent'], 1.0);

        final simulatedFirestoreMap = Map<String, dynamic>.from(map);
        simulatedFirestoreMap['lastReadAt'] = Timestamp.fromDate(
          progress.lastReadAt!,
        );
        simulatedFirestoreMap['completedAt'] = Timestamp.fromDate(
          progress.completedAt!,
        );
        simulatedFirestoreMap['updatedAt'] = Timestamp.fromDate(
          progress.updatedAt!,
        );

        final parsed = UserProgressDto.fromMap(simulatedFirestoreMap, 'bura-a');
        expect(parsed.storyId, 'bura-a');
        expect(parsed.isCompleted, isTrue);
        expect(parsed.scrollPercent, 1.0);
        expect(parsed.completedAt, progress.completedAt);
      },
    );

    test('2. UserBookmark equality and DTO roundtrip', () {
      final bookmark = UserBookmark(
        storyId: 'omar',
        createdAt: DateTime.utc(2026, 1, 1, 12, 0),
      );

      final copy = bookmark.copyWith();
      expect(bookmark, equals(copy));

      final map = BookmarkDto.toMap(bookmark);
      expect(map['storyId'], 'omar');

      final simulatedMap = Map<String, dynamic>.from(map);
      simulatedMap['createdAt'] = Timestamp.fromDate(bookmark.createdAt);

      final parsed = BookmarkDto.fromMap(simulatedMap, 'omar');
      expect(parsed.storyId, 'omar');
      expect(parsed.createdAt, bookmark.createdAt);
    });

    test('3. Achievement and UserAchievement DTO roundtrip', () {
      const achievement = Achievement(
        id: 'kholafa_complete',
        titleAr: 'خلفاء الهدى',
        descriptionAr: 'قراءة سير الخلفاء الأربعة كاملة.',
        badgeIcon: 'kholafa_badge',
        targetValue: 4,
        sortOrder: 1,
      );

      final achMap = AchievementDto.toMap(achievement);
      expect(achMap['id'], 'kholafa_complete');
      expect(achMap['targetValue'], 4);

      final parsedAch = AchievementDto.fromMap(achMap, 'kholafa_complete');
      expect(parsedAch.id, 'kholafa_complete');
      expect(parsedAch.titleAr, 'خلفاء الهدى');

      final userAch = UserAchievement(
        achievementId: 'kholafa_complete',
        isUnlocked: true,
        unlockedAt: DateTime.utc(2026, 1, 2),
        progressValue: 4,
        targetValue: 4,
      );

      final uMap = UserAchievementDto.toMap(userAch);
      expect(uMap['achievementId'], 'kholafa_complete');
      expect(uMap['isUnlocked'], isTrue);

      final simulatedUMap = Map<String, dynamic>.from(uMap);
      simulatedUMap['unlockedAt'] = Timestamp.fromDate(userAch.unlockedAt!);

      final parsedUAch = UserAchievementDto.fromMap(
        simulatedUMap,
        'kholafa_complete',
      );
      expect(parsedUAch.achievementId, 'kholafa_complete');
      expect(parsedUAch.isUnlocked, isTrue);
      expect(parsedUAch.progressValue, 4);
    });
  });
}
