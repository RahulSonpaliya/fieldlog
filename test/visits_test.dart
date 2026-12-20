import 'dart:async';
import 'dart:io';

import 'package:fieldlog/data/sqlite_store.dart';
import 'package:fieldlog/data/demo_endpoint.dart';
import 'package:fieldlog/domain/visit.dart';
import 'package:fieldlog/sync/sync_worker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final draft = VisitDraft(
  shop: 'Market',
  outcome: Outcome.followUp,
  note: 'Monday',
);
final day = DateTime(2026, 12, 20);

class ControlledEndpoint implements VisitEndpoint {
  final started = Completer<void>();
  final response = Completer<void>();
  final calls = <int>[];
  @override
  Future<void> put(Visit visit) {
    calls.add(visit.id);
    if (!started.isCompleted) started.complete();
    return response.future;
  }
}

Future<void> runWorker(SyncWorker worker) =>
    worker.drain(onSending: (_) {}, onDelivered: () async {});

void main() {
  sqfliteFfiInit();
  test('blank names rejected outside the form', () {
    expect(
      () => VisitDraft(shop: '  ', outcome: Outcome.closed),
      throwsArgumentError,
    );
  });

  test('v1 upgrade preserves pending visits and replay is idempotent after restart', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/test.db';
    final db = await openStore(databaseFactoryFfi, path);
    await SqlitePreference(db).writeOffline(true);
    await SqliteVisits(db).save(draft, day);
    await db.execute('DROP INDEX visit_day');
    await db.execute('DROP INDEX visit_queue');
    await db.setVersion(1);
    await db.close();
    final reopened = await openStore(databaseFactoryFfi, path);
    addTearDown(reopened.close);
    expect(await SqlitePreference(reopened).readOffline(), isTrue);
    final visits = SqliteVisits(reopened);
    final visit = (await visits.nextPending())!;
    expect(visit.details.note, 'Monday');
    final endpoint = DemoEndpoint(reopened, latency: Duration.zero);
    await endpoint.put(
      visit,
    ); // simulate crash before the local acknowledgement
    await runWorker(SyncWorker(visits, endpoint));
    expect(await reopened.query('receipts'), hasLength(1));
    expect((await visits.readDay(day)).visits.single.synced, isTrue);
  });

  group('outbox', () {
    late Database db;
    late SqliteVisits store;
    late ControlledEndpoint endpoint;
    late SyncWorker worker;
    setUp(() async {
      db = await openStore(databaseFactoryFfi, inMemoryDatabasePath);
      store = SqliteVisits(db);
      await store.save(draft, day);
      endpoint = ControlledEndpoint();
      worker = SyncWorker(store, endpoint);
    });
    tearDown(() async => db.close());

    test('local midnight excludes next day but pending spans both', () async {
      await store.save(draft, DateTime(2026, 12, 21));
      final snapshot = await store.readDay(day);
      expect(snapshot.visits.single.loggedAt, day);
      expect(snapshot.pendingAcrossDays, 2);
    });
    test('interruption keeps row pending until next pass', () async {
      final sending = runWorker(worker);
      await endpoint.started.future;
      worker.pause();
      endpoint.response.complete();
      await sending;
      expect(await store.nextPending(), isNotNull);
      await runWorker(worker);
      expect(await store.nextPending(), isNull);
    });
    test(
      'simultaneous triggers share a flight and process new writes',
      () async {
        final sending = runWorker(worker);
        await endpoint.started.future;
        await store.save(draft, day);
        final second = runWorker(worker);
        expect(identical(sending, second), isTrue);
        endpoint.response.complete();
        await sending;
        expect(endpoint.calls, [1, 2]);
      },
    );
    test('server failure releases worker and preserves queue', () async {
      final sending = runWorker(worker);
      await endpoint.started.future;
      endpoint.response.completeError(const SocketException('offline'));
      await expectLater(sending, throwsA(isA<SocketException>()));
      expect(await store.nextPending(), isNotNull);
      await runWorker(
        SyncWorker(store, DemoEndpoint(db, latency: Duration.zero)),
      );
      expect(await store.nextPending(), isNull);
    });
  });
}
