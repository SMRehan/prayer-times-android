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
- The offer: a dot on the More tab and a card at the top of More (and in More › About): Download the phone
  app (opens the APK in the browser; Android asks before installing over the app and the data stays), What's
  new (the release page), Send to watch.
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
4. Tap it with the app open → `PackageInstaller` session → Android's own "Update this app?" screen → the
   update installs over the running app; data stays. The staged file is deleted once the installed version
   is as new.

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

Known gap: the phone doesn't know the watch's version, so Send to watch is offered (in More › About) even when
the watch already has the latest build. The watch then receives the file and drops it, and the phone still
says "Sent".

Verified on a Pixel Watch 2 (Wear OS on Android 17, SDK 37), 28 Nov 2026: v3 → v4 installed through
`com.google.android.packageinstaller`, `INSTALL_SUCCEEDED`, data and the permission kept.

Gotchas found while testing:

- The confirmation is an activity, and Android blocks activity starts from the background
  (`Background activity launch blocked`). The install must be started while the watch app is in front, which
  is why it is a tap in the app rather than automatic on arrival.
- A locked watch drops wireless adb; keep it unlocked while testing.
- The update must be signed with the installed app's key and have a higher version code, or Android refuses it.

## 4. Reusing this in another app

What to copy, in order:

1. **CI**: build on every push, publish a Release on `v*` tags, name APKs `<app>-phone-<code>.apk` and
   `<app>-watch-<code>.apk`, version code = run number, version name from the tag, one signing key in
   secrets for both. (`.github/workflows/build.yml`, the `signingConfigs` blocks in both `build.gradle.kts`.)
2. **Phone check**: a GET of `releases/latest`, parse tag + build number from the asset name, compare with the
   installed version code, a setting to turn it off, once a day. (`app/lib/core/app_update.dart`,
   `app/lib/data/app_update_service.dart`, `app/lib/features/shell/app_update_controller.dart`.)
3. **Native bridge**: `appVersion` (name + code from `PackageManager`) and `openUrl` (https only).
4. **Phone → watch**: download on the phone, verify package name and version code with
   `getPackageArchiveInfo`, send over `ChannelClient` with the version in the channel path
   (`WatchUpdateSender.kt`).
5. **Watch install**: `REQUEST_INSTALL_PACKAGES` in the manifest, a `CHANNEL_EVENT` intent filter on the
   listener service (`pathPrefix="/update-apk"`), receive to a file, then a foreground tap runs a
   `PackageInstaller` session whose status receiver starts `EXTRA_INTENT` on `STATUS_PENDING_USER_ACTION`
   (`WatchInstaller.kt`).
6. **Docs for users**: the one-time adb grant above.
