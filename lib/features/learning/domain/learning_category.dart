import 'package:flutter/foundation.dart';

/// Curated educational category for Children's Learning ("تعلم الأطفال").
@immutable
class LearningCategory {
  /// Canonical category token (e.g. `quran-stories`, `sahaba-stories`).
  final String id;

  /// Classical Arabic title (e.g. `قصص القرآن`).
  final String name;

  /// Explanatory description of the category content.
  final String? description;

  /// Presentation order within category catalog.
  final int sortOrder;

  /// Status flag for filtering active categories.
  final bool isActive;

  /// Creation timestamp.
  final DateTime? createdAt;

  /// Last modification timestamp.
  final DateTime? updatedAt;

  LearningCategory({
    required this.id,
    required this.name,
    this.description,
    this.sortOrder = 0,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Category ID cannot be empty');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Category name cannot be empty');
    }
    if (sortOrder < 0) {
      throw ArgumentError.value(
        sortOrder,
        'sortOrder',
        'Sort order cannot be negative',
      );
    }
  }

  /// Initial seed categories defined by product specification.
  static final List<LearningCategory> seedCategories = [
    LearningCategory(
      id: 'quran-stories',
      name: 'قصص القرآن',
      description: 'قصص وعبر مستخلصة من آيات القرآن الكريم بلغة ميسرة للأطفال',
      sortOrder: 1,
    ),
    LearningCategory(
      id: 'sahaba-stories',
      name: 'قصص الصحابة',
      description: 'مواقف وبطولات أصحاب النبي صلى الله عليه وسلم للاقتداء بهم',
      sortOrder: 2,
    ),
    LearningCategory(
      id: 'prophet-biography',
      name: 'السيرة النبوية',
      description: 'محطات مضيئة من حياة النبي الأكرم صلى الله عليه وسلم',
      sortOrder: 3,
    ),
    LearningCategory(
      id: 'manners-and-ethics',
      name: 'الآداب والأخلاق الإسلامية',
      description: 'قيم الصدق والأمانة وبر الوالدين وحسن الخلق',
      sortOrder: 4,
    ),
    LearningCategory(
      id: 'fiqh-and-worship',
      name: 'الفقه والعبادات',
      description: 'تعليم الطهارة والصلاة والعبادات بأسلوب مبسط وممتع',
      sortOrder: 5,
    ),
    LearningCategory(
      id: 'other',
      name: 'أخرى',
      description: 'مواضيع تعليمية وتربوية متنوعة للناشئة',
      sortOrder: 6,
    ),
  ];

  /// Arabic title alias for admin presentation.
  String get nameAr => name;

  /// Arabic description alias for admin presentation.
  String get descriptionAr => description ?? '';

  LearningCategory copyWith({
    String? id,
    String? name,
    String? description,
    int? sortOrder,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LearningCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LearningCategory &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          description == other.description &&
          sortOrder == other.sortOrder &&
          isActive == other.isActive &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    sortOrder,
    isActive,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'LearningCategory(id: $id, name: $name, sortOrder: $sortOrder, isActive: $isActive)';
}
