/// Platform-aware sync providers exporting native or web implementations.
///
/// On native platforms: exports [sync_providers_io.dart] with full offline-first Isar sync engine.
/// On web platforms: exports [sync_providers_web.dart] with zero Isar runtime or schema dependencies.
library;

export 'sync_providers_io.dart'
    if (dart.library.js_interop) 'sync_providers_web.dart';
