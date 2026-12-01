import 'package:flutter/foundation.dart';

/// Embedded biography section within a companion's story.
@immutable
class StorySection {
  final String title;
  final String body;

  const StorySection({required this.title, required this.body});

  StorySection copyWith({String? title, String? body}) {
    return StorySection(title: title ?? this.title, body: body ?? this.body);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StorySection &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          body == other.body;

  @override
  int get hashCode => Object.hash(title, body);

  @override
  String toString() =>
      'StorySection(title: $title, bodyLength: ${body.length})';
}
