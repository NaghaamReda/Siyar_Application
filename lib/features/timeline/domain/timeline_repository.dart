import 'timeline_event.dart';

/// Abstract contract for retrieving the 14 historical milestones.
abstract class TimelineRepository {
  /// Fetches all 14 timeline milestones ordered chronologically.
  Future<List<TimelineEvent>> getTimelineEvents();
}
