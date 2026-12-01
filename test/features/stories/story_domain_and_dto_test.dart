import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:siyar_al_sahaba/core/utils/arabic_normalizer.dart';
import 'package:siyar_al_sahaba/core/utils/canonical_id_resolver.dart';
import 'package:siyar_al_sahaba/features/stories/data/firestore/story_dto.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_citation.dart';
import 'package:siyar_al_sahaba/features/stories/domain/story_section.dart';

void main() {
  group('Story Domain Model & Invariants', () {
    const section1 = StorySection(
      title: 'إسلامه',
      body: 'أسلم في مكة المكرمة مبكرًا.',
    );

    const citation1 = StoryCitation(
      rawText: '«السيرة النبوية» لابن هشام — قصة إسلامه.',
      workTitle: 'السيرة النبوية',
      author: 'ابن هشام',
      context: 'قصة إسلامه',
      refId: 'ref-01',
    );

    final story = Story(
      id: 'bura-a',
      legacyId: "bura'a",
      name: 'البراء بن مالك',
      normalizedName: 'البراء بن مالك',
      searchKeywords: const ['البراء', 'مالك', 'براء'],
      laqab: 'فارس اليمامة',
      medallion: 'ب',
      teaser: 'بطل معركة اليمامة وحديقة الموت.',
      categoryIds: const ['qadah', 'ansar'],
      summary: 'صحابي جليل من الأنصار، اشتهر بالشجاعة والإقدام.',
      sections: const [section1],
      citations: const [citation1],
      sortOrder: 41,
      isPublished: true,
      version: 1,
      audioUrl: null,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 2),
    );

    test('1. Value equality, copyWith, and immutability', () {
      final story2 = story.copyWith();
      expect(story, equals(story2));
      expect(story.hashCode, equals(story2.hashCode));

      final modified = story.copyWith(name: 'اسم معدل');
      expect(story, isNot(equals(modified)));
      expect(modified.id, story.id);
      expect(modified.sections.length, 1);
      expect(modified.citations.length, 1);
    });

    test('2. StoryCitation semantic structure preservation', () {
      expect(citation1.rawText, '«السيرة النبوية» لابن هشام — قصة إسلامه.');
      expect(citation1.workTitle, 'السيرة النبوية');
      expect(citation1.author, 'ابن هشام');
      expect(citation1.context, 'قصة إسلامه');
      expect(citation1.refId, 'ref-01');

      final citationCopy = citation1.copyWith();
      expect(citation1, equals(citationCopy));
      expect(citation1.hashCode, equals(citationCopy.hashCode));
    });

    test('3. Canonical and legacy ID resolution', () {
      // bura'a legacy alias resolves to bura-a canonical ID
      expect(CanonicalIdResolver.toCanonicalId("bura'a"), 'bura-a');
      expect(CanonicalIdResolver.toCanonicalId('bura-a'), 'bura-a');
      expect(CanonicalIdResolver.getLegacyIdOrSelf('bura-a'), "bura'a");
      expect(CanonicalIdResolver.isLegacyAlias("bura'a"), isTrue);
      expect(CanonicalIdResolver.isLegacyAlias('bura-a'), isFalse);

      // Normal canonical slug remains unchanged
      expect(CanonicalIdResolver.toCanonicalId('abu-bakr'), 'abu-bakr');
      expect(CanonicalIdResolver.getLegacyIdOrSelf('abu-bakr'), 'abu-bakr');
    });

    test('4. Arabic search normalizer matches Phase 00 specification', () {
      // Harakat, diacritics, and tatweel removal
      expect(
        ArabicSearchNormalizer.normalize('عُثْمَانُ بْنُ عَفَّانَ'),
        'عثمان بن عفان',
      );
      expect(ArabicSearchNormalizer.normalize('الـصِّـدِّيق'), 'الصديق');

      // Alef variants unification
      expect(
        ArabicSearchNormalizer.normalize('أبو إبراهيم آمن'),
        'ابو ابراهيم امن',
      );

      // Taa Marbuta & Yaa / Alef Maqsura unification
      expect(ArabicSearchNormalizer.normalize('خديجة الكبرى'), 'خديجه الكبري');

      // Keyword extraction removes single letters and deduplicates
      final keywords = ArabicSearchNormalizer.extractKeywords(
        'عمر بن الخطاب الفاروق عمر',
      );
      expect(keywords, containsAll(['عمر', 'بن', 'الخطاب', 'الفاروق']));
      expect(keywords.length, 4);
    });
  });

  group('Story Firestore DTO & Serialization', () {
    test('1. Full Story roundtrip to and from Firestore map', () {
      final original = Story(
        id: 'bura-a',
        legacyId: "bura'a",
        name: 'البراء بن مالك',
        normalizedName: 'البراء بن مالك',
        searchKeywords: const ['البراء', 'مالك'],
        laqab: 'بطل حديقة الموت',
        medallion: 'ب',
        teaser: 'فارس الأنصار.',
        categoryIds: const ['qadah', 'ansar'],
        summary: 'الموجز التاريخي...',
        sections: const [
          StorySection(title: 'المعركة', body: 'اقتحم الحديقة...'),
        ],
        citations: const [
          StoryCitation(
            rawText: '«سير أعلام النبلاء» للذهبي.',
            workTitle: 'سير أعلام النبلاء',
            author: 'الذهبي',
          ),
        ],
        sortOrder: 41,
        isPublished: true,
        version: 2,
        audioUrl: 'https://cdn.example.com/audio/bura-a.mp3',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 2),
      );

      final map = StoryDto.toMap(original);
      expect(map['id'], 'bura-a');
      expect(map['legacyId'], "bura'a");
      expect(map['audioUrl'], 'https://cdn.example.com/audio/bura-a.mp3');

      // Simulate Firestore deserialization with Timestamp fields
      final firestoreSimulatedMap = Map<String, dynamic>.from(map);
      firestoreSimulatedMap['createdAt'] = Timestamp.fromDate(
        original.createdAt!,
      );
      firestoreSimulatedMap['updatedAt'] = Timestamp.fromDate(
        original.updatedAt!,
      );

      final deserialized = StoryDto.fromMap(firestoreSimulatedMap, 'bura-a');
      expect(deserialized.id, original.id);
      expect(deserialized.legacyId, original.legacyId);
      expect(deserialized.name, original.name);
      expect(deserialized.audioUrl, original.audioUrl);
      expect(deserialized.sections.length, 1);
      expect(deserialized.sections.first.title, 'المعركة');
      expect(deserialized.citations.length, 1);
      expect(
        deserialized.citations.first.rawText,
        '«سير أعلام النبلاء» للذهبي.',
      );
      expect(deserialized.createdAt, original.createdAt);
      expect(deserialized.updatedAt, original.updatedAt);
    });

    test('2. Missing/null optional fields handled safely with defaults', () {
      final minimalData = <String, dynamic>{
        'name': 'الصحابي',
        // id missing: should take docId
        // legacyId missing: should resolve canonical
        // sections, citations missing: should default to empty list
        // isPublished missing: should default to true
        // version missing: should default to 1
      };

      final parsed = StoryDto.fromMap(minimalData, 'companion-slug');
      expect(parsed.id, 'companion-slug');
      expect(parsed.legacyId, 'companion-slug');
      expect(parsed.name, 'الصحابي');
      expect(parsed.sections, isEmpty);
      expect(parsed.citations, isEmpty);
      expect(parsed.isPublished, isTrue);
      expect(parsed.version, 1);
      expect(parsed.audioUrl, isNull);
      expect(parsed.laqab, isNull);
      expect(parsed.createdAt, isNull);
      expect(parsed.updatedAt, isNull);
    });

    test('3. Legacy string list citations support backward compatibility', () {
      final legacyData = <String, dynamic>{
        'id': 'omar',
        'citations': [
          '«صحيح البخاري» — فضائل عمر.',
          '«تاريخ دمشق» لابن عساكر.',
        ],
      };

      final parsed = StoryDto.fromMap(legacyData, 'omar');
      expect(parsed.citations.length, 2);
      expect(parsed.citations[0].rawText, '«صحيح البخاري» — فضائل عمر.');
      expect(parsed.citations[1].rawText, '«تاريخ دمشق» لابن عساكر.');
    });
  });
}
