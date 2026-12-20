enum Outcome {
  orderPlaced('Order placed'),
  followUp('Follow up'),
  noOrder('No order'),
  closed('Shop closed');

  const Outcome(this.label);
  final String label;
}

final class VisitDraft {
  VisitDraft({required String shop, required this.outcome, String note = ''})
    : shop = shop.trim(),
      note = note.trim() {
    if (this.shop.isEmpty) throw ArgumentError('Shop name is required');
  }
  final String shop;
  final Outcome outcome;
  final String note;
}

final class Visit {
  const Visit({
    required this.id,
    required this.details,
    required this.loggedAt,
    required this.synced,
  });
  final int id;
  final VisitDraft details;
  final DateTime loggedAt;
  final bool synced;
}

typedef DailyLog = ({List<Visit> visits, int pendingAcrossDays});

abstract interface class VisitRepository {
  Future<void> save(VisitDraft draft, DateTime at);
  Future<DailyLog> readDay(DateTime date);
}

abstract interface class Outbox {
  Future<Visit?> nextPending();
  Future<void> acknowledge(int id);
}

abstract interface class VisitEndpoint {
  /// Repeated deliveries of the same ID must have the same effect.
  Future<void> put(Visit visit);
}

abstract interface class OfflinePreference {
  Future<bool> readOffline();
  Future<void> writeOffline(bool value);
}

final class SaveFailure implements Exception {
  const SaveFailure();
}
