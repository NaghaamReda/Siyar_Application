// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'isar_user_learning_progress.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetIsarUserLearningProgressCollection on Isar {
  IsarCollection<IsarUserLearningProgress> get isarUserLearningProgress =>
      this.collection();
}

const IsarUserLearningProgressSchema = CollectionSchema(
  name: r'IsarUserLearningProgress',
  id: 6731114882082065618,
  properties: {
    r'attemptsCount': PropertySchema(
      id: 0,
      name: r'attemptsCount',
      type: IsarType.long,
    ),
    r'bestScore': PropertySchema(
      id: 1,
      name: r'bestScore',
      type: IsarType.long,
    ),
    r'isQuizCompleted': PropertySchema(
      id: 2,
      name: r'isQuizCompleted',
      type: IsarType.bool,
    ),
    r'isVideoCompleted': PropertySchema(
      id: 3,
      name: r'isVideoCompleted',
      type: IsarType.bool,
    ),
    r'latestScore': PropertySchema(
      id: 4,
      name: r'latestScore',
      type: IsarType.long,
    ),
    r'lessonId': PropertySchema(
      id: 5,
      name: r'lessonId',
      type: IsarType.string,
    ),
    r'quizCompletedAt': PropertySchema(
      id: 6,
      name: r'quizCompletedAt',
      type: IsarType.dateTime,
    ),
    r'quizStarted': PropertySchema(
      id: 7,
      name: r'quizStarted',
      type: IsarType.bool,
    ),
    r'uid': PropertySchema(
      id: 8,
      name: r'uid',
      type: IsarType.string,
    ),
    r'updatedAt': PropertySchema(
      id: 9,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
    r'videoCompletedAt': PropertySchema(
      id: 10,
      name: r'videoCompletedAt',
      type: IsarType.dateTime,
    )
  },
  estimateSize: _isarUserLearningProgressEstimateSize,
  serialize: _isarUserLearningProgressSerialize,
  deserialize: _isarUserLearningProgressDeserialize,
  deserializeProp: _isarUserLearningProgressDeserializeProp,
  idName: r'id',
  indexes: {
    r'uid_lessonId': IndexSchema(
      id: -4293842814204618219,
      name: r'uid_lessonId',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'uid',
          type: IndexType.hash,
          caseSensitive: true,
        ),
        IndexPropertySchema(
          name: r'lessonId',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'isVideoCompleted': IndexSchema(
      id: 2304247847032517712,
      name: r'isVideoCompleted',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'isVideoCompleted',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    ),
    r'isQuizCompleted': IndexSchema(
      id: -1390888150314090279,
      name: r'isQuizCompleted',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'isQuizCompleted',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    ),
    r'updatedAt': IndexSchema(
      id: -6238191080293565125,
      name: r'updatedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'updatedAt',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _isarUserLearningProgressGetId,
  getLinks: _isarUserLearningProgressGetLinks,
  attach: _isarUserLearningProgressAttach,
  version: '3.1.0+1',
);

int _isarUserLearningProgressEstimateSize(
  IsarUserLearningProgress object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.lessonId.length * 3;
  bytesCount += 3 + object.uid.length * 3;
  return bytesCount;
}

void _isarUserLearningProgressSerialize(
  IsarUserLearningProgress object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.attemptsCount);
  writer.writeLong(offsets[1], object.bestScore);
  writer.writeBool(offsets[2], object.isQuizCompleted);
  writer.writeBool(offsets[3], object.isVideoCompleted);
  writer.writeLong(offsets[4], object.latestScore);
  writer.writeString(offsets[5], object.lessonId);
  writer.writeDateTime(offsets[6], object.quizCompletedAt);
  writer.writeBool(offsets[7], object.quizStarted);
  writer.writeString(offsets[8], object.uid);
  writer.writeDateTime(offsets[9], object.updatedAt);
  writer.writeDateTime(offsets[10], object.videoCompletedAt);
}

IsarUserLearningProgress _isarUserLearningProgressDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = IsarUserLearningProgress();
  object.attemptsCount = reader.readLong(offsets[0]);
  object.bestScore = reader.readLongOrNull(offsets[1]);
  object.id = id;
  object.isQuizCompleted = reader.readBool(offsets[2]);
  object.isVideoCompleted = reader.readBool(offsets[3]);
  object.latestScore = reader.readLongOrNull(offsets[4]);
  object.lessonId = reader.readString(offsets[5]);
  object.quizCompletedAt = reader.readDateTimeOrNull(offsets[6]);
  object.quizStarted = reader.readBool(offsets[7]);
  object.uid = reader.readString(offsets[8]);
  object.updatedAt = reader.readDateTimeOrNull(offsets[9]);
  object.videoCompletedAt = reader.readDateTimeOrNull(offsets[10]);
  return object;
}

P _isarUserLearningProgressDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readLongOrNull(offset)) as P;
    case 2:
      return (reader.readBool(offset)) as P;
    case 3:
      return (reader.readBool(offset)) as P;
    case 4:
      return (reader.readLongOrNull(offset)) as P;
    case 5:
      return (reader.readString(offset)) as P;
    case 6:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 7:
      return (reader.readBool(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 10:
      return (reader.readDateTimeOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _isarUserLearningProgressGetId(IsarUserLearningProgress object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _isarUserLearningProgressGetLinks(
    IsarUserLearningProgress object) {
  return [];
}

void _isarUserLearningProgressAttach(
    IsarCollection<dynamic> col, Id id, IsarUserLearningProgress object) {
  object.id = id;
}

extension IsarUserLearningProgressByIndex
    on IsarCollection<IsarUserLearningProgress> {
  Future<IsarUserLearningProgress?> getByUidLessonId(
      String uid, String lessonId) {
    return getByIndex(r'uid_lessonId', [uid, lessonId]);
  }

  IsarUserLearningProgress? getByUidLessonIdSync(String uid, String lessonId) {
    return getByIndexSync(r'uid_lessonId', [uid, lessonId]);
  }

  Future<bool> deleteByUidLessonId(String uid, String lessonId) {
    return deleteByIndex(r'uid_lessonId', [uid, lessonId]);
  }

  bool deleteByUidLessonIdSync(String uid, String lessonId) {
    return deleteByIndexSync(r'uid_lessonId', [uid, lessonId]);
  }

  Future<List<IsarUserLearningProgress?>> getAllByUidLessonId(
      List<String> uidValues, List<String> lessonIdValues) {
    final len = uidValues.length;
    assert(lessonIdValues.length == len,
        'All index values must have the same length');
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([uidValues[i], lessonIdValues[i]]);
    }

    return getAllByIndex(r'uid_lessonId', values);
  }

  List<IsarUserLearningProgress?> getAllByUidLessonIdSync(
      List<String> uidValues, List<String> lessonIdValues) {
    final len = uidValues.length;
    assert(lessonIdValues.length == len,
        'All index values must have the same length');
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([uidValues[i], lessonIdValues[i]]);
    }

    return getAllByIndexSync(r'uid_lessonId', values);
  }

  Future<int> deleteAllByUidLessonId(
      List<String> uidValues, List<String> lessonIdValues) {
    final len = uidValues.length;
    assert(lessonIdValues.length == len,
        'All index values must have the same length');
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([uidValues[i], lessonIdValues[i]]);
    }

    return deleteAllByIndex(r'uid_lessonId', values);
  }

  int deleteAllByUidLessonIdSync(
      List<String> uidValues, List<String> lessonIdValues) {
    final len = uidValues.length;
    assert(lessonIdValues.length == len,
        'All index values must have the same length');
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([uidValues[i], lessonIdValues[i]]);
    }

    return deleteAllByIndexSync(r'uid_lessonId', values);
  }

  Future<Id> putByUidLessonId(IsarUserLearningProgress object) {
    return putByIndex(r'uid_lessonId', object);
  }

  Id putByUidLessonIdSync(IsarUserLearningProgress object,
      {bool saveLinks = true}) {
    return putByIndexSync(r'uid_lessonId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByUidLessonId(List<IsarUserLearningProgress> objects) {
    return putAllByIndex(r'uid_lessonId', objects);
  }

  List<Id> putAllByUidLessonIdSync(List<IsarUserLearningProgress> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'uid_lessonId', objects, saveLinks: saveLinks);
  }
}

extension IsarUserLearningProgressQueryWhereSort on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QWhere> {
  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterWhere>
      anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterWhere>
      anyIsVideoCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'isVideoCompleted'),
      );
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterWhere>
      anyIsQuizCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'isQuizCompleted'),
      );
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterWhere>
      anyUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'updatedAt'),
      );
    });
  }
}

extension IsarUserLearningProgressQueryWhere on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QWhereClause> {
  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> uidEqualToAnyLessonId(String uid) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'uid_lessonId',
        value: [uid],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> uidNotEqualToAnyLessonId(String uid) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [],
              upper: [uid],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [uid],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [uid],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [],
              upper: [uid],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> uidLessonIdEqualTo(String uid, String lessonId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'uid_lessonId',
        value: [uid, lessonId],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
          QAfterWhereClause>
      uidEqualToLessonIdNotEqualTo(String uid, String lessonId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [uid],
              upper: [uid, lessonId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [uid, lessonId],
              includeLower: false,
              upper: [uid],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [uid, lessonId],
              includeLower: false,
              upper: [uid],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'uid_lessonId',
              lower: [uid],
              upper: [uid, lessonId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> isVideoCompletedEqualTo(bool isVideoCompleted) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'isVideoCompleted',
        value: [isVideoCompleted],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> isVideoCompletedNotEqualTo(bool isVideoCompleted) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isVideoCompleted',
              lower: [],
              upper: [isVideoCompleted],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isVideoCompleted',
              lower: [isVideoCompleted],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isVideoCompleted',
              lower: [isVideoCompleted],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isVideoCompleted',
              lower: [],
              upper: [isVideoCompleted],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> isQuizCompletedEqualTo(bool isQuizCompleted) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'isQuizCompleted',
        value: [isQuizCompleted],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> isQuizCompletedNotEqualTo(bool isQuizCompleted) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isQuizCompleted',
              lower: [],
              upper: [isQuizCompleted],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isQuizCompleted',
              lower: [isQuizCompleted],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isQuizCompleted',
              lower: [isQuizCompleted],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'isQuizCompleted',
              lower: [],
              upper: [isQuizCompleted],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> updatedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'updatedAt',
        value: [null],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> updatedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'updatedAt',
        lower: [null],
        includeLower: false,
        upper: [],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> updatedAtEqualTo(DateTime? updatedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'updatedAt',
        value: [updatedAt],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> updatedAtNotEqualTo(DateTime? updatedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'updatedAt',
              lower: [],
              upper: [updatedAt],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'updatedAt',
              lower: [updatedAt],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'updatedAt',
              lower: [updatedAt],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'updatedAt',
              lower: [],
              upper: [updatedAt],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> updatedAtGreaterThan(
    DateTime? updatedAt, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'updatedAt',
        lower: [updatedAt],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> updatedAtLessThan(
    DateTime? updatedAt, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'updatedAt',
        lower: [],
        upper: [updatedAt],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterWhereClause> updatedAtBetween(
    DateTime? lowerUpdatedAt,
    DateTime? upperUpdatedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'updatedAt',
        lower: [lowerUpdatedAt],
        includeLower: includeLower,
        upper: [upperUpdatedAt],
        includeUpper: includeUpper,
      ));
    });
  }
}

extension IsarUserLearningProgressQueryFilter on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QFilterCondition> {
  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> attemptsCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'attemptsCount',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> attemptsCountGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'attemptsCount',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> attemptsCountLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'attemptsCount',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> attemptsCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'attemptsCount',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> bestScoreIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'bestScore',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> bestScoreIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'bestScore',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> bestScoreEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'bestScore',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> bestScoreGreaterThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'bestScore',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> bestScoreLessThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'bestScore',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> bestScoreBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'bestScore',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> isQuizCompletedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isQuizCompleted',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> isVideoCompletedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isVideoCompleted',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> latestScoreIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'latestScore',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> latestScoreIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'latestScore',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> latestScoreEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'latestScore',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> latestScoreGreaterThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'latestScore',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> latestScoreLessThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'latestScore',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> latestScoreBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'latestScore',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lessonId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lessonId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lessonId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lessonId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'lessonId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'lessonId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
          QAfterFilterCondition>
      lessonIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'lessonId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
          QAfterFilterCondition>
      lessonIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'lessonId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lessonId',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> lessonIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'lessonId',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> quizCompletedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'quizCompletedAt',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> quizCompletedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'quizCompletedAt',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> quizCompletedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'quizCompletedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> quizCompletedAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'quizCompletedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> quizCompletedAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'quizCompletedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> quizCompletedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'quizCompletedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> quizStartedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'quizStarted',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'uid',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'uid',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'uid',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'uid',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'uid',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'uid',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
          QAfterFilterCondition>
      uidContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'uid',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
          QAfterFilterCondition>
      uidMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'uid',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'uid',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> uidIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'uid',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> updatedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'updatedAt',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> updatedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'updatedAt',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> updatedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> updatedAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> updatedAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> updatedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'updatedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> videoCompletedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'videoCompletedAt',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> videoCompletedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'videoCompletedAt',
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> videoCompletedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'videoCompletedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> videoCompletedAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'videoCompletedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> videoCompletedAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'videoCompletedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress,
      QAfterFilterCondition> videoCompletedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'videoCompletedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }
}

extension IsarUserLearningProgressQueryObject on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QFilterCondition> {}

extension IsarUserLearningProgressQueryLinks on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QFilterCondition> {}

extension IsarUserLearningProgressQuerySortBy on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QSortBy> {
  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByAttemptsCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attemptsCount', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByAttemptsCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attemptsCount', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByBestScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'bestScore', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByBestScoreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'bestScore', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByIsQuizCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isQuizCompleted', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByIsQuizCompletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isQuizCompleted', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByIsVideoCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isVideoCompleted', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByIsVideoCompletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isVideoCompleted', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByLatestScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'latestScore', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByLatestScoreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'latestScore', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByLessonId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lessonId', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByLessonIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lessonId', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByQuizCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizCompletedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByQuizCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizCompletedAt', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByQuizStarted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizStarted', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByQuizStartedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizStarted', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'uid', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'uid', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByVideoCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'videoCompletedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      sortByVideoCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'videoCompletedAt', Sort.desc);
    });
  }
}

extension IsarUserLearningProgressQuerySortThenBy on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QSortThenBy> {
  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByAttemptsCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attemptsCount', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByAttemptsCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'attemptsCount', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByBestScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'bestScore', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByBestScoreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'bestScore', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByIsQuizCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isQuizCompleted', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByIsQuizCompletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isQuizCompleted', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByIsVideoCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isVideoCompleted', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByIsVideoCompletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isVideoCompleted', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByLatestScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'latestScore', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByLatestScoreDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'latestScore', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByLessonId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lessonId', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByLessonIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lessonId', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByQuizCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizCompletedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByQuizCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizCompletedAt', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByQuizStarted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizStarted', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByQuizStartedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quizStarted', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'uid', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'uid', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByVideoCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'videoCompletedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QAfterSortBy>
      thenByVideoCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'videoCompletedAt', Sort.desc);
    });
  }
}

extension IsarUserLearningProgressQueryWhereDistinct on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QDistinct> {
  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByAttemptsCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'attemptsCount');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByBestScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'bestScore');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByIsQuizCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isQuizCompleted');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByIsVideoCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isVideoCompleted');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByLatestScore() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'latestScore');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByLessonId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lessonId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByQuizCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'quizCompletedAt');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByQuizStarted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'quizStarted');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByUid({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'uid', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }

  QueryBuilder<IsarUserLearningProgress, IsarUserLearningProgress, QDistinct>
      distinctByVideoCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'videoCompletedAt');
    });
  }
}

extension IsarUserLearningProgressQueryProperty on QueryBuilder<
    IsarUserLearningProgress, IsarUserLearningProgress, QQueryProperty> {
  QueryBuilder<IsarUserLearningProgress, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<IsarUserLearningProgress, int, QQueryOperations>
      attemptsCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'attemptsCount');
    });
  }

  QueryBuilder<IsarUserLearningProgress, int?, QQueryOperations>
      bestScoreProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'bestScore');
    });
  }

  QueryBuilder<IsarUserLearningProgress, bool, QQueryOperations>
      isQuizCompletedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isQuizCompleted');
    });
  }

  QueryBuilder<IsarUserLearningProgress, bool, QQueryOperations>
      isVideoCompletedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isVideoCompleted');
    });
  }

  QueryBuilder<IsarUserLearningProgress, int?, QQueryOperations>
      latestScoreProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'latestScore');
    });
  }

  QueryBuilder<IsarUserLearningProgress, String, QQueryOperations>
      lessonIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lessonId');
    });
  }

  QueryBuilder<IsarUserLearningProgress, DateTime?, QQueryOperations>
      quizCompletedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'quizCompletedAt');
    });
  }

  QueryBuilder<IsarUserLearningProgress, bool, QQueryOperations>
      quizStartedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'quizStarted');
    });
  }

  QueryBuilder<IsarUserLearningProgress, String, QQueryOperations>
      uidProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'uid');
    });
  }

  QueryBuilder<IsarUserLearningProgress, DateTime?, QQueryOperations>
      updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }

  QueryBuilder<IsarUserLearningProgress, DateTime?, QQueryOperations>
      videoCompletedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'videoCompletedAt');
    });
  }
}
