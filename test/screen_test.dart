import 'package:fieldlog/domain/network.dart';
import 'package:fieldlog/domain/visit.dart';
import 'package:fieldlog/presentation/app.dart';
import 'package:fieldlog/presentation/visits_controller.dart';
import 'package:fieldlog/sync/sync_worker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStore implements VisitRepository, Outbox, OfflinePreference {
  final entries = <Visit>[];
  bool offline = false;
  @override
  Future<bool> readOffline() async => offline;
  @override
  Future<void> writeOffline(bool value) async {
    offline = value;
  }

  @override
  Future<void> save(VisitDraft draft, DateTime at) async {
    entries.add(
      Visit(
        id: entries.length + 1,
        details: draft,
        loggedAt: at,
        synced: false,
      ),
    );
  }

  @override
  Future<DailyLog> readDay(DateTime date) async => (
    visits: List<Visit>.unmodifiable(entries),
    pendingAcrossDays: entries.where((v) => !v.synced).length,
  );
  @override
  Future<Visit?> nextPending() async =>
      entries.where((v) => !v.synced).firstOrNull;
  @override
  Future<void> acknowledge(int id) async {
    final old = entries[id - 1];
    entries[id - 1] = Visit(
      id: id,
      details: old.details,
      loggedAt: old.loggedAt,
      synced: true,
    );
  }
}

class FakeNetwork implements Network {
  bool available = false;
  @override
  Future<bool> current() async => available;
  @override
  Stream<bool> get changes => const Stream.empty();
}

class FlakyEndpoint implements VisitEndpoint {
  int attempts = 0;
  @override
  Future<void> put(Visit visit) async {
    if (++attempts == 1) throw StateError('offline');
  }
}

void main() {
  testWidgets('mobile form validates and shows saved visit', (t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final store = MemoryStore();
    final network = FakeNetwork();
    final endpoint = FlakyEndpoint();
    await t.pumpWidget(
      Fieldlog(
        createController: () async => VisitsController(
          store,
          SyncWorker(store, endpoint),
          network,
          store,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Log visit'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save visit'));
    await t.pumpAndSettle();
    expect(find.text('Choose an outcome'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'Lotus Mart');
    await t.tap(find.text('Order placed'));
    await t.ensureVisible(find.text('Save visit'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save visit'));
    await t.pumpAndSettle();
    expect(find.text('Lotus Mart'), findsOneWidget);
    expect(find.text('Pending'), findsNWidgets(2));
    network.available = true;
    await t.pump(const Duration(seconds: 15));
    await t.pumpAndSettle();
    expect(find.text("Retry pending"), findsOneWidget);
    await t.pump(const Duration(seconds: 15));
    await t.pumpAndSettle();
    expect(endpoint.attempts, 2);
    expect(store.entries.single.synced, isTrue);
    await t.pumpWidget(const SizedBox());
  });
}
