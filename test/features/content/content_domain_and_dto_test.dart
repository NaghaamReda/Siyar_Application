import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/features/categories/data/firestore/category_dto.dart';
import 'package:siyar_al_sahaba/features/categories/domain/category.dart';
import 'package:siyar_al_sahaba/features/quotes/data/firestore/quote_dto.dart';
import 'package:siyar_al_sahaba/features/quotes/domain/quote.dart';
import 'package:siyar_al_sahaba/features/references/data/firestore/reference_work_dto.dart';
import 'package:siyar_al_sahaba/features/references/domain/reference_work.dart';
import 'package:siyar_al_sahaba/features/timeline/data/firestore/timeline_event_dto.dart';
import 'package:siyar_al_sahaba/features/timeline/domain/timeline_event.dart';
import 'package:siyar_al_sahaba/features/wisdom/data/firestore/wisdom_article_dto.dart';
import 'package:siyar_al_sahaba/features/wisdom/domain/wisdom_article.dart';

void main() {
  group('Content Models & DTO Tests', () {
    test('1. Category equality, storyCount semantics, and DTO roundtrip', () {
      final category = Category(
        id: 'kholafa',
        nameAr: 'الخلفاء الراشدون',
        descriptionAr: 'أئمة الهدى وقادة الأمة الأربعة.',
        sortOrder: 1,
        storyCount: 4, // Curated catalog metadata reflecting the 4 Rightly Guided Caliphs
        isActive: true,
        updatedAt: DateTime.utc(2026, 1, 1),
      );

      final copy = category.copyWith();
      expect(category, equals(copy));
      expect(category.hashCode, equals(copy.hashCode));
      expect(category.storyCount, 4);

      final map = CategoryDto.toMap(category);
      expect(map['id'], 'kholafa');
      expect(map['storyCount'], 4);

      final simulatedFirestoreMap = Map<String, dynamic>.from(map);
      simulatedFirestoreMap['updatedAt'] = Timestamp.fromDate(
        category.updatedAt!,
      );

      final parsed = CategoryDto.fromMap(simulatedFirestoreMap, 'kholafa');
      expect(parsed.id, category.id);
      expect(parsed.nameAr, category.nameAr);
      expect(parsed.storyCount, 4);
      expect(parsed.updatedAt, category.updatedAt);
    });

    test('2. TimelineEvent equality and DTO roundtrip', () {
      final event = TimelineEvent(
        id: 'event-01',
        yearCE: 610,
        yearAH: null,
        badge: '٦١٠م',
        datetimeTag: '0610',
        title: 'نزولُ الوحي',
        description: 'نزل جبريل عليه السلام بالنبي ﷺ في غار حراء.',
        sortOrder: 1,
        updatedAt: DateTime.utc(2026, 1, 1),
      );

      final copy = event.copyWith();
      expect(event, equals(copy));

      final map = TimelineEventDto.toMap(event);
      expect(map['id'], 'event-01');
      expect(map['yearCE'], 610);
      expect(map['yearAH'], isNull);

      final simulatedFirestoreMap = Map<String, dynamic>.from(map);
      simulatedFirestoreMap['updatedAt'] = Timestamp.fromDate(event.updatedAt!);

      final parsed = TimelineEventDto.fromMap(
        simulatedFirestoreMap,
        'event-01',
      );
      expect(parsed.id, 'event-01');
      expect(parsed.yearCE, 610);
      expect(parsed.yearAH, isNull);
      expect(parsed.badge, '٦١٠م');
    });

    test('3. ReferenceWork equality and DTO roundtrip', () {
      final ref = ReferenceWork(
        id: 'ref-01',
        title: 'السِّيرة النبوية',
        author: 'ابن هشام عبد الملك',
        deathYear: 'ت ٢١٨هـ',
        deathYearAH: 218,
        sortOrder: 1,
        updatedAt: DateTime.utc(2026, 1, 1),
      );

      final copy = ref.copyWith();
      expect(ref, equals(copy));

      final map = ReferenceWorkDto.toMap(ref);
      expect(map['deathYearAH'], 218);

      final simulatedFirestoreMap = Map<String, dynamic>.from(map);
      simulatedFirestoreMap['updatedAt'] = Timestamp.fromDate(ref.updatedAt!);

      final parsed = ReferenceWorkDto.fromMap(simulatedFirestoreMap, 'ref-01');
      expect(parsed.id, 'ref-01');
      expect(parsed.title, 'السِّيرة النبوية');
      expect(parsed.deathYearAH, 218);
    });

    test('4. WisdomArticle equality and DTO roundtrip', () {
      final wisdom = WisdomArticle(
        id: 'wisdom-01',
        numberBadge: '١',
        title: 'الثباتُ على الحق',
        body: 'ثبت الصحابةُ على دينهم وما يُرغِبهم العذابُ ولا الفتنة.',
        sortOrder: 1,
        updatedAt: DateTime.utc(2026, 1, 1),
      );

      final copy = wisdom.copyWith();
      expect(wisdom, equals(copy));

      final map = WisdomArticleDto.toMap(wisdom);
      final simulatedFirestoreMap = Map<String, dynamic>.from(map);
      simulatedFirestoreMap['updatedAt'] = Timestamp.fromDate(
        wisdom.updatedAt!,
      );

      final parsed = WisdomArticleDto.fromMap(
        simulatedFirestoreMap,
        'wisdom-01',
      );
      expect(parsed.id, 'wisdom-01');
      expect(parsed.numberBadge, '١');
      expect(parsed.title, 'الثباتُ على الحق');
    });

    test('5. Quote equality and DTO roundtrip', () {
      final quote = Quote(
        id: 'quote-01',
        text: '«خِيَارُكُمْ قَرْنِي، ثُمَّ الَّذِينَ يَلُونَهُمْ»',
        source: 'متفق عليه — البخاري ومسلم',
        sortOrder: 1,
        updatedAt: DateTime.utc(2026, 1, 1),
      );

      final copy = quote.copyWith();
      expect(quote, equals(copy));

      final map = QuoteDto.toMap(quote);
      final simulatedFirestoreMap = Map<String, dynamic>.from(map);
      simulatedFirestoreMap['updatedAt'] = Timestamp.fromDate(quote.updatedAt!);

      final parsed = QuoteDto.fromMap(simulatedFirestoreMap, 'quote-01');
      expect(parsed.id, 'quote-01');
      expect(parsed.text, contains('خِيَارُكُمْ قَرْنِي'));
      expect(parsed.source, 'متفق عليه — البخاري ومسلم');
    });
  });
}
