import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import '../domain/visit.dart';
import '../domain/visit_sync.dart';
import '../domain/network.dart';

enum SyncPhase { idle, sending, interrupted }

final class VisitsController extends ChangeNotifier {
  VisitsController(
    this._repository,
    this._worker,
    this._network,
    this._preference, {
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;
  final VisitRepository _repository;
  final VisitSync _worker;
  final Network _network;
  final OfflinePreference _preference;
  final DateTime Function() _now;
  StreamSubscription<bool>? _subscription;
  Timer? _timer;
  bool _disposed = false;
  int _readVersion = 0, _networkVersion = 0;
  DailyLog _log = (visits: const [], pendingAcrossDays: 0);
  late DateTime _date;
  bool _connected = false, _simulate = false, _readFailed = false;
  int? _sending;
  SyncPhase _phase = SyncPhase.idle;

  DateTime get date => _date;
  List<Visit> get visits => _log.visits;
  int get waiting => _log.pendingAcrossDays;
  bool get connected => _connected;
  bool get simulate => _simulate;
  bool get online => connected && !simulate;
  int? get sending => _sending;
  bool get failed => _phase == SyncPhase.interrupted;
  bool get busy => _phase == SyncPhase.sending;
  bool get readFailed => _readFailed;

  Future<void> start() async {
    _simulate = await _preference.readOffline();
    await _refresh();
    if (_disposed) return;
    _subscription = _network.changes.listen(
      _connectionChanged,
      onError: (Object error) => _connectionChanged(false),
    );
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => check());
    unawaited(check());
  }

  Future<void> check() async {
    final version = ++_networkVersion;
    bool available;
    try {
      available = await _network.current();
    } catch (error, stack) {
      log('Network probe failed', error: error, stackTrace: stack);
      available = false;
    }
    if (_disposed || version != _networkVersion) return;
    _connectionChanged(available);
    final now = _now();
    if (_readFailed ||
        now.year != date.year ||
        now.month != date.month ||
        now.day != date.day ||
        now.timeZoneOffset != date.timeZoneOffset) {
      await reload();
    }
  }

  void _connectionChanged(bool value) {
    if (_disposed) return;
    _networkVersion++;
    final changed = value != _connected;
    _connected = value;
    if (!online) _worker.pause();
    if (changed) notifyListeners();
    if (online && (changed || (!busy && (failed || waiting > 0)))) {
      unawaited(sync());
    }
  }

  Future<void> setSimulation(bool value) async {
    await _preference.writeOffline(value);
    if (_disposed) return;
    _simulate = value;
    if (!online) _worker.pause();
    notifyListeners();
    if (online) unawaited(sync());
  }

  Future<void> save(VisitDraft draft) async {
    await _repository.save(draft, _now());
    // The commit is final. A failed read must never ask the agent to save twice.
    await reload();
    if (online) unawaited(sync());
  }

  Future<void> _refresh() async {
    final version = ++_readVersion;
    final now = _now();
    final result = await _repository.readDay(now);
    if (_disposed || version != _readVersion) return;
    _date = now;
    _log = result;
    _readFailed = false;
    notifyListeners();
  }

  Future<void> reload() async {
    try {
      await _refresh();
    } catch (error, stack) {
      log('Unable to read visits', error: error, stackTrace: stack);
      if (_disposed) return;
      _readFailed = true;
      notifyListeners();
    }
  }

  Future<void> sync() async {
    if (!online || _disposed) return;
    _phase = SyncPhase.sending;
    final delivery = _worker.drain(
      onSending: (id) {
        _sending = id;
        if (!_disposed) notifyListeners();
      },
      onDelivered: reload,
    );
    try {
      await delivery;
      _phase = SyncPhase.idle;
    } catch (error, stack) {
      log('Delivery deferred', error: error, stackTrace: stack);
      _phase = SyncPhase.interrupted;
    } finally {
      _sending = null;
      if (!_disposed) notifyListeners();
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
