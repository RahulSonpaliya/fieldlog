import 'package:sqflite/sqflite.dart';

import '../domain/visit.dart';

Future<Database> openStore(DatabaseFactory factory, String path) =>
    factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute(
            '''CREATE TABLE visits(
      id INTEGER PRIMARY KEY, shop TEXT NOT NULL, outcome TEXT NOT NULL,
      note TEXT NOT NULL, stamp INTEGER NOT NULL, sent INTEGER NOT NULL DEFAULT 0)''',
          );
          await db.execute(
            'CREATE TABLE receipts(id INTEGER PRIMARY KEY, shop TEXT, outcome TEXT, note TEXT, stamp INTEGER)',
          );
          await db.execute(
            'CREATE TABLE settings(id INTEGER PRIMARY KEY, offline INTEGER)',
          );
          await _index(db);
        },
        onUpgrade: (db, from, to) async {
          if (from < 2) await _index(db);
        },
      ),
    );

Future<void> _index(Database db) async {
  await db.execute('CREATE INDEX IF NOT EXISTS visit_day ON visits(stamp,id)');
  await db.execute('CREATE INDEX IF NOT EXISTS visit_queue ON visits(sent,id)');
}

// Keep the original v1 strings stable even when display labels change.
const _storedOutcomes = {
  Outcome.orderPlaced: 'Order placed',
  Outcome.followUp: 'Follow up',
  Outcome.noOrder: 'No order',
  Outcome.closed: 'Shop closed',
};

Visit _decode(Map<String, Object?> row) => Visit(
  id: row['id'] as int,
  loggedAt: DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int),
  synced: row['sent'] == 1,
  details: VisitDraft(
    shop: row['shop'] as String,
    note: row['note'] as String,
    outcome: _storedOutcomes.entries
        .singleWhere((e) => e.value == row['outcome'])
        .key,
  ),
);

final class SqliteVisits implements VisitRepository, Outbox {
  SqliteVisits(this._db);
  final Database _db;
  @override
  Future<void> save(VisitDraft draft, DateTime at) async {
    try {
      await _db.insert('visits', {
        'shop': draft.shop,
        'outcome': _storedOutcomes[draft.outcome],
        'note': draft.note,
        'stamp': at.millisecondsSinceEpoch,
      });
    } on DatabaseException {
      throw const SaveFailure();
    }
  }

  @override
  Future<DailyLog> readDay(DateTime date) => _db.transaction((tx) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day + 1);
    final rows = await tx.query(
      'visits',
      where: 'stamp >= ? AND stamp < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'stamp DESC,id DESC',
    );
    final pending = Sqflite.firstIntValue(
      await tx.rawQuery('SELECT COUNT(*) FROM visits WHERE sent=0'),
    )!;
    return (
      visits: List<Visit>.unmodifiable(rows.map(_decode)),
      pendingAcrossDays: pending,
    );
  });

  @override
  Future<Visit?> nextPending() async {
    final rows = await _db.query(
      'visits',
      where: 'sent=0',
      orderBy: 'id',
      limit: 1,
    );
    return rows.isEmpty ? null : _decode(rows.single);
  }

  @override
  Future<void> acknowledge(int id) async {
    await _db.update('visits', {'sent': 1}, where: 'id=?', whereArgs: [id]);
  }
}

final class SqlitePreference implements OfflinePreference {
  SqlitePreference(this._db);
  final Database _db;
  @override
  Future<bool> readOffline() async {
    final rows = await _db.query('settings', where: 'id=1');
    return rows.isNotEmpty && rows.single['offline'] == 1;
  }

  @override
  Future<void> writeOffline(bool value) async {
    await _db.insert('settings', {
      'id': 1,
      'offline': value ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
