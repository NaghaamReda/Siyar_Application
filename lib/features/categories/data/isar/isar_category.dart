import 'package:isar/isar.dart';

import '../../domain/category.dart';

part 'isar_category.g.dart';

/// Local offline persistence schema for categories.
@Collection()
class IsarCategory {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String categoryId;

  late String nameAr;
  late String descriptionAr;

  @Index()
  late int sortOrder;

  late int storyCount;
  late bool isActive;
  DateTime? updatedAt;
}

class IsarCategoryMapper {
  static IsarCategory toIsar(Category cat) {
    return IsarCategory()
      ..categoryId = cat.id
      ..nameAr = cat.nameAr
      ..descriptionAr = cat.descriptionAr
      ..sortOrder = cat.sortOrder
      ..storyCount = cat.storyCount
      ..isActive = cat.isActive
      ..updatedAt = cat.updatedAt;
  }

  static Category toDomain(IsarCategory isarCat) {
    return Category(
      id: isarCat.categoryId,
      nameAr: isarCat.nameAr,
      descriptionAr: isarCat.descriptionAr,
      sortOrder: isarCat.sortOrder,
      storyCount: isarCat.storyCount,
      isActive: isarCat.isActive,
      updatedAt: isarCat.updatedAt,
    );
  }
}
