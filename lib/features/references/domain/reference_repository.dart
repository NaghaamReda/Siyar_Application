import 'reference_work.dart';

/// Abstract contract for retrieving classical reference works.
abstract class ReferenceRepository {
  /// Fetches all 10 bibliography works ordered by [ReferenceWork.sortOrder].
  Future<List<ReferenceWork>> getReferenceWorks();
}
