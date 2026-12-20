# Fieldlog

A two-screen Flutter app for logging shop visits when coverage is unreliable. Each save commits to SQLite before the form closes. Delivery happens separately, so an agent can move to the next shop immediately.

## Run

With Flutter installed and an Android emulator or iOS simulator running, run this from the repository root.

```sh
flutter run
```

Flutter resolves the dependencies on first run. Select the mobile target if prompted. Developed with Flutter 3.47.2. No account, API key or backend setup is required.

## Try a lost connection

1. Tap **Online**, enable **Simulate offline** and dismiss the sheet.
2. Tap **Log visit**. Enter a shop name, choose an outcome and optionally add a note. Save and check for **Pending**.
3. Close the app completely and relaunch it. The visit and offline setting should still be there.
4. With a network interface available, disable the simulation. Watch the visit change to **Synced**. Reopen the app to check the result persists.

The demo endpoint writes receipts to a separate table on the same device. Synced means the stub acknowledged the visit. There is no remote backup. Uninstalling the app deletes the local data.

## How it works

- [Visit form](lib/presentation/visit_form.dart) validates the draft and calls a typed save callback.
- [SQLite store](lib/data/sqlite_store.dart) uses each unsynced row as its own queue entry. There is no second enqueue step to lose after a crash. The list uses local calendar boundaries. Yesterday's pending visits stay in the queue.
- [Sync worker](lib/sync/sync_worker.dart) sends one visit at a time. If the app stops after delivery but before acknowledgement, the [stub](lib/data/demo_endpoint.dart) safely accepts the same ID again.
- [Controller](lib/presentation/visits_controller.dart) retries on reconnect, launch, resume and every 15 seconds while active. The sync sheet also offers a manual retry. There is no background service.

## Checks

Verified from a clean copy of the tracked source with Flutter 3.47.2. The app launched on an iPhone 17 Pro simulator running iOS 26.3, the Android debug APK built successfully, analysis reported no issues and all seven tests passed. The offline flow was covered by automated tests. Physical devices were not tested.

Run `flutter analyze` and `flutter test`. The [SQLite tests](test/visits_test.dart) cover reopening a file, schema migration, midnight boundaries, concurrent triggers, interrupted delivery and duplicate prevention. The [widget test](test/screen_test.dart) exercises validation, offline save, reconnection and automatic retry after a failed request.

## Development notes

I used Codex to build and test the demo. The first version combined persistence, sync and presentation state. After review, I split those responsibilities and replaced full-history reads with indexed queries. A narrow-screen widget test also exposed two overflowing rows, which I fixed.

## What I would change next

A permanently rejected visit can block every later visit in the FIFO queue. I would store a retry time per visit, back off transient failures and flag permanent failures for correction so the rest of the queue can progress.
