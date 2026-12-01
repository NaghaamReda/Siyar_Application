import 'package:flutter/foundation.dart';

/// Immutable audit record reflecting administrative operations.
@immutable
class AuditRecord {
  final String id;
  final DateTime timestamp;
  final String actorUid;
  final String actorEmail;
  final String action;
  final String entityType;
  final String targetCollection;
  final String entityId;
  final Map<String, dynamic>? details;

  AuditRecord({
    required this.id,
    required this.timestamp,
    required this.actorUid,
    required this.actorEmail,
    required this.action,
    required this.entityType,
    String? targetCollection,
    required this.entityId,
    this.details,
  }) : targetCollection =
           targetCollection ?? _resolveTargetCollection(entityType);

  static String _resolveTargetCollection(String entityType) {
    switch (entityType.trim().toLowerCase()) {
      case 'story':
        return 'stories';
      case 'category':
        return 'categories';
      case 'quote':
        return 'quotes';
      case 'wisdom':
        return 'wisdom';
      case 'timeline':
        return 'timeline';
      case 'reference':
        return 'references';
      case 'achievement':
        return 'achievements';
      case 'user':
        return 'users';
      default:
        return entityType.trim();
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'actorUid': actorUid,
      'actorEmail': actorEmail,
      'action': action,
      'entityType': entityType,
      'targetCollection': targetCollection,
      'entityId': entityId,
      if (details != null) 'details': details,
    };
  }

  factory AuditRecord.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime parsedDate;
    final ts = map['timestamp'];
    if (ts is String) {
      parsedDate = DateTime.tryParse(ts) ?? DateTime.now();
    } else if (ts != null) {
      try {
        parsedDate = (ts as dynamic).toDate();
      } catch (_) {
        parsedDate = DateTime.now();
      }
    } else {
      parsedDate = DateTime.now();
    }

    final entityType =
        map['entityType']?.toString() ??
        map['targetCollection']?.toString() ??
        '';
    final targetCollection =
        map['targetCollection']?.toString() ??
        _resolveTargetCollection(entityType);

    return AuditRecord(
      id: docId ?? map['id']?.toString() ?? '',
      timestamp: parsedDate,
      actorUid: map['actorUid']?.toString() ?? '',
      actorEmail: map['actorEmail']?.toString() ?? '',
      action: map['action']?.toString() ?? '',
      entityType: entityType,
      targetCollection: targetCollection,
      entityId:
          map['entityId']?.toString() ?? map['targetDocId']?.toString() ?? '',
      details: map['details'] is Map
          ? Map<String, dynamic>.from(map['details'] as Map)
          : (map['metadata'] is Map
                ? Map<String, dynamic>.from(map['metadata'] as Map)
                : null),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuditRecord &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          timestamp == other.timestamp &&
          actorUid == other.actorUid &&
          actorEmail == other.actorEmail &&
          action == other.action &&
          entityType == other.entityType &&
          entityId == other.entityId;

  @override
  int get hashCode => Object.hash(
    id,
    timestamp,
    actorUid,
    actorEmail,
    action,
    entityType,
    entityId,
  );
}
