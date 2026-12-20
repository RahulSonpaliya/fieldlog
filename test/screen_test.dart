import 'package:fieldlog/data/failure_simulator.dart';
import 'package:fieldlog/presentation/widgets/visit_card.dart';
import 'package:fieldlog/presentation/visits_state.dart';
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

class UnreliableStore extends MemoryStore {
  bool failRead = false;
  bool failWrite = false;
  @override
  Future<DailyLog> readDay(DateTime date) async {
    if (failRead) throw StateError('read unavailable');
    return super.readDay(date);
  }

  @override
  Future<void> save(VisitDraft draft, DateTime at) async {
    if (failWrite) throw const SaveFailure();
    await super.save(draft, at);
  }
}

class RecordingEndpoint implements VisitEndpoint {
  final received = <int>[];
  @override
  Future<void> put(Visit visit) async => received.add(visit.id);
}

Future<void> showApp(
  WidgetTester t,
  MemoryStore store, {
  FailureSimulator? simulator,
}) async {
  t.view.physicalSize = const Size(420, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final network = FakeNetwork()..available = simulator != null;
  await t.pumpWidget(
    Fieldlog(
      createController: () async => VisitsController(
        store,
        SyncWorker(store, simulator ?? RecordingEndpoint()),
        network,
        store,
        failureSwitch: simulator,
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> submitVisit(WidgetTester t) async {
  await t.tap(find.text('Log visit'));
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextField).first, 'Corner Shop');
  await t.tap(find.text('Order placed'));
  await t.tap(find.text('Save visit'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'failed refresh after commit hides empty state and retry never resaves',
    (t) async {
      final store = UnreliableStore();
      await showApp(t, store);
      store.failRead = true;
      await submitVisit(t);
      expect(find.text('Visit saved on this phone'), findsOneWidget);
      expect(find.text('No visits yet'), findsNothing);
      expect(find.text('Could not refresh visits'), findsOneWidget);
      store.failRead = false;
      await t.tap(find.text('Refresh visits'));
      await t.pumpAndSettle();
      expect(find.text('Corner Shop'), findsOneWidget);
      expect(store.entries, hasLength(1));
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('storage failure keeps the draft and allows a single retry', (
    t,
  ) async {
    final store = UnreliableStore()..failWrite = true;
    await showApp(t, store);
    await submitVisit(t);
    expect(find.textContaining('Check storage'), findsOneWidget);
    expect(find.text('Corner Shop'), findsOneWidget);
    expect(store.entries, isEmpty);
    store.failWrite = false;
    await t.tap(find.text('Save visit'));
    await t.pumpAndSettle();
    expect(store.entries, hasLength(1));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'one failed attempt flags only the first queued visit, manual retry drains both',
    (t) async {
      final store = MemoryStore()..offline = true;
      for (final shop in ['First', 'Second']) {
        await store.save(
          VisitDraft(shop: shop, outcome: Outcome.closed),
          DateTime.now(),
        );
      }
      final endpoint = RecordingEndpoint();
      final simulator = FailureSimulator(endpoint);
      await showApp(t, store, simulator: simulator);
      await t.tap(find.text('Offline'));
      await t.pumpAndSettle();
      await t.tap(find.text('Fail next sync attempt'));
      await t.pumpAndSettle();
      expect(simulator.armed, isTrue);
      await t.tap(find.text('Simulate offline'));
      await t.pumpAndSettle();
      expect(simulator.armed, isFalse);
      expect(endpoint.received, isEmpty);
      VisitStatus status(int id) =>
          t.widget<VisitCard>(find.byKey(ValueKey(id))).status;
      expect(status(1), VisitStatus.retryPending);
      expect(status(2), VisitStatus.pending);
      await t.tap(find.text('Retry now'));
      await t.pumpAndSettle();
      expect(endpoint.received, [1, 2]);
      expect(status(1), VisitStatus.synced);
      expect(status(2), VisitStatus.synced);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'validates the form, saves offline and retries after a failed reconnect',
    (t) async {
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
    },
  );
}
