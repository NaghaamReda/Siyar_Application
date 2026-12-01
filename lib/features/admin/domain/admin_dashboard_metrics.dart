import 'package:flutter/foundation.dart';

/// Aggregated live metrics for the Admin Dashboard overview.
/// Computed dynamically from live backend collections (never hard-coded).
@immutable
class AdminDashboardMetrics {
  final int totalStories;
  final int publishedStories;
  final int draftStories;
  final int totalCategories;
  final int totalQuotes;
  final int totalWisdom;
  final int totalTimeline;
  final int totalReferences;
  final int totalAchievements;
  final int totalUsers;
  final DateTime lastCalculatedAt;

  const AdminDashboardMetrics({
    required this.totalStories,
    required this.publishedStories,
    required this.draftStories,
    required this.totalCategories,
    required this.totalQuotes,
    required this.totalWisdom,
    required this.totalTimeline,
    required this.totalReferences,
    required this.totalAchievements,
    required this.totalUsers,
    required this.lastCalculatedAt,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdminDashboardMetrics &&
          runtimeType == other.runtimeType &&
          totalStories == other.totalStories &&
          publishedStories == other.publishedStories &&
          draftStories == other.draftStories &&
          totalCategories == other.totalCategories &&
          totalQuotes == other.totalQuotes &&
          totalWisdom == other.totalWisdom &&
          totalTimeline == other.totalTimeline &&
          totalReferences == other.totalReferences &&
          totalAchievements == other.totalAchievements &&
          totalUsers == other.totalUsers &&
          lastCalculatedAt == other.lastCalculatedAt;

  @override
  int get hashCode => Object.hash(
    totalStories,
    publishedStories,
    draftStories,
    totalCategories,
    totalQuotes,
    totalWisdom,
    totalTimeline,
    totalReferences,
    totalAchievements,
    totalUsers,
    lastCalculatedAt,
  );
}
