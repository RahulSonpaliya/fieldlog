import 'package:sqflite/sqflite.dart';

import '../domain/visit.dart';

final class DemoEndpoint implements VisitEndpoint {
  DemoEndpoint(this._db, {this.latency = const Duration(milliseconds: 850)});
  final Database _db;
  final Duration latency;

  @override
  Future<void> put(Visit visit) async {
    await Future<void>.delayed(latency);
    await _db.insert('receipts', {
      'id': visit.id,
      'shop': visit.details.shop,
      'outcome': visit.details.outcome.label,
      'note': visit.details.note,
      'stamp': visit.loggedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
