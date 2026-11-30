# App updates: releases, the phone, the watch

How a new version gets from this repo to people's phones and watches without the Play Store, and how to
reuse the pattern in another sideloaded Android + Wear OS app.

## 1. Releasing (for the maintainer)

1. Push to `main`. GitHub Actions (`.github/workflows/build.yml`) builds both APKs on every push and keeps
   them as artifacts for 30 days. Nobody is told about these builds.
2. To ship a version, tag it and push the tag:

   ```bash
   git tag v1.1.0 && git push origin v1.1.0
   ```

   CI builds both APKs with version name `1.1.0` and version code = the run number, then publishes a GitHub
   Release with `prayer-times-phone-<run>.apk` and `prayer-times-watch-<run>.apk` attached.
3. That Release is what the apps look for. Drafts and pre-releases are ignored.

Signing: both APKs are signed with the same release key (repository secrets `KEYSTORE_BASE64`,
`SIGNING_STORE_PASSWORD`, `SIGNING_KEY_ALIAS`, `SIGNING_KEY_PASSWORD`; locally `app/android/key.properties`,
gitignored). Same key on phone and watch is required twice over: Android only installs an update signed like
the installed app, and the Wear Data Layer only connects apps signed alike. Lose the key and no installed copy
can ever be updated.

Version codes: CI's run number, so every CI build installs over the previous one. A local build is code 1
(phone) or 1 (watch, `VERSION_CODE` unset); installing a local build over a CI build needs `adb install -d`.

## 2. How the phone finds out

- `AppUpdateController` (Flutter) asks `https://api.github.com/repos/SMRehan/prayer-times-android/releases/latest`
  a few seconds after the app opens and when it comes back, at most once a day (6 hours after a failed check).
  One plain GET: no account, no id; GitHub sees the phone's IP address.
- `AppRelease.parse` reads the tag (`v1.1.0` → `1.1.0`) and the phone APK's build number from its file name,
  and compares that with the installed version code (`appVersion` over the native bridge). Newer → offered.
- The offer: a dot on the More tab and **one line** at the top of More and in More › About, e.g. "Update phone
  and watch to 1.1.3" (or just the phone or the watch, whichever is behind); What's new is in About. While it
  runs, the line itself shows the progress and the outcome. The button
  sends the watch app first, then updates the phone in the app (`PhoneUpdater`: download, check package and
  version code, `PackageInstaller` session). Updating the phone restarts the app, so it goes last. The first
  time, Android asks to allow "Install unknown apps" for Prayer times (the button opens that screen) and to
  confirm the install. Once the app installed itself, later updates can go through without asking
  (`setRequireUserAction(USER_ACTION_NOT_REQUIRED)`, Android 12+, the app must be its own installer of record).
- More › About › Check for new versions turns it off (on by default), with Check now and the last result.

## 3. How the watch gets it

The phone does the downloading; the watch has no browser and no GitHub call of its own.

1. The phone puts the latest release (name, code) in the feed it already sends the watch. A watch whose own
   version code is lower shows "Version 1.1.0 is out · Send it from your phone" under the date on Today.
2. **Send to watch** (phone): `WatchUpdateSender` downloads the watch APK from the release (GitHub hosts
   only), checks it is this package at the expected version code, and streams it to each connected watch over
   a Data Layer channel named `/update-apk/<code>/<name>`.
3. The watch (`WatchListener.onChannelOpened` → `WatchInstaller.receive`) saves it as `files/update.apk` and
   the line on Today becomes "Version 1.1.0 ready · Tap to install".
4. It installs straight away: silently when Android allows it (the watch app installed the build that's
   there, `USER_ACTION_NOT_REQUIRED`), otherwise Android wants a confirmation, and because the app is in the
   background then, it posts a "Prayer times 1.1.x ready · Tap to install" notification whose tap opens
   Android's confirm screen. The "ready · Tap to install" line on Today does the same from inside the app. The
   update keeps the data; the staged file and the notification go once the installed version is as new.
   The watch asks once for notification permission (Android 13+) when the app opens.

**One-time step per watch.** The watch app needs "Install unknown apps", and Wear OS has no screen to grant
it (the settings link lands on the main Settings page). Grant it once with adb; it survives updates until the
app is uninstalled:

```bash
adb -s <watch> shell appops set app.prayertimes REQUEST_INSTALL_PACKAGES allow
```

Without it, tapping the line says "Allow installs once with adb".

**Bootstrap: the first receiving build goes on by adb.** A watch can only accept an update from the phone
once it runs a build that has the receiver (v1.1.0, build 5, or later). A watch on an older build drops the
channel ("Failed to deliver message" in the watch log, "Channel closed unexpectedly" on the phone), so install
v1.1.0 or later on it once by adb along with the grant above. Every release after that can come from the
phone.

**The watch reports its version.** From 1.1.1 the watch puts a `/watch-version` data item (version code
and name) when the app opens, when a feed arrives and after an update installs (`MY_PACKAGE_REPLACED`). The
phone reads it (`watchVersion` over the native bridge, connected watches only) and offers Send to watch only
when the watch is behind, even when the phone itself is current ("Your phone has it; the watch app is older").
More › About shows both versions. A connected watch that never reported (1.1.0) gets no card or dot, since it
might be current; About still offers Send to watch for it.

Verified on a Pixel Watch 2 (Wear OS on Android 17, SDK 37), 28 Nov 2026: v3 → v4 installed through
`com.google.android.packageinstaller`, `INSTALL_SUCCEEDED`, data and the permission kept.

**Receive with `receiveFile`, never by reading the stream.** Play services starts the watch app in the
background to hand it the channel, and Android freezes background apps within moments. Reading the
`InputStream` in `onChannelOpened` got the app killed mid-transfer (`Killing … app.prayertimes … Sync
transaction while frozen`, then "Channel closed unexpectedly" on the phone; it worked only with the watch app
open). So the watch calls `ChannelClient.receiveFile(channel, uri, false)` and returns; Play services writes
the file even while the app is frozen, and `onInputClosed` (reason `CLOSE_REASON_NORMAL`) wakes the app to
check and stage it. The phone sends with `sendFile` and reports "Sent" on a normal `onOutputClosed`.

**Progress and confirmation (1.1.5).** The update line shows real progress: "Downloading 45%" (bytes from the
HTTP stream against its length), then "Sending to the watch 70%" (the phone writes the file into the channel in
32 KB chunks and counts what the link takes; the app is open, so the phone side isn't frozen, and the watch still
receives with `receiveFile`), then "Waiting for the watch to check it…". The watch answers over MessageClient
with `/update-staged` or `/update-rejected` (payload: the version code) once it has checked the file, and the
line ends on "Ready on the watch". A watch before 1.1.5 never answers; after 2 minutes the phone says "Sent".

**Leaving the app mid-update.** The download and the transfer run inside a short-lived foreground service
(`UpdateWorkService`, type `dataSync`, `FOREGROUND_SERVICE_DATA_SYNC`) with an "Updating" notification that
shows the same progress. Without it, leaving the app froze it within seconds and the chunked transfer (written
by the app) stalled. Start the service while the app is in front (the user's tap), and stop it when done.

**Downloads resume.** A dropped connection (a network switch: "Software caused connection abort") is retried up
to 3 times (2, 4, 6 s apart), each time with `Range: bytes=<have>-`; a 206 with a matching `Content-Range`
appends, a 200 starts over. Host checks run on every hop of every attempt; size and signer checks are unchanged.

Gotchas found while testing:

- "Tap to install" notifications need an IMPORTANCE_HIGH channel. At the default importance, Wear files the
  notification quietly in the list (no buzz, no pop-up) and users never see it. Importance can't be raised on
  an existing channel, so changing it needs a new channel id.

- The confirmation is an activity, and Android blocks activity starts from the background
  (`Background activity launch blocked`). The install must be started while the watch app is in front, which
  is why it is a tap in the app rather than automatic on arrival.
- A locked watch drops wireless adb; keep it unlocked while testing.
- The update must be signed with the installed app's key and have a higher version code, or Android refuses it.

## 4. Building a new phone + Wear OS app: do this from the first release

Everything above, minus the detours. Put all of it in **v1.0.0**, so no installed watch ever lacks the receiver
and nobody needs the adb bootstrap install. (The one-time permission grant is still needed; Wear OS has no
screen for it.)

**Day one, before the first release**

1. **One signing key for both apps**, generated once, stored outside the repo and in a password manager, and
   in CI secrets (`KEYSTORE_BASE64`, `SIGNING_STORE_PASSWORD`, `SIGNING_KEY_ALIAS`, `SIGNING_KEY_PASSWORD`).
   Both `build.gradle.kts` files read it from a gitignored `key.properties` or the `SIGNING_*` environment
   variables and fall back to the debug key. Never ship a build signed with the debug key: changing keys later
   means uninstalling, which loses data (we had to copy app data across with a debuggable build to switch).
2. **Same `applicationId` on phone and watch** (the Data Layer pairs apps by package and key).
3. **CI** (`.github/workflows/build.yml`): build both on every push; on a `v*` tag publish a Release. Version
   code = run number (both apps, from `VERSION_CODE`); version name from the tag (`--build-name` for Flutter,
   `VERSION_NAME` read in the watch's Gradle file). Assets named `<app>-phone-<code>.apk` and
   `<app>-watch-<code>.apk`; the apps parse the code from the name.

**In the phone app**

4. **Native bridge**: `appVersion` (`PackageManager` name + `longVersionCode`), `openUrl` (https only),
   `watchVersion` (connected nodes + the `/watch-version` items whose host is a connected node; report the
   lowest), `sendWatchUpdate`.
5. **Update check**: GET `api.github.com/repos/<owner>/<repo>/releases/latest` a few seconds after start and
   on resume, at most daily (6 h after a failure), skip drafts and pre-releases, store the result on the device
   only. A settings switch, on by default, that says GitHub sees the phone's IP address. Tests with
   `MockClient`, and no request at all when there is no Android (render tests).
6. **The offer** (`UpdateOffer`): one button that sends the watch app (when the watch is behind, by its
   reported code) and then updates the phone in the app (when the phone is behind), a dot on the settings tab,
   a card at the top of it, and What's new. Nothing when both are current.
6a. **Downloads**: follow redirects by hand (`instanceFollowRedirects = false`) and check every hop against
   GitHub's hosts (`github.com`, `objects.githubusercontent.com`, `release-assets.githubusercontent.com`, the
   current file host); cap at 150 MB (the phone APK is ~77 MB: a 50 MB cap silently broke every in-app phone
   update in 1.1.2a and 1.1.3); then check `getPackageArchiveInfo`'s package and version code and that
   its signer (SHA-256 of `signingInfo.apkContentsSigners`) matches the installed app's.
6b. **Phone self-update** (`PhoneUpdater`): `REQUEST_INSTALL_PACKAGES`; if `canRequestPackageInstalls()` is
   false, open `ACTION_MANAGE_UNKNOWN_APP_SOURCES` for the package; download, check package and version code,
   `PackageInstaller` session with `setAppPackageName` and `USER_ACTION_NOT_REQUIRED`; on
   `STATUS_PENDING_USER_ACTION` start `EXTRA_INTENT` only while the app is in front
   (`ActivityManager.getMyMemoryState`), otherwise post a "Tap to install" notification. If the in-app update
   fails, the next tap opens the APK in the browser as a fallback. No file picker anywhere.
7. **Send to watch** (`WatchUpdateSender`): download from GitHub hosts only, cap the size, check
   `getPackageArchiveInfo` package name and version code, send with `ChannelClient.sendFile` on
   `/update-apk/<code>/<name>` and wait for a normal `onOutputClosed`, report sent / no watch / download failed / send failed under the row.
8. **The feed to the watch** carries the latest release (name, code), so the watch can say it's behind even
   before anything is sent.

**In the watch app**

9. Manifest: `REQUEST_INSTALL_PACKAGES`; on the `WearableListenerService`, a `CHANNEL_EVENT` filter with
   `pathPrefix="/update-apk"` next to the feed's `DATA_CHANGED` filter; a non-exported receiver for install
   results.
10. `onChannelOpened` → `ChannelClient.receiveFile` into `files/update.part` and return at once (never read
    the stream in the listener: the frozen app gets killed); `onInputClosed` with a normal close → check the
    archive's package and version code, rename to `update.apk`, keep code and name in prefs.
11. **Report the version** (`/watch-version` data item) on app start, on each feed and on
    `MY_PACKAGE_REPLACED`.
12. **Install as soon as it's staged**, with `USER_ACTION_NOT_REQUIRED` (silent once the app is its own
    installer of record). If Android answers `STATUS_PENDING_USER_ACTION`, don't start the confirm screen from
    the background (Android blocks it): post a notification whose tap is a `PendingIntent` for `EXTRA_INTENT`.
    From a tap inside the open app, start it directly. `POST_NOTIFICATIONS`, asked once on app start. Delete
    the staged file and the notification once the installed code catches up. Say "Allow installs once with
    adb" when `canRequestPackageInstalls()` is false.

**For users** (put in the README): sideload both APKs from the Releases page the first time, then run once per
watch `adb shell appops set <package> REQUEST_INSTALL_PACKAGES allow`. Everything after that updates from the
phone.

**Testing it**: release builds aren't debuggable, so test the watch install with a debuggable build re-signed
with the release key (`apksigner`), version code above the installed one, and a debug-only exported receiver
that installs `files/update.apk`. Keep the watch unlocked (a locked watch drops wireless adb), and start the
install with the watch app in front.

Code to copy from this repo: `app/lib/core/app_update.dart`, `app/lib/data/app_update_service.dart`,
`app/lib/features/shell/app_update_controller.dart`, `app/lib/features/shell/update_card.dart`,
`app/android/app/src/main/kotlin/app/prayertimes/WatchUpdateSender.kt`,
`app/android/wear/src/main/kotlin/app/prayertimes/wear/WatchInstaller.kt`, `.github/workflows/build.yml`.
