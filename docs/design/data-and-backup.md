# Data, backup and sync

Decided design for keeping prayer data safe and in sync: across a user's own phones and tablets for
everyone. The app does not sync Google Tasks itself.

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
| **One file per device in the user's Drive, merged by key** | User owns the data; no server; narrow non-sensitive permission; any number of devices | Phone learns about others' changes by checking, not instantly | **Chosen** |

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
My Drive / Prayer Times /
  devices/
    phone-7f3a.sqlite      ← written only by that phone
    tablet-02bc.sqlite     ← written only by that tablet
  history/
    2026-10-09.sqlite      ← one merged copy a day, last 30 days
```

- Each device file holds that device's change table plus a `meta` table (`format_version`,
  `device_id`, `device_name`, `exported_at`). The format is versioned and documented: it is the
  contract other apps read, not the app's internal tables.
- **Permission**: `drive.file` only, which Google rates non-sensitive (basic verification, no user cap).
  It lets the app see only the files it created.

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
- **Advanced › Connect another app**: creates a file another app may write to and shows its name. Off
  unless the user turns it on.

## Calendar events

"Add to calendar" is a per-device setting: it is stored with a `device_id`, so only the device that
turned it on writes events. Events go in through Android's calendar provider (`WRITE_CALENDAR`): into a
calendar the user picks (a Google calendar then syncs them everywhere, including the Mac) or into a
local "Prayer times" calendar the app creates. The app keeps the ids of the events it wrote and only
ever edits or deletes those.

## Privacy and limits

- The record is religious data. It lives only on the user's devices and in their own Drive; the privacy
  policy says so and that we never see it.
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
