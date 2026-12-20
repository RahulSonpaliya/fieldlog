import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import '../domain/network.dart';
import '../domain/visit.dart';
import '../domain/visit_sync.dart';
import 'visits_state.dart';

final class VisitsController extends ChangeNotifier {
  VisitsController(
    this._repository,
    this._worker,
    this._network,
    this._preference, {
    DateTime Function()? clock,
    this.retryInterval = const Duration(seconds: 15),
    this.failureSwitch,
  }) : _now = clock ?? DateTime.now;

  final VisitRepository _repository;
  final VisitSync _worker;
  final Network _network;
  final OfflinePreference _preference;
  final DateTime Function() _now;
  final Duration retryInterval;
  final FailureSwitch? failureSwitch;

  StreamSubscription<bool>? _subscription;
  Timer? _timer;
  bool _disposed = false;
  int _readVersion = 0;
  int _networkVersion = 0;
  late VisitsState _state;
  VisitsState get state => _state;

  void _emit(VisitsState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  Future<void> start() async {
    final simulate = await _preference.readOffline();
    final date = _now();
    final snapshot = await _repository.readDay(date);
    if (_disposed) return;
    _state = VisitsState(date: date, log: snapshot, simulate: simulate);
    _subscription = _network.changes.listen(
      _connectionChanged,
      onError: (Object error) => _connectionChanged(false),
    );
    _timer = Timer.periodic(retryInterval, (_) => check());
    unawaited(check());
  }

  Future<void> check() async {
    final version = ++_networkVersion;
    bool available;
    try {
      available = await _network.current();
    } catch (error) {
      log('Network probe failed: ${error.runtimeType}');
      available = false;
    }
    if (_disposed || version != _networkVersion) return;
    _connectionChanged(available);
    final now = _now();
    final date = state.date;
    if (state.readFailed ||
        now.year != date.year ||
        now.month != date.month ||
        now.day != date.day ||
        now.timeZoneOffset != date.timeZoneOffset) {
      await reload();
    }
  }

  void _connectionChanged(bool available) {
    if (_disposed) return;
    _networkVersion++;
    final changed = available != state.connected;
    if (changed) _emit(state.copyWith(connected: available));
    if (!state.online) {
      if (changed) _worker.pause();
      return;
    }
    if (changed || (!state.busy && (state.failed || state.waiting > 0))) {
      unawaited(sync());
    }
  }

  void simulateFailure(bool enabled) {
    failureSwitch?.armed = enabled;
    notifyListeners();
  }

  Future<void> setSimulation(bool value) async {
    await _preference.writeOffline(value);
    if (_disposed) return;
    _emit(state.copyWith(simulate: value));
    if (!state.online) {
      _worker.pause();
    } else {
      unawaited(sync());
    }
  }

  Future<void> save(VisitDraft draft) async {
    await _repository.save(draft, _now());
    // A committed write is successful even when the subsequent read fails.
    await reload();
    if (state.online) unawaited(sync());
  }

  Future<void> reload() async {
    final version = ++_readVersion;
    final now = _now();
    try {
      final result = await _repository.readDay(now);
      if (version != _readVersion) return;
      _emit(state.copyWith(date: now, log: result, readFailed: false));
    } catch (error) {
      if (version != _readVersion) return;
      log('Visit refresh failed: ${error.runtimeType}');
      _emit(state.copyWith(readFailed: true));
    }
  }

  Future<void> sync() async {
    if (_disposed || !state.online) return;
    // All triggers join the same worker flight. Only its owner publishes completion.
    final joining = state.busy;
    if (!joining) _emit(state.copyWith(sync: const SyncState.sending(null)));
    try {
      await _worker.drain(
        onSending: (id) => _emit(state.copyWith(sync: SyncState.sending(id))),
        onDelivered: () async {
          _state = state.copyWith(sync: const SyncState.sending(null));
          await reload();
        },
      );
      if (!joining) _emit(state.copyWith(sync: const SyncState.idle()));
    } catch (error) {
      if (joining) return;
      log('Delivery deferred: ${error.runtimeType}');
      _emit(state.copyWith(sync: SyncState.interrupted(state.sync.visitId)));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _worker.pause();
    _timer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
