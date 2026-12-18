# FieldSync — Offline Visit Tracker

FieldSync records shop visits on the device. Each visit includes a shop name, outcome, note, local visit time and sync status. You can save a visit in airplane mode and reopen it after restarting the app.

## Run

Developed with Flutter 3.47.7 stable and Dart 3.13.5. Choose a connected Android device or emulator for the offline demo.

```sh
flutter pub get
flutter run
```

## Try the offline workflow

1. Open the app and enable airplane mode with Wi-Fi off. Wait for **Offline**.
2. Tap **Add visit**, fill in all three fields and save. The visit appears as **Pending**.
3. Close and reopen the app while offline. Check that the visit and its note are still there.
4. Reconnect. The app submits the visit to the local stub and shows **Synced** after confirmation.
5. To exercise retries, stop the app and run with one of the modes below. Add a new visit while online.

| Command | Simulated behavior |
| --- | --- |
| `flutter run` | Confirms each submission after a short delay. |
| `flutter run --dart-define=SYNC_MODE=failOnce` | Fails the first submission for each ID in this process, then succeeds. |
| `flutter run --dart-define=SYNC_MODE=alwaysFail` | Fails every attempt. Watch automatic retries stop and use **Sync now** to try again. |
| `flutter run --dart-define=SYNC_MODE=timeout` | Accepts a visit but delays confirmation beyond the five-second timeout. |

To recover after persistent failures, start in the default mode on the same device without uninstalling. Tap **Sync now** to bypass a remaining delay.

## Design

- **Storage** — Hive stores one map per UUID. The repository publishes changes after the local write succeeds. If the write fails, the form keeps the user's entries. A successful save returns immediately without waiting for the remote service.
- **Presentation** — Provider owns the two screen ViewModels. GetIt wires up app services and ViewModel factories. GoRouter handles the list and add form. Timestamps use UTC in storage and the device's local calendar for display. The list refreshes at midnight and on resume.
- **Queue** — Pending and failed records in Hive form the queue across all days. The summary counts today's records and separately flags any older backlog. Attempts run sequentially. Triggers received during a pass request a follow-up pass.
- **Recovery** — Saving, startup, resume, reconnection and manual sync trigger queue checks. An offline signal pauses attempts. Unknown connectivity allows an attempt. Only a remote acknowledgement followed by a successful local update marks a record synced.
- **Retries** — Each cycle allows one initial attempt plus three retries after 2, 4 and 8 seconds. Failure count, last attempt, next due time and last error survive restarts. Startup, resume and reconnection respect an existing delay and restart exhausted cycles. Manual sync starts a fresh cycle immediately.
- **Idempotency** — Retries reuse the UUID. The fake endpoint upserts by ID in process memory. A real backend would need to persist this key and enforce uniqueness.

## Verification

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The sync tests use isolated temporary Hive boxes. The widget test exercises validation, local write failure, offline saving and reconnection with a controllable in-memory box.

## Scope

The fake endpoint makes no external requests and does not provide a backup. Local visits remain on the device until app data is cleared or the app is uninstalled. Sync resumes when the app runs again. There is no background worker, photo capture or account system. This is a take-home demo with debug signing and unencrypted storage. Use sample data.
