# Build plan

Flutter app in `app/` (Android first, iOS from the same code once Xcode is installed), Wear OS as a
separate Kotlin module later. Design sources: `DESIGN.md`, `design/tokens/themes.json`,
`design/canvas/project/*.dc.html`, `docs/design/*`, `docs/research/*`.

Run from `app/`:

```bash
flutter test                      # engine, Hijri, jamaat, Today model, sync, marks DB, alert plan
flutter test --tags render --update-goldens   # screen renders in test/render/goldens/
flutter build apk --debug --dart-define=DEMO_NOW=2026-10-09T15:48:00+05:00
```

`DEMO_NOW` pins the clock to the Today board's moment (Fri 9 Oct 2026, 3:48 PM PKT).

## Layout

| Folder | What |
| --- | --- |
| `lib/core/engine` | Prayer times (own solar maths, cross-checked with `adhan` within 1 min for all of 2026 in 4 cities), school rules, phases (preferred, disliked, ending soon, late), jamaat rules, Pakistani Hijri date |
| `lib/core/sync` | Hybrid logical clock and the mark event (MARK / MARKED payload) |
| `lib/data` | Drift database (`drift_schemas/` holds the dumps), settings and marks repositories |
| `lib/features/<today\|…>` | Screens; view models are plain Dart and unit-tested |
| `lib/ui` | Theme generated from the tokens (`dart run tool/gen_tokens.dart <themes.json>`), type scale (`context.type`, Nastaliq in the Urdu interface), glyphs, icons |
| `lib/l10n` | English and Urdu strings (gen-l10n) |

## Milestones

| # | Milestone | State | Estimate |
| --- | --- | --- | --- |
| 1 | Skeleton, 5 themes light and dark, fonts, five-tab navigation | Done; Qibla, Calendar, Reminders and More are placeholders | |
| 2 | Engine with tests, Today with real Karachi times | Done in renders (`test/render/goldens/`); emulator run blocked, see below | |
| 3 | Alerts: adhan (alarm, notification or music), jamaat heads-up, ending soon, auto-silent (DND), notification bar and Android 16 Live Update | Done 19 Oct: plan, native alarms, adhan service, notification actions, Notifications, prayer sound and Auto-silent screens; checked on `Pixel_Dev` (adhan on the alarm stream, notification mark lands on Today) | |
| 4 | Tracker (how did you pray sheet), Calendar week/month/year, make-up list. Offer "with jamaat" on a started prayer with no jamaat time, or once a set jamaat has passed and "made up" only after the prayer's time ends; on time and late always (same rules as Raycast, 18 Oct). Labels everywhere, agreed 18 Oct: With jamaat, On time, Late, Made up (qaza), Missed; toast "{prayer} marked made up (qaza)". Clock rule for a mark without a choice: before the late boundary ontime, late boundary to end late, at or after the end madeup | Done 19 Oct: How did you pray sheet (Today button and rows, Month day panel), Week, Hijri Month with day panel, Year heatmap, To make up, Calendar badge. Red days start from the first marked day | |
| 5 | Settings, Locations, Calculation and per-prayer rules, Jamaat editor, Hijri settings, onboarding | Done 19 Oct in renders: More, Prayer time rules, Rules for each prayer, Jamaat times with rule, Jumu'ah and exception editors, Locations with offline city search and current location, Times shown, Language and numbers (Urdu digits, 24-hour, Urdu day parts), Hijri date, Qibla compass, Sun and moon, onboarding, launcher icon and splash (a stand-in from the masjid mark until an icon is designed). Not yet run on a device: location, compass, onboarding permissions. Timetable import left for later | |
| 6 | Widgets: Android AppWidgetProviders via home_widget; iOS WidgetKit later | Done 19 Oct: native AppWidgetProviders (no home_widget): Next jamaat 4×1, Today 4×2, Countdown 2×2, Tracker 2×2 with Mark prayed (clock rule, last night's Isha until Fajr). Dart writes a 15-day feed with the alert plan; native code picks now and the countdown, redraws each minute while a countdown shows (non-waking) and at each boundary. Widgets screen: look, Hijri, Add to home screen. Checked on `Pixel_Dev`. Widgets use system fonts: launchers can't load app fonts | |
| 7 | Drive sync (drive.appdata, one file per device) and automation hooks (MARK / MARKED / TIMES, app links) | Done 19 Oct, Drive untested (needs the Google client below): automation hooks checked on `Pixel_Dev` (MARK short and full form, MARKED, TIMES, mark link); sync engine with per-device SQLite files, last-writer-wins on the clock, shared settings, 30 daily copies, Restore a day and CSV export, tested with two simulated devices | |
| 8a | Wear OS: Kotlin module, Wear Compose app, Tile, complications (DESIGN.md §12, `Watch*.dc.html`), marks to and from the phone over the Data Layer | | 10-14 h |
| 8b | iOS extras: Live Activity, AlarmKit adhan, App Intents | Needs full Xcode | 8-10 h |

## Marks and sync (done ahead of milestone 7)

Every change, from a tap, the watch or automation, goes through `MarksRepository`:

- `markHere(key, status, prayedAt:)` writes the `marks` row, the `changes` row (entity `mark`, JSON
  value, `deleted` for an unmark, `hlc`) and returns the `MarkEvent` the platform layer broadcasts as
  `MARKED`.
- `applyRemote(event)` returns `applied`, `stale` (a newer change is here), `duplicate` (event id seen in
  the last 30 days), `own` (looped back) or `future` (sender's clock more than a day ahead).
- The clock resumes from the highest stamp in `changes` after a restart, so a slow phone clock can't
  lose a newer mark.
- Device id: `phone-xxxx`, made once and kept in settings. The watch will use `watch-xxxx`.

Wire format of an event (all strings, for Automate):

| Extra | Example |
| --- | --- |
| `id` | `0b5c…-4…` (UUID v4) |
| `key` | `2026-10-09/asr` |
| `status` | `jamaat`, `ontime`, `late`, `missed`, `madeup`, `none` |
| `prayed_at` | `2026-10-09T10:58:00.000Z`, empty for `missed` and `none` |
| `at` | `2026-10-09T11:00:00.000Z-0000`: UTC with ms, then a 4-digit counter; sorts as text |
| `device` | `phone-7f3a` |

`defaultPrayedAt` gives the time when the user names none: jamaat (or start) for `jamaat` and
`ontime`, the end for `late` and `madeup`.

## Drive sign-in setup

Drive sync stays off until the app has a Google sign-in client. In the Google Cloud console, in a
project of your choice:

1. APIs and services › Enable the **Google Drive API**.
2. OAuth consent screen: External, app name "Prayer times", scope `.../auth/drive.appdata` only
   (non-sensitive, so basic verification). Add yourself as a test user while it is in testing.
3. Credentials › Create an **Android** OAuth client: package `app.prayertimes`, SHA-1 of the signing
   key (debug for now: `cd app/android && ./gradlew signingReport`, Variant debug).
4. Credentials › Create a **Web application** OAuth client; copy its client id.
5. Build with `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>`.

## Automation hooks

Turn on in More › Backup and sync › Advanced › Connect another app. Android 8+ does not deliver
implicit broadcasts to the app, so Tasker or Automate must set the **package** to `app.prayertimes`:

```bash
adb shell am broadcast -a app.prayertimes.MARK -p app.prayertimes --es key 2026-10-19/asr --es status jamaat
adb shell am broadcast -a app.prayertimes.TIMES -p app.prayertimes --es days 14   # reply: app.prayertimes.TIMES_RESULT
adb shell am start -a android.intent.action.VIEW -d 'prayertimes://mark?key=2026-10-19/asr&status=jamaat'
```

TIMES_RESULT carries today's `<prayer>_start`, `_end`, `_late` (where it counts as late) and `_jamaat`
(ISO UTC, jamaat empty when none) and a `json` extra `{"days": [{"date", "prayers": [{"key", "start",
"jamaat", "end", "late", "status"}]}]}` for `days` (1 to 14) days; Jumu'ah is `YYYY-MM-DD/dhuhr`.
`app.prayertimes.TIMES_CHANGED` (extras `from`, `to`) is sent when a day's times change, so Tasker can
forward the new times.

MARK with only `key` and `status` is a mark made on the phone (announced as MARKED); with `id`, `at`
and `device` it merges by clock like another device (the full form). The design's https app link waits
for a domain; `prayertimes://mark` works now.

## Blocked or open

- `Pixel_Dev` could not run the app on 19 Oct: with the Mac heavily loaded by other work, the app's start timed out, then the emulator's system services crashed. Rerun the onboarding, location and Qibla checks when the Mac is quieter (or give the AVD 4 GB).

- Emulator: use `Pixel_Dev` (port 5558, no PIN) started with `-gpu swiftshader_indirect`. With `-gpu host`
  the app's first Flutter frame (Impeller, Vulkan) froze the whole emulator display, on `Pixel_Dev` and on
  `Pixel_Phone`. Software rendering works but Android's System UI is slow and shows "isn't responding".
- iOS: full Xcode (App Store, an Apple ID, about 15 GB).
- Debug alerts on a device: `adb shell am broadcast -n app.prayertimes/.DebugReceiver -a app.prayertimes.DEBUG_DUMP`
  (plan to logcat tag `PrayerDebug`), `DEBUG_FIRE --es id adhan/<date>/<prayer>` (fire one now).
