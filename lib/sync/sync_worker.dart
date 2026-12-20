import 'dart:async';

import '../domain/visit.dart';
import '../domain/visit_sync.dart';

/// One drain at a time. A trigger racing the final empty read gets another pass.
final class SyncWorker implements VisitSync {
  SyncWorker(
    this._queue,
    this._endpoint, {
    this.timeout = const Duration(seconds: 10),
  });
  final Outbox _queue;
  final VisitEndpoint _endpoint;
  final Duration timeout;
  Future<void>? _flight;
  bool _requested = false;
  int _generation = 0;

  @override
  void pause() {
    _generation++;
    _requested = false;
  }

  @override
  Future<void> drain({
    required void Function(int) onSending,
    required Future<void> Function() onDelivered,
  }) {
    _requested = true;
    return _flight ??= Future.microtask(() async {
      try {
        while (_requested) {
          _requested = false;
          final generation = _generation;
          while (generation == _generation) {
            final visit = await _queue.nextPending();
            if (visit == null || generation != _generation) break;
            onSending(visit.id);
            await _endpoint.put(visit).timeout(timeout);
            // A lost acknowledgement may leave a remote receipt. Replay by ID.
            if (generation != _generation) break;
            await _queue.acknowledge(visit.id);
            await onDelivered();
          }
        }
      } finally {
        _flight = null;
      }
    });
  }
}
