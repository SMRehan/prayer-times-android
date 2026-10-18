# Data, backup and sync

Decided design for keeping prayer data safe and in sync: across a user's own phones and tablets for
everyone. The app does not sync Google Tasks itself.

**Revised 17 Oct 2026.** The app gets automation hooks (app links
and Android intents) that Tasker or Automate on the phone use to pass marks to and from other apps.
Drive stays for backup and for syncing a user's own devices, in the hidden app folder, the way
Cashew does it (`docs/research/cashew.md`).

## Goals

1. **Everyone**: the record survives a lost phone, works offline, and stays private. No account with us,
   no server of ours, no paywall.
2. **Everyone with two devices**: phone and tablet show the same marks.
3. **Automation users**: a mark on the phone or watch reaches other apps within seconds, and a mark
   made in another app reaches the phone before it nags.

## Options considered

| Option | For | Against | Verdict |
| --- | --- | --- | --- |
| Google Tasks as the sync channel | Familiar to many users | Sensitive permission with Google verification and a 100-user cap; dates only; no place for status | Rejected |
| Firebase / Firestore | Real-time, offline cache built in | Religious data in our cloud (GDPR special category), running costs, accounts to manage | Rejected |
| One SQLite backup file in Drive | Simple | One file, many writers: a second phone overwrites the first | Replaced by the design below |
| **One file per device in the user's Drive, merged by key** | User owns the data; no server; narrow non-sensitive permission; any number of devices | Phone learns about others' changes by checking, not instantly | **Chosen for backup and own devices** |
| **Automation hooks: app links and intents, driven by Tasker or Automate** | Seconds both ways; useful to any automation user | Needs an automation app on the phone | **Chosen for connecting other apps** |
| App sends to a server and gets UnifiedPush back | Seconds both ways, no Tasker | A server integration in the app that almost nobody else uses | Not in v1 |

The pattern is the one DecSync uses for calendars and contacts: a shared folder, one writer per area,
everyone reads everyone. The merge rule is last-writer-wins per key with a hybrid logical clock, the
standard way to make LWW safe when device clocks drift.

## The design

### On each device

The app's database (Room/SQLite) is the working record. Every change is also written to a small
**change table** as one row per key, keeping only the latest value:

| Column | Meaning |
| --- | --- |
| `entity` | `mark`, `setting`, `jamaat_rule`, `jamaat_exception`, `reminder`, `place`, `masjid` |
| `id` | The key: `2026-10-09/asr` for marks (Friday keeps `dhuhr`), the setting name, or the row id |
| `value` | JSON. Marks: `{"status": "jamaat", "prayed_at": "2026-10-09T15:58:00+05:00"}` |
| `deleted` | 1 for an unmark or a removal (kept 90 days, then dropped) |
| `hlc` | Hybrid logical clock: wall time in ms, a counter, and the device id |

Status values: `jamaat`, `ontime`, `late`, `missed`, `madeup`. A year of marks is about 1,800 rows.

### In the user's Google Drive

```
Drive app data folder (hidden from the user's file list):
  sync-phone-7f3a.sqlite   ← written only by that phone
  sync-tablet-02bc.sqlite  ← written only by that tablet
  history-2026-10-09.sqlite ← one merged copy a day, last 30 days
```

- Each device file holds that device's change table plus a `meta` table (`format_version`,
  `device_id`, `device_name`, `exported_at`). The format is versioned and documented: it is the
  contract other apps read, not the app's internal tables.
- **Permission**: `drive.appdata` only: a hidden folder that only this app can see, rated non-sensitive by
  Google (basic verification, no user cap). Cashew uses the same scope.

### Merge rule

For every `(entity, id)`, the row with the highest `hlc` wins across all device files. Ties break on the
device id, so every device reaches the same result. A device's clock moves forward to the
highest clock it has seen, so a phone with a slow clock can't lose a newer mark; the app ignores
remote clocks more than a day in the future.

### When things move

| Event | What happens |
| --- | --- |
| A mark on the phone or watch | Phone writes its device file about 30 s later |
| A settings or rule change | Written after 10 min of quiet |
| Phone checks other devices' files | Every 15 min in the background, when the app opens, after each silent window, and right before any "Did you pray?" or make-up reminder |
| Nightly | Phone writes `history/<date>.sqlite` and deletes copies older than 30 days |

### What the user sees

- **Settings › Backup and sync**: one switch, "Keep my record in Google Drive". Shows the account, the
  last sync, devices that share the record ("This phone", "Tablet"), "Sync now", "Restore a
  day" and "Export as a spreadsheet" (CSV).
- **New phone**: onboarding offers "Restore from Google Drive"; signing in merges every device file, so
  nothing is lost even if the old phone is gone. The new phone gets its own file.
- **Without signing in**: everything works on the phone; Android's own backup keeps a silent copy
  (up to 25 MB per app) for a phone-to-phone restore during setup.
- **Advanced › Automation**: lists the app links and intents below, with a copy button for each. Off
  unless the user turns it on (so no other app can mark prayers by default).

## Automation hooks

The app accepts marks from other apps and announces its own, so Tasker, Automate or iOS Shortcuts can
connect it to anything. Keys and status values are the same as in the change table.

| Direction | Android | iOS |
| --- | --- | --- |
| Mark a prayer | Broadcast intent `app.prayertimes.MARK` with extras `id`, `key` (`2026-10-09/asr`), `status` (`jamaat`, `ontime`, `late`, `missed`, `madeup`, or `none` to unmark), `prayed_at` and `at` (below). No screen opens | App Intent "Mark prayer" for Shortcuts, same fields |
| Open a prayer to mark by hand | App link `https://<app domain>/mark?key=2026-10-09/asr&status=jamaat` | Same universal link |
| A prayer was marked here | Broadcast `app.prayertimes.MARKED` with `id`, `key`, `status`, `prayed_at`, `at`, `device` | Shortcuts automation "When the app closes" runs App Intent "Marks since" |
| Read today's times | App link and intent `app.prayertimes.TIMES` returning start, jamaat and end per prayer | App Intent "Today's times" |

A mark from automation goes through the same path as a tap: change table, clock, Drive file. Marks that
arrive with the device's own id are ignored, so a mark can't loop back.

Fields:

| Field | Meaning |
| --- | --- |
| `id` | A UUID per event, so a retried message is applied once |
| `key` | `YYYY-MM-DD/<fajr|dhuhr|asr|maghrib|isha>`; Friday stays `dhuhr` |
| `status` | `jamaat`, `ontime`, `late`, `missed`, `madeup`, `none` (unmarked) |
| `prayed_at` | When the prayer was actually prayed, not when it was tapped: the time given, or jamaat (or start) for "on time" and the prayer's end for "late" when no time is given. Empty for `missed` and `none`. |
| `at` | When the mark was made (the hybrid clock), as `2026-10-09T11:00:00.000Z-0000`: UTC with milliseconds, then a 4-digit counter, so stamps sort as text. Used only to settle conflicts: latest wins, ties go to the device id |
| `device` | `phone-7f3a` |

## Calendar events

"Add to calendar" is a per-device setting: it is stored with a `device_id`, so only the device that
turned it on writes events. Events go in through Android's calendar provider (`WRITE_CALENDAR`): into a
calendar the user picks (a Google calendar then syncs them everywhere, including the Mac) or into a
local "Prayer times" calendar the app creates. The app keeps the ids of the events it wrote and only
ever edits or deletes those.

## Privacy and limits

- The record is religious data. It lives only on the user's devices and in their own Drive; the privacy
  policy says so and that we never see it.
- Automation is off by default, and only apps on the same phone can send the mark intent. An app link
  opens the app and asks before it saves a mark.
- Google Tasks directly in the app is not in v1; it could come back later as an extra.

## Sources

- [Choose Google Drive API scopes](https://developers.google.com/workspace/drive/api/guides/api-specific-auth)
- [OAuth 2.0 scopes for Google APIs](https://developers.google.com/identity/protocols/oauth2/scopes)
- [Requesting minimum scopes](https://support.google.com/cloud/answer/13807380?hl=en)
- [mybook PR #74: drive.file only sees files from the same OAuth client](https://github.com/mohsin555-design/mybook/pull/74)
- [Drive push notifications for changes](https://developers.google.com/workspace/drive/api/guides/push?hl=en)
- [WorkManager periodic work: 15-minute minimum](https://developer.android.com/reference/androidx/work/PeriodicWorkRequest)
- [Android Auto Backup](https://developer.android.com/identity/data/autobackup)
- [DecSync review](https://thenewleafjournal.com/decsync-review/)
- [DecSync for Radicale](https://pypi.org/project/radicale-storage-decsync)
- [ObjectBox: syncing concurrent changes with a hybrid logical clock](https://sync.objectbox.io/syncing-concurrent-changes)
- [hlc package: compare wall, counter, then writer id](https://pkg.go.dev/github.com/ionalpha/flynn/hlc)
- [Yjs discussion: LWW on wall time favours bad clocks](https://discuss.yjs.dev/t/locking-using-yjs/801/4)
