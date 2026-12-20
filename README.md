# Fieldlog

A two-screen Flutter app for logging shop visits when coverage is unreliable. Each save commits to SQLite before the form closes. Delivery happens separately, so an agent can move to the next shop immediately.

| Today’s visits | Log a visit | Retry a failed sync |
| --- | --- | --- |
| ![Two synced visits and one pending while offline](docs/today.png) | ![New order with an optional delivery note](docs/form.png) | ![Sync sheet after a simulated rejection](docs/retry.png) |

Screens captured from Flutter widgets with sample data.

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

## Try a failed delivery

1. With **Simulate offline** enabled, save two visits. Open the sync sheet by tapping **Offline**.
2. Enable **Fail next sync attempt**, then turn off **Simulate offline** while connected. Only the first queued delivery will fail. The switch resets automatically.
3. Dismiss the sheet to see **Retry pending** on the attempted visit. The other visit stays **Pending** until its turn.
4. Tap **Online** and **Retry now**, or wait for the next 15-second check. Both visits should become **Synced**.

The failure switch is session-only. After a restart, unacknowledged visits are pending again and remain eligible for retry.

## How it works

```mermaid
flowchart LR
    Form[Log visit] -->|Commit| DB[(SQLite)]
    DB -->|Today's rows| List[Today's visits]
    DB -->|Oldest pending| Worker[Sync worker]
    Events[Reconnect / timer / manual retry] --> Worker
    Worker -->|PUT by visit ID| Stub[Local endpoint]
    Stub -->|Acknowledgement| Worker
    Worker -->|Mark synced| DB
```


- [Visit form](lib/presentation/visit_form.dart) validates the draft and calls a typed save callback.
- [SQLite store](lib/data/sqlite_store.dart) uses each unsynced row as its own queue entry. There is no second enqueue step to lose after a crash. The list uses local calendar boundaries. Yesterday's pending visits stay in the queue.
- [Sync worker](lib/sync/sync_worker.dart) sends one visit at a time. If the app stops after delivery but before acknowledgement, the [stub](lib/data/demo_endpoint.dart) safely accepts the same ID again.
- [Controller](lib/presentation/visits_controller.dart) retries on reconnect, launch, resume and every 15 seconds while active. The sync sheet also offers a manual retry. There is no background service.

## Checks

With Flutter 3.47.2, the Android debug APK built successfully and the app launched on an iPhone 17 Pro simulator running iOS 26.3. Flutter analysis reported no issues and all ten automated tests passed.

### Physical Android device

Tested the debug APK from commit `502547b` on a vivo V2356 running Android 15 (720 × 1612). **All four visits survived a cold restart and matched four distinct receipts in the local stub.**

| Check | Observed result |
| --- | --- |
| Form and layout | Required fields showed validation errors. All four outcomes saved, with and without notes. The visit list scrolled without visible overflow. |
| Offline restart | Both offline visits, the note and the offline setting persisted after a force-stop and relaunch. |
| Failed delivery | Only the attempted visit showed **Retry pending**. The second stayed **Pending** until its turn. |
| Recovery | Automatic retry and **Retry now** both worked. A second cold restart preserved all four **Synced** statuses. |
| SQLite integrity | `PRAGMA integrity_check` returned `ok`. All four records matched receipts by ID, shop, outcome, note and timestamp. No pending visits or duplicates remained. |

The test used **Simulate offline** and **Fail next sync attempt**. The phone's network settings stayed unchanged, so actual cellular signal loss remains untested.

### Automated tests

Run `flutter analyze` and `flutter test`. The [SQLite tests](test/visits_test.dart) cover reopening a file, schema migration, midnight boundaries, concurrent triggers, interrupted delivery and duplicate prevention. The [widget tests](test/screen_test.dart) cover validation, saving offline, reconnecting, manual and automatic retries, and per-visit status. They also check both sides of a local commit. A failed write keeps the draft editable. A failed refresh after a successful write offers a read-only retry so the visit is never saved twice.

## Development notes

I used Codex to build and test the demo. The first version combined persistence, sync and presentation state. After review, I split those responsibilities and replaced full-history reads with indexed queries. A narrow-screen widget test also exposed two overflowing rows, which I fixed.

## What I would change next

A permanently rejected visit can block every later visit in the FIFO queue. I would store a retry time per visit, back off transient failures and flag permanent failures for correction so the rest of the queue can progress.
