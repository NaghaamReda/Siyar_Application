import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/core/network/connectivity_service.dart';

class ControlledFakeConnectivity implements Connectivity {
  final _controller = StreamController<List<ConnectivityResult>>.broadcast();
  Completer<List<ConnectivityResult>>? _pendingCheck;
  List<ConnectivityResult> defaultResults;

  ControlledFakeConnectivity({
    this.defaultResults = const [ConnectivityResult.wifi],
  });

  void emitResults(List<ConnectivityResult> results) {
    _controller.add(results);
  }

  void holdCheck() {
    _pendingCheck = Completer<List<ConnectivityResult>>();
  }

  void completeCheck(List<ConnectivityResult> results) {
    _pendingCheck?.complete(results);
    _pendingCheck = null;
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() {
    if (_pendingCheck != null) {
      return _pendingCheck!.future;
    }
    return Future.value(defaultResults);
  }
}

void main() {
  group('ConnectivityService Lifecycle & Asynchronous Safety', () {
    test('1. initialize -> dispose before async callback completes does NOT crash or leak', () async {
      final fake = ControlledFakeConnectivity();
      fake.holdCheck(); // Hold the async checkConnectivity() in-flight

      final service = ConnectivityService(
        connectivity: fake,
        debounceDuration: const Duration(milliseconds: 10),
      );

      // Initialize starts the async checkInterfaceAvailability
      service.initialize();
      expect(service.isDisposed, isFalse);

      // Immediately dispose before the pending check completes
      service.dispose();
      expect(service.isDisposed, isTrue);

      // Now complete the pending check - must not throw "Cannot add event after closing"
      expect(
        () => fake.completeCheck([ConnectivityResult.wifi]),
        returnsNormally,
      );

      // Allow microtask queue to drain
      await Future<void>.delayed(Duration.zero);
      expect(service.isDisposed, isTrue);
    });

    test('2. initialize -> callback -> dispose cleanly emits signal then shuts down', () async {
      final fake = ControlledFakeConnectivity(
        defaultResults: [ConnectivityResult.wifi],
      );

      final service = ConnectivityService(
        connectivity: fake,
        debounceDuration: const Duration(milliseconds: 10),
      );

      final emissions = <bool>[];
      final sub = service.onInterfaceSignal.listen(emissions.add);

      service.initialize();

      // Wait for initial check to emit
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(emissions, contains(true));

      service.dispose();
      await sub.cancel();
      expect(service.isDisposed, isTrue);
    });

    test('3. Repeated initialize() calls cancel prior listeners and do not duplicate emissions', () async {
      final fake = ControlledFakeConnectivity(
        defaultResults: [ConnectivityResult.none],
      );

      final service = ConnectivityService(
        connectivity: fake,
        debounceDuration: const Duration(milliseconds: 5),
      );

      final emissions = <bool>[];
      final sub = service.onInterfaceSignal.listen(emissions.add);

      // Call initialize multiple times consecutively
      service.initialize();
      service.initialize();
      service.initialize();

      await Future<void>.delayed(const Duration(milliseconds: 15));

      // Trigger a transition
      fake.emitResults([ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 25));

      // Must receive only a single transition event, not 3 duplicate ones
      final trueCount = emissions.where((e) => e == true).length;
      expect(trueCount, equals(1));

      service.dispose();
      await sub.cancel();
    });

    test('4. Repeated dispose() calls are strictly idempotent and safe', () {
      final fake = ControlledFakeConnectivity();
      final service = ConnectivityService(
        connectivity: fake,
        debounceDuration: const Duration(milliseconds: 5),
      );

      service.initialize();

      // First disposal
      expect(() => service.dispose(), returnsNormally);
      expect(service.isDisposed, isTrue);

      // Second disposal must not throw
      expect(() => service.dispose(), returnsNormally);
      expect(service.isDisposed, isTrue);

      // Third disposal must not throw
      expect(() => service.dispose(), returnsNormally);
      expect(service.isDisposed, isTrue);
    });
  });
}
