/// Platform-aware exporter for [IsarDatabaseService].
///
/// On native platforms: exports [IsarDatabaseService] with native Isar persistence.
/// On web platforms: exports web-safe [IsarDatabaseService] stub with zero Isar dependencies.
library;

export 'isar_database_service_io.dart'
    if (dart.library.js_interop) 'isar_database_service_web.dart';
