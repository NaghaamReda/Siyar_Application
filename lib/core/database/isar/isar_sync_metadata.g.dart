// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'isar_sync_metadata.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetIsarSyncMetadataCollection on Isar {
  IsarCollection<IsarSyncMetadata> get isarSyncMetadatas => this.collection();
}

const IsarSyncMetadataSchema = CollectionSchema(
  name: r'IsarSyncMetadata',
  id: -1374620793392739843,
  properties: {
    r'collectionKey': PropertySchema(
      id: 0,
      name: r'collectionKey',
      type: IsarType.string,
    ),
    r'isInitialSyncComplete': PropertySchema(
      id: 1,
      name: r'isInitialSyncComplete',
      type: IsarType.bool,
    ),
    r'lastSyncedAt': PropertySchema(
      id: 2,
      name: r'lastSyncedAt',
      type: IsarType.dateTime,
    ),
    r'lastSyncedDocId': PropertySchema(
      id: 3,
      name: r'lastSyncedDocId',
      type: IsarType.string,
    ),
    r'recordCount': PropertySchema(
      id: 4,
      name: r'recordCount',
      type: IsarType.long,
    )
  },
  estimateSize: _isarSyncMetadataEstimateSize,
  serialize: _isarSyncMetadataSerialize,
  deserialize: _isarSyncMetadataDeserialize,
  deserializeProp: _isarSyncMetadataDeserializeProp,
  idName: r'id',
  indexes: {
    r'collectionKey': IndexSchema(
      id: -2418710487871352835,
      name: r'collectionKey',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'collectionKey',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _isarSyncMetadataGetId,
  getLinks: _isarSyncMetadataGetLinks,
  attach: _isarSyncMetadataAttach,
  version: '3.1.0+1',
);

int _isarSyncMetadataEstimateSize(
  IsarSyncMetadata object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.collectionKey.length * 3;
  {
    final value = object.lastSyncedDocId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _isarSyncMetadataSerialize(
  IsarSyncMetadata object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.collectionKey);
  writer.writeBool(offsets[1], object.isInitialSyncComplete);
  writer.writeDateTime(offsets[2], object.lastSyncedAt);
  writer.writeString(offsets[3], object.lastSyncedDocId);
  writer.writeLong(offsets[4], object.recordCount);
}

IsarSyncMetadata _isarSyncMetadataDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = IsarSyncMetadata();
  object.collectionKey = reader.readString(offsets[0]);
  object.id = id;
  object.isInitialSyncComplete = reader.readBool(offsets[1]);
  object.lastSyncedAt = reader.readDateTime(offsets[2]);
  object.lastSyncedDocId = reader.readStringOrNull(offsets[3]);
  object.recordCount = reader.readLongOrNull(offsets[4]);
  return object;
}

P _isarSyncMetadataDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readString(offset)) as P;
    case 1:
      return (reader.readBool(offset)) as P;
    case 2:
      return (reader.readDateTime(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readLongOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _isarSyncMetadataGetId(IsarSyncMetadata object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _isarSyncMetadataGetLinks(IsarSyncMetadata object) {
  return [];
}

void _isarSyncMetadataAttach(
    IsarCollection<dynamic> col, Id id, IsarSyncMetadata object) {
  object.id = id;
}

extension IsarSyncMetadataByIndex on IsarCollection<IsarSyncMetadata> {
  Future<IsarSyncMetadata?> getByCollectionKey(String collectionKey) {
    return getByIndex(r'collectionKey', [collectionKey]);
  }

  IsarSyncMetadata? getByCollectionKeySync(String collectionKey) {
    return getByIndexSync(r'collectionKey', [collectionKey]);
  }

  Future<bool> deleteByCollectionKey(String collectionKey) {
    return deleteByIndex(r'collectionKey', [collectionKey]);
  }

  bool deleteByCollectionKeySync(String collectionKey) {
    return deleteByIndexSync(r'collectionKey', [collectionKey]);
  }

  Future<List<IsarSyncMetadata?>> getAllByCollectionKey(
      List<String> collectionKeyValues) {
    final values = collectionKeyValues.map((e) => [e]).toList();
    return getAllByIndex(r'collectionKey', values);
  }

  List<IsarSyncMetadata?> getAllByCollectionKeySync(
      List<String> collectionKeyValues) {
    final values = collectionKeyValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'collectionKey', values);
  }

  Future<int> deleteAllByCollectionKey(List<String> collectionKeyValues) {
    final values = collectionKeyValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'collectionKey', values);
  }

  int deleteAllByCollectionKeySync(List<String> collectionKeyValues) {
    final values = collectionKeyValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'collectionKey', values);
  }

  Future<Id> putByCollectionKey(IsarSyncMetadata object) {
    return putByIndex(r'collectionKey', object);
  }

  Id putByCollectionKeySync(IsarSyncMetadata object, {bool saveLinks = true}) {
    return putByIndexSync(r'collectionKey', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByCollectionKey(List<IsarSyncMetadata> objects) {
    return putAllByIndex(r'collectionKey', objects);
  }

  List<Id> putAllByCollectionKeySync(List<IsarSyncMetadata> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'collectionKey', objects, saveLinks: saveLinks);
  }
}

extension IsarSyncMetadataQueryWhereSort
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QWhere> {
  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension IsarSyncMetadataQueryWhere
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QWhereClause> {
  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhereClause> idEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhereClause>
      idNotEqualTo(Id id) {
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

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhereClause>
      idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhereClause>
      idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhereClause> idBetween(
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

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhereClause>
      collectionKeyEqualTo(String collectionKey) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'collectionKey',
        value: [collectionKey],
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterWhereClause>
      collectionKeyNotEqualTo(String collectionKey) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionKey',
              lower: [],
              upper: [collectionKey],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionKey',
              lower: [collectionKey],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionKey',
              lower: [collectionKey],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionKey',
              lower: [],
              upper: [collectionKey],
              includeUpper: false,
            ));
      }
    });
  }
}

extension IsarSyncMetadataQueryFilter
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QFilterCondition> {
  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'collectionKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'collectionKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'collectionKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'collectionKey',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'collectionKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'collectionKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'collectionKey',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'collectionKey',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'collectionKey',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      collectionKeyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'collectionKey',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      idGreaterThan(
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

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      idLessThan(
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

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      idBetween(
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

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      isInitialSyncCompleteEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isInitialSyncComplete',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastSyncedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastSyncedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastSyncedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastSyncedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'lastSyncedDocId',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'lastSyncedDocId',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastSyncedDocId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastSyncedDocId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastSyncedDocId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastSyncedDocId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'lastSyncedDocId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'lastSyncedDocId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'lastSyncedDocId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'lastSyncedDocId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastSyncedDocId',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      lastSyncedDocIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'lastSyncedDocId',
        value: '',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      recordCountIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'recordCount',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      recordCountIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'recordCount',
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      recordCountEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'recordCount',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      recordCountGreaterThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'recordCount',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      recordCountLessThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'recordCount',
        value: value,
      ));
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterFilterCondition>
      recordCountBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'recordCount',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }
}

extension IsarSyncMetadataQueryObject
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QFilterCondition> {}

extension IsarSyncMetadataQueryLinks
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QFilterCondition> {}

extension IsarSyncMetadataQuerySortBy
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QSortBy> {
  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByCollectionKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionKey', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByCollectionKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionKey', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByIsInitialSyncComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isInitialSyncComplete', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByIsInitialSyncCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isInitialSyncComplete', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByLastSyncedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByLastSyncedDocId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedDocId', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByLastSyncedDocIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedDocId', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByRecordCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recordCount', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      sortByRecordCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recordCount', Sort.desc);
    });
  }
}

extension IsarSyncMetadataQuerySortThenBy
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QSortThenBy> {
  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByCollectionKey() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionKey', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByCollectionKeyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionKey', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByIsInitialSyncComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isInitialSyncComplete', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByIsInitialSyncCompleteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isInitialSyncComplete', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByLastSyncedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByLastSyncedDocId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedDocId', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByLastSyncedDocIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedDocId', Sort.desc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByRecordCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recordCount', Sort.asc);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QAfterSortBy>
      thenByRecordCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recordCount', Sort.desc);
    });
  }
}

extension IsarSyncMetadataQueryWhereDistinct
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QDistinct> {
  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QDistinct>
      distinctByCollectionKey({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'collectionKey',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QDistinct>
      distinctByIsInitialSyncComplete() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isInitialSyncComplete');
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QDistinct>
      distinctByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastSyncedAt');
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QDistinct>
      distinctByLastSyncedDocId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastSyncedDocId',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QDistinct>
      distinctByRecordCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'recordCount');
    });
  }
}

extension IsarSyncMetadataQueryProperty
    on QueryBuilder<IsarSyncMetadata, IsarSyncMetadata, QQueryProperty> {
  QueryBuilder<IsarSyncMetadata, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<IsarSyncMetadata, String, QQueryOperations>
      collectionKeyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'collectionKey');
    });
  }

  QueryBuilder<IsarSyncMetadata, bool, QQueryOperations>
      isInitialSyncCompleteProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isInitialSyncComplete');
    });
  }

  QueryBuilder<IsarSyncMetadata, DateTime, QQueryOperations>
      lastSyncedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastSyncedAt');
    });
  }

  QueryBuilder<IsarSyncMetadata, String?, QQueryOperations>
      lastSyncedDocIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastSyncedDocId');
    });
  }

  QueryBuilder<IsarSyncMetadata, int?, QQueryOperations> recordCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'recordCount');
    });
  }
}
