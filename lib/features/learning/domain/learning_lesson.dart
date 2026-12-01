import 'package:flutter/foundation.dart';

/// Educational video lesson entity for Children's Learning ("تعلم الأطفال").
@immutable
class LearningLesson {
  /// Canonical lesson identifier (e.g. `prophet-youth`, `surah-al-fatiha`).
  final String id;

  /// Classical Arabic title of the lesson.
  final String title;

  /// Optional explanatory summary of what the child will learn.
  final String? description;

  /// Reference to parent [LearningCategory.id].
  final String categoryId;

  /// Minimum recommended age (e.g. 5).
  final int ageMin;

  /// Maximum recommended age (e.g. 12).
  final int ageMax;

  /// Canonical 11-character YouTube video identifier (e.g. `dQw4w9WgXcQ`).
  final String youtubeVideoId;

  /// Optional preserved original YouTube URL (for display/reference).
  final String? youtubeUrl;

  /// Optional thumbnail image URL for preview cards.
  final String? thumbnailUrl;

  /// Optional video duration in seconds.
  final int? durationSeconds;

  /// Presentation order within category.
  final int sortOrder;

  /// Publication status: drafts are visible only to Admins, published to children.
  final bool isPublished;

  /// Optional reference to linked [LearningQuiz.id].
  final String? quizId;

  /// Creation timestamp.
  final DateTime? createdAt;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  LearningLesson({
    required this.id,
    required this.title,
    this.description,
    required this.categoryId,
    required this.ageMin,
    required this.ageMax,
    required this.youtubeVideoId,
    this.youtubeUrl,
    this.thumbnailUrl,
    this.durationSeconds,
    this.sortOrder = 0,
    this.isPublished = false,
    this.quizId,
    this.createdAt,
    this.updatedAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Lesson ID cannot be empty');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'Lesson title cannot be empty');
    }
    if (categoryId.trim().isEmpty) {
      throw ArgumentError.value(
        categoryId,
        'categoryId',
        'Category ID cannot be empty',
      );
    }
    if (ageMin <= 0) {
      throw ArgumentError.value(
        ageMin,
        'ageMin',
        'Minimum age must be greater than 0',
      );
    }
    if (ageMax < ageMin) {
      throw ArgumentError.value(
        ageMax,
        'ageMax',
        'Maximum age ($ageMax) cannot be less than minimum age ($ageMin)',
      );
    }
    if (youtubeVideoId.trim().isEmpty) {
      throw ArgumentError.value(
        youtubeVideoId,
        'youtubeVideoId',
        'YouTube video ID cannot be empty',
      );
    }
    if (sortOrder < 0) {
      throw ArgumentError.value(
        sortOrder,
        'sortOrder',
        'Sort order cannot be negative',
      );
    }
    if (durationSeconds != null && durationSeconds! < 0) {
      throw ArgumentError.value(
        durationSeconds,
        'durationSeconds',
        'Duration cannot be negative',
      );
    }
  }

  /// Formatted age range display for UI (e.g. `6-10 سنوات`).
  String get ageRangeDisplay => '$ageMin–$ageMax سنة';

  LearningLesson copyWith({
    String? id,
    String? title,
    String? description,
    String? categoryId,
    int? ageMin,
    int? ageMax,
    String? youtubeVideoId,
    String? youtubeUrl,
    String? thumbnailUrl,
    int? durationSeconds,
    int? sortOrder,
    bool? isPublished,
    String? quizId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LearningLesson(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      ageMin: ageMin ?? this.ageMin,
      ageMax: ageMax ?? this.ageMax,
      youtubeVideoId: youtubeVideoId ?? this.youtubeVideoId,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      sortOrder: sortOrder ?? this.sortOrder,
      isPublished: isPublished ?? this.isPublished,
      quizId: quizId ?? this.quizId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LearningLesson &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          description == other.description &&
          categoryId == other.categoryId &&
          ageMin == other.ageMin &&
          ageMax == other.ageMax &&
          youtubeVideoId == other.youtubeVideoId &&
          youtubeUrl == other.youtubeUrl &&
          thumbnailUrl == other.thumbnailUrl &&
          durationSeconds == other.durationSeconds &&
          sortOrder == other.sortOrder &&
          isPublished == other.isPublished &&
          quizId == other.quizId &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    categoryId,
    ageMin,
    ageMax,
    youtubeVideoId,
    youtubeUrl,
    thumbnailUrl,
    durationSeconds,
    sortOrder,
    isPublished,
    quizId,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'LearningLesson(id: $id, title: $title, categoryId: $categoryId, isPublished: $isPublished, age: $ageMin-$ageMax)';
}
