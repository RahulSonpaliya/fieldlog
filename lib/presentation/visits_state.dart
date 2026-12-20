import '../domain/visit.dart';

enum VisitStatus { pending, syncing, synced, retryPending }

enum SyncPhase { idle, sending, interrupted }

/// A queue error can occur without a visit, e.g. when reading the outbox.
final class SyncState {
  const SyncState.idle() : phase = SyncPhase.idle, visitId = null;
  const SyncState.sending(this.visitId) : phase = SyncPhase.sending;
  const SyncState.interrupted(this.visitId) : phase = SyncPhase.interrupted;

  final SyncPhase phase;
  final int? visitId;

  VisitStatus statusFor(Visit visit) {
    if (visit.synced) return VisitStatus.synced;
    if (visit.id != visitId) return VisitStatus.pending;
    return switch (phase) {
      SyncPhase.sending => VisitStatus.syncing,
      SyncPhase.interrupted => VisitStatus.retryPending,
      SyncPhase.idle => VisitStatus.pending,
    };
  }
}

final class VisitsState {
  const VisitsState({
    required this.date,
    required this.log,
    this.connected = false,
    this.simulate = false,
    this.readFailed = false,
    this.sync = const SyncState.idle(),
  });

  final DateTime date;
  final DailyLog log;
  final bool connected;
  final bool simulate;
  final bool readFailed;
  final SyncState sync;

  bool get online => connected && !simulate;
  bool get busy => sync.phase == SyncPhase.sending;
  bool get failed => sync.phase == SyncPhase.interrupted;
  int get waiting => log.pendingAcrossDays;
  List<Visit> get visits => log.visits;

  VisitsState copyWith({
    DateTime? date,
    DailyLog? log,
    bool? connected,
    bool? simulate,
    bool? readFailed,
    SyncState? sync,
  }) => VisitsState(
    date: date ?? this.date,
    log: log ?? this.log,
    connected: connected ?? this.connected,
    simulate: simulate ?? this.simulate,
    readFailed: readFailed ?? this.readFailed,
    sync: sync ?? this.sync,
  );
}
