/// Web-safe stub of [IsarDatabaseService] with zero Isar runtime or schema dependencies.
///
/// Invariant: Web platforms do not use native Isar local persistence.
class IsarDatabaseService {
  IsarDatabaseService([dynamic _]);

  /// Web database is never open since Isar is unsupported on Web.
  bool get isOpen => false;

  /// Throws [UnsupportedError] on Web because Isar is unsupported.
  Never get isar {
    throw UnsupportedError('Isar local database is not supported on web.');
  }

  /// Throws [UnsupportedError] on Web because Isar is unsupported.
  Future<Never> open({
    required String directory,
    String name = 'siyar_db',
  }) async {
    throw UnsupportedError('Isar local database is not supported on web.');
  }

  /// Safe no-op on Web.
  Future<void> close() async {}
}
