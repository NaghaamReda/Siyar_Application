import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Service monitoring network adapter transitions via [Connectivity].
///
/// **Architectural Boundary**:
/// - `connectivity_plus == network interface signal` (a trigger to schedule a potential sync attempt).
/// - `successful Firestore operation == operational sync connectivity` (the sole authoritative proof of reachability).
///
/// This service performs NO continuous background polling, zero ICMP pings, and zero custom DNS loops.
class ConnectivityService {
  final Connectivity _connectivity;
  final Duration _debounceDuration;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  final _onConnectivityChangedController = StreamController<bool>.broadcast();
  Timer? _debounceTimer;
  bool _lastHasInterface = false;
  bool _isDisposed = false;

  ConnectivityService({
    Connectivity? connectivity,
    this._debounceDuration = const Duration(seconds: 2),
  }) : _connectivity = connectivity ?? Connectivity();

  /// Whether this service has been disposed.
  bool get isDisposed => _isDisposed;

  /// Stream emitting a boolean signal whenever the device transitions between
  /// having a network interface available and having no network interface.
  ///
  /// Debounced by 2 seconds to avoid flapping during network transitions.
  Stream<bool> get onInterfaceSignal => _onConnectivityChangedController.stream;

  /// Alias for [onInterfaceSignal].
  Stream<bool> get onConnectivityChanged => onInterfaceSignal;

  /// Starts listening to connectivity interface changes.
  void initialize() {
    if (_isDisposed) return;

    // Clean up existing listener/timer if initialize is called repeatedly
    _subscription?.cancel();
    _debounceTimer?.cancel();

    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      if (_isDisposed || _onConnectivityChangedController.isClosed) return;
      final hasInterface = _hasUsableInterface(results);
      _debounceTimer?.cancel();
      _debounceTimer = Timer(_debounceDuration, () {
        if (_isDisposed || _onConnectivityChangedController.isClosed) return;
        if (hasInterface != _lastHasInterface) {
          _lastHasInterface = hasInterface;
          _onConnectivityChangedController.add(hasInterface);
        }
      });
    });

    // Check initial state asynchronously with closed-stream guard
    checkInterfaceAvailability().then((hasInterface) {
      if (_isDisposed || _onConnectivityChangedController.isClosed) return;
      _lastHasInterface = hasInterface;
      _onConnectivityChangedController.add(hasInterface);
    });
  }

  /// Evaluates whether any active network interface is currently connected.
  Future<bool> checkInterfaceAvailability() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _hasUsableInterface(results);
    } catch (_) {
      return false;
    }
  }

  bool _hasUsableInterface(List<ConnectivityResult> results) {
    return results.any(
      (r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn,
    );
  }

  /// Cancels listeners, timers, and closes stream controllers idempotently.
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;

    _debounceTimer?.cancel();
    _debounceTimer = null;
    _subscription?.cancel();
    _subscription = null;

    if (!_onConnectivityChangedController.isClosed) {
      _onConnectivityChangedController.close();
    }
  }
}
