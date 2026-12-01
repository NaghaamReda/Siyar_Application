import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/domain/learning_category.dart';

void main() {
  group('LearningCategory Domain Tests', () {
    test('1. Valid construction and field access', () {
      final category = LearningCategory(
        id: 'quran-stories',
        name: 'قصص القرآن',
        description: 'قصص وعبر للأطفال',
        sortOrder: 1,
        isActive: true,
      );

      expect(category.id, 'quran-stories');
      expect(category.name, 'قصص القرآن');
      expect(category.description, 'قصص وعبر للأطفال');
      expect(category.sortOrder, 1);
      expect(category.isActive, isTrue);
    });

    test('2. Value equality and hashCode', () {
      final cat1 = LearningCategory(
        id: 'sahaba-stories',
        name: 'قصص الصحابة',
        sortOrder: 2,
      );
      final cat2 = LearningCategory(
        id: 'sahaba-stories',
        name: 'قصص الصحابة',
        sortOrder: 2,
      );

      expect(cat1, equals(cat2));
      expect(cat1.hashCode, equals(cat2.hashCode));
    });

    test('3. copyWith updates fields correctly', () {
      final original = LearningCategory(
        id: 'test',
        name: 'اسم تجريبي',
        sortOrder: 1,
      );
      final updated = original.copyWith(name: 'اسم معدل', sortOrder: 5);

      expect(updated.id, 'test');
      expect(updated.name, 'اسم معدل');
      expect(updated.sortOrder, 5);
      expect(original.name, 'اسم تجريبي');
    });

    test('4. Validation: rejects empty ID', () {
      expect(
        () => LearningCategory(id: '', name: 'قصص'),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => LearningCategory(id: '   ', name: 'قصص'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('5. Validation: rejects empty name', () {
      expect(
        () => LearningCategory(id: 'quran', name: ''),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => LearningCategory(id: 'quran', name: '   '),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('6. Validation: rejects negative sortOrder', () {
      expect(
        () => LearningCategory(id: 'quran', name: 'قصص', sortOrder: -1),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('7. Seed categories catalog integrity', () {
      final seeds = LearningCategory.seedCategories;
      expect(seeds.length, 6);
      expect(seeds.map((c) => c.id).toSet().length, 6, reason: 'IDs must be unique');
      expect(seeds[0].name, 'قصص القرآن');
      expect(seeds[1].name, 'قصص الصحابة');
      expect(seeds[2].name, 'السيرة النبوية');
      expect(seeds[3].name, 'الآداب والأخلاق الإسلامية');
      expect(seeds[4].name, 'الفقه والعبادات');
      expect(seeds[5].name, 'أخرى');
    });
  });
}
