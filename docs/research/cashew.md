# Cashew: how it's built and what to take from it (checked 17 Oct 2026)

Cashew ([jameskokoska/Cashew](https://github.com/jameskokoska/Cashew)) is an open-source budgeting app
in Flutter for Android, iOS and the web. The owner wants the prayer app built the same way. I read the source
(shallow clone of the main branch, version 5.4.3+416); this note records how it's put together and
which parts fit us.

## What it is

| Area | How Cashew does it |
| --- | --- |
| Framework | Flutter, one app package (`budget/`), Dart 3. About 120,000 lines of Dart |
| Licence | **GPL-3.0**. The author isn't accepting pull requests |
| Layout | `lib/database` (Drift tables and migrations), `lib/pages` (one file per screen, about 40), `lib/widgets` (about 120 reusable widgets), `lib/struct` (app-wide helpers: sync, notifications, settings, biometrics, quick actions), `lib/functions.dart`, `lib/main.dart`; `drift_schemas/` holds every schema version; `packages/` holds two patched third-party packages |
| Database | **Drift** (typed SQLite for Dart). Schema version 46 with step-by-step migrations and a dump per version. UUID text keys, `dateTimeModified` on every row, a `DeleteLogs` table that records deletions so they can sync |
| State | A global settings map (`appStateSettings`), `GlobalKey`s to reach page state from anywhere, some `provider`. Quick to write, hard to test: one widget test in the repo |
| Sync and backup | **One file per device in Google Drive**, as `sync-<clientID>.sqlite` in the hidden `appDataFolder` (scope `drive.appdata`). Each device uploads its own copy (after every change if the user turns that on, otherwise on open and on pull-to-refresh), downloads the others' files that changed since it last looked, and imports rows that are newer by `dateTimeModified`; `DeleteLogs` carries deletions. Separate manual backups sit beside the sync files |
| Automation | **App links**: `https://cashewapp.web.app/addTransaction?…` opens the app with a pre-filled entry. Android App Links with `autoVerify`, and the web. People drive it from Tasker, Automate and iOS Shortcuts |
| Notifications | `flutter_local_notifications` with `zonedSchedule`; a boot receiver re-schedules after a restart |
| Widgets | `home_widget` package, with the Android widgets written natively in Kotlin (four `AppWidgetProvider`s). No iOS widgets |
| Other | Firebase Auth and Firestore only for shared budgets; `local_auth` (biometric lock), `quick_actions`, `easy_localization`, `fl_chart`, `app_links`, `notification_listener_service` (reads bank notifications on Android) |

## What fits the prayer app

1. **Flutter for phone and tablet on Android and iOS.** One codebase for the UI, the prayer-time engine,
   the database, sync and notifications.
2. **Drift with versioned migrations and schema dumps.** Exactly what our marks, rules and reminders need.
3. **One Drive file per device, merged by row.** It's the design we'd already chosen
   (`docs/design/data-and-backup.md`), proven in an app with a large user base. Two improvements over
   Cashew: a hybrid logical clock instead of plain `dateTimeModified` (a phone with a wrong clock can't win
   or lose wrongly), and the hidden `appDataFolder` instead of a visible folder, which is simpler for
   users who only want backup.
4. **App links for automation**. The same link works from Tasker or Automate on
   Android and from Shortcuts on iOS, so other apps can mark prayers through them.
5. **Native code only where the platform demands it**, as Cashew does for widgets.

## What not to copy

- **Global keys and a global settings map.** Use a proper state layer (Riverpod) and keep logic out of
  widgets so it can be tested. Cashew's 7,600-line `tables.dart` and 1,500-line `functions.dart` show
  where that leads.
- **Firebase.** Not needed: no shared data between users.
- **The code itself, unless we accept GPL-3.0.** Copying Cashew's files makes the prayer app GPL-3.0 (source
  published under the same licence). Learning from its structure and patterns doesn't.

## What Flutter can't do alone in this app

| Need | Platform | Native piece |
| --- | --- | --- |
| Exact adhan alarms, full-screen alert, restart after reboot | Android | `flutter_local_notifications` exact alarms plus a small Kotlin full-screen activity |
| Jamaat-based auto-silent (Do Not Disturb policy) | Android | Kotlin, `NotificationManager` with Do Not Disturb access |
| Live Update during jamaat and ending soon | Android 16 | Kotlin (`ProgressStyle`) |
| Wear OS app, Tile, complications | Wear OS | Kotlin: Tiles and complications have no Flutter support |
| Home Screen and Lock Screen widgets | Both | Kotlin `AppWidgetProvider`; Swift WidgetKit extension; `home_widget` passes data |
| Live Activity and Dynamic Island | iOS | Swift widget extension (ActivityKit) |
| Full adhan as an alarm | iOS | AlarmKit, through a small Swift plugin (`flutter_alarmkit` exists) |
| Shortcuts actions ("Mark prayer") | iOS | Swift App Intents |
| Automation intents for Tasker | Android | Kotlin broadcast receiver (marks without opening the app) |

Prayer times in Dart: the `adhan` package (a port of the MIT-licensed Adhan library) covers the
methods and the Hanafi/Shafi'i Asr; the extra rules in DESIGN.md §19 sit on top.

## Sources

- [Cashew on GitHub](https://github.com/jameskokoska/Cashew) and its source: `budget/lib/struct/syncClient.dart`,
  `budget/lib/database/tables.dart`, `budget/lib/widgets/util/appLinks.dart`,
  `budget/android/app/src/main/AndroidManifest.xml`, `budget/pubspec.yaml`
- [dev.co: Cashew overview](https://dev.co/databases/open-source/cashew)
