import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import 'data/demo_endpoint.dart';
import 'data/failure_simulator.dart';
import 'data/network.dart';
import 'data/sqlite_store.dart';
import 'presentation/app.dart';
import 'presentation/visits_controller.dart';
import 'sync/sync_worker.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Fieldlog(createController: buildController));
}

Future<VisitsController> buildController() async {
  final database = await openStore(databaseFactory, 'fieldlog.db');
  final visits = SqliteVisits(database);
  final endpoint = FailureSimulator(DemoEndpoint(database));
  return VisitsController(
    visits,
    SyncWorker(visits, endpoint),
    DeviceNetwork(),
    SqlitePreference(database),
    failureSwitch: endpoint,
  );
}
