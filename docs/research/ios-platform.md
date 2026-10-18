# iOS: what the platform allows a prayer app (checked 16 Oct 2026)

The Android design assumes things iPhone doesn't allow, mainly that an app can silence the phone and play
a full adhan from a notification. This note lists what changes on iOS and why, so the iOS boards and
DESIGN.md §20 rest on facts.

## Device and chrome

- Design size: **iPhone 17, 402 × 874 pt** (iPhone 17 Pro is the same). Top safe area **62 pt** (status
  bar 54 pt plus the Dynamic Island), bottom **34 pt** for the home indicator. Read the real insets at run
  time; don't hard-code them.
- **Liquid Glass** is the system look since iOS 26; iOS 27 (current, Sept 2026) refines it: a user
  transparency slider, darker edges, a uniform toolbar when content scrolls under bars. Apps built with
  Xcode 27 can no longer opt out, so standard tab bars, navigation bars and sheets will be glass whatever
  the design says. The tab bar is a floating glass capsule (about 49 pt plus the 34 pt inset) that can
  shrink while scrolling.
- Implication: use the system tab bar, navigation bar and sheets, and design the content around them.
  Custom bars don't get the glass and look out of place.

## Adhan and alerts

| Need | Android design | iOS reality | iOS design |
| --- | --- | --- | --- |
| Full adhan, through silent mode | Alarm stream | **AlarmKit** (iOS 26+): third-party alarms on the Lock Screen and Dynamic Island, breaking through Silent and Focus. Firing UI is the system's; custom sounds were buggy in 26.0 (Apple said fixed in 26.1) and don't loop; volume follows the ringer | "Play the full adhan as an alarm" uses AlarmKit, with permission asked at the moment it's switched on |
| Adhan as a notification | Notification channel with the adhan | Notification sounds are capped at **30 s**; longer files are replaced by the default sound | "Notification" plays a short adhan (first takbeer, under 30 s) |
| Adhan as music | Media stream | No background playback without a running audio session | Dropped on iOS |
| Get through Focus | Channel importance | **Time Sensitive** interruption level (entitlement, user can turn it off per app). **Critical Alerts** are granted only for health and safety; an adhan won't qualify | Time Sensitive for adhan, jamaat and ending-soon; no Critical Alerts |
| Schedule weeks ahead | AlarmManager, unlimited | **64 pending local notifications** per app, the soonest kept, the rest dropped silently | Rolling window: about 5 days (5 prayers × 2 alerts a day + reminders). Refresh on launch, in background app refresh and when settings change. Settings shows "Alerts set through Wed 21 Oct" |

## Silencing for jamaat

iOS gives apps no way to turn on silent mode or a Focus. Focus filters only react after the user's
Focus changes, and are unreliable in the background. What does work is a **Shortcuts personal
automation**: "Arrive" (a location) and "Time of Day" triggers can run without asking, and the **Set
Focus** action turns Do Not Disturb on or off.

Design consequence:

1. **At the masjid (recommended):** the app walks the user through two automations: arrive at the
   masjid → Do Not Disturb on; leave → off. This silences only when they are actually there, which
   matches the Android "only at the masjid" option and doesn't depend on jamaat times shifting.
2. **One tap:** a "Silence for jamaat" shortcut (Do Not Disturb for 20 minutes) the user can put on the
   Action button, Control Center or Lock Screen.
3. Today shows which one is set up ("Silent at the masjid"), not a time window it can't enforce.

Fixed Time of Day automations don't follow jamaat times that move through the year, so they aren't
offered.

## Live Activities instead of the ongoing notification

- A Live Activity lasts up to **8 hours** active plus up to 4 more on the Lock Screen; updates have a
  budget. That fits the Android rule already in DESIGN.md: show it only in the 15 minutes before jamaat
  and in the ending-soon time, not all day.
- Presentations: Lock Screen banner, Dynamic Island **compact** (leading and trailing), **minimal**
  (when two activities share the island) and **expanded** (long press).
- AlarmKit countdowns also use a Live Activity, so the adhan alarm and the jamaat countdown share one
  visual language.

## Other platform pieces

- **Widgets (WidgetKit):** small, medium and large on the Home Screen; circular, rectangular and inline
  on the Lock Screen; StandBy uses the small ones. Widgets can have buttons (App Intents, iOS 17+), so
  "Mark prayed" works from a widget.
- **Calendar (EventKit):** iOS 17+ has **write-only** access, enough for "Add to calendar" without
  reading the user's calendar.
- **Qibla:** Core Location heading; iOS shows its own calibration prompt when needed.
- **Hijri:** Foundation has `Calendar(identifier: .islamicUmmAlQura)` for the Saudi calendar; the
  Pakistan forecast and feed are the same as on Android (`hijri-pakistan.md`).
- **Sync:** Google Drive, as on Android, so an iPhone and an Android phone read the same files.
  iCloud is not used for the shared data.
- **Haptics:** a light impact on marking a prayer.

## Sources

- [Apple: Wake up to the AlarmKit API (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/230/)
- [Scheduling alarms with AlarmKit](https://bleepingswift.com/blog/scheduling-alarms-with-alarmkit)
- [Apple forums: AlarmKit custom sound issues](https://developer.apple.com/forums/thread/802620)
- [Apple forums: AlarmKit volume](https://developer.apple.com/forums/thread/813519)
- [Apple: Local and remote notification guide (sound under 30 s)](https://developer.apple.com/library/archive/documentation/NetworkingInternet/Conceptual/RemoteNotificationsPG/SupportingNotificationsinYourApp.html)
- [Apple forums: 64 pending notification limit](https://developer.apple.com/forums/thread/811171)
- [Apple: Communication and Time Sensitive notifications (WWDC21)](https://developer.apple.com/videos/play/wwdc2021/10091/)
- [Critical Alerts entitlement](https://developer.apple.com/forums/thread/792320)
- [Adhan app using AlarmKit through Silent mode](https://github.com/shariqwaseem/adhan-app-ios)
- [Zad: why iPhone notifications stop after 30 s](https://zadapp.app/en/adhan/)
- [Apple: Personal automations in Shortcuts](https://support.apple.com/guide/shortcuts/create-a-new-personal-automation-apdfbdbd7123/ios)
- [Apple: Meet Focus filters (WWDC22)](https://developer.apple.com/videos/play/wwdc2022/10121/)
- [Apple forums: SetFocusFilterIntent not called in background](https://developer.apple.com/forums/thread/761593)
- [Apple forums: Live Activity maximum duration](https://developer.apple.com/forums/thread/797676)
- [Apple HIG: Live Activities](https://developer-rno.apple.com/design/human-interface-guidelines/components/system-experiences/live-activities)
- [iPhone 17 screen sizes](https://useyourloaf.com/blog/iphone-17-screen-sizes/)
- [9to5Mac: iOS 27 Liquid Glass changes](https://9to5mac.com/2026/05/12/ios-27-to-make-key-design-changes-to-streamline-liquid-glass-report/)
- [Ryan Thomson: Liquid Glass in iOS 27](https://www.ryanthomson.net/articles/liquid-glass-ios-27-first-impressions)
