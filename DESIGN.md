# DESIGN.md

The design rules for the prayer app (Android phone, home-screen widgets, Wear OS). Read this before
building or changing any screen. The boards in `design/canvas/project/` follow it; the token values live in
`design/tokens/themes.json`; the reasoning behind each rule is in `docs/design/review.md`.

## 1. Direction

**Calm, exact, quiet.** The app is opened five or more times a day for a few seconds: check the time,
see the jamaat, mark the prayer, put the phone away. Everything serves that glance.

- Design read: an Android utility for practising Muslims, used in short glances, with a calm minimalist
  language, built on Material 3 structure (bottom nav, top app bars, switches) with our own type, colour
  and status glyphs.
- One coloured surface per screen at most: the Today header (Classic, Dynamic, Night). Everything else is
  the page colour.
- Prayer names are shown in Urdu Nastaliq by default (فجر ظہر عصر مغرب عشاء, جمعہ on Fridays), with an
  English option.
- The jamaat time is the time you act on. Wherever start and jamaat both appear, jamaat is the stronger
  one.
- No paywall, no "Pro", no upsell anywhere. Tile, themes and all 11 times are free.
- Nothing from the reference app's name, icon, colours or adhan recordings.

## 2. Typography

| Role | Face | Size / line-height | Weight | Notes |
| --- | --- | --- | --- | --- |
| Prayer name, hero | Noto Nastaliq Urdu | 34px / 2.0 | 600 | `lang="ur" dir="rtl"` on the element |
| Prayer name, list | Noto Nastaliq Urdu | 20px / 2.0 (extras 16px) | 400 | Never `overflow: hidden` on Nastaliq |
| Urdu UI text | Noto Nastaliq Urdu | 15px / 2.0 minimum | 400 | Only in the Urdu interface |
| Arabic UI text | IBM Plex Sans Arabic | as Latin | as Latin | |
| Display numbers | IBM Plex Sans | 28–52px / 1.1 | 600 | `letter-spacing: -0.02em`, tabular figures |
| Screen title | IBM Plex Sans | 22px / 1.25 | 600 | `letter-spacing: -0.01em` |
| Body, row label | IBM Plex Sans | 16px / 1.4 | 500 | |
| Times in lists | IBM Plex Sans | 15px / 1.4 | 400 start, 600 jamaat | `font-variant-numeric: tabular-nums` |
| Secondary | IBM Plex Sans | 13px / 1.4 | 400 | colour `ink2` |
| Caption, nav label | IBM Plex Sans | 12px / 1.3 | 500 | 12px is the floor (11px only for watch weekday initials) |

- Latin face: **IBM Plex Sans** (400/500/600), not Inter. Chosen for its tabular figures, its open
  shapes at 12–13px and its Arabic sibling, IBM Plex Sans Arabic.
- Sentence case everywhere. No all-caps labels, no tracked small caps.
- Hierarchy comes from weight and colour first, size second.
- Text scales with the system font size. Layout uses `min-height`, never fixed heights around text; lists
  scroll. Test at 100%, 130% and 200%.
- Times are always written the same way on a screen: `3:55 PM` (12-hour) in English, or 24-hour if the
  user picks it.
- Ranges read `3:53 to 4:10` (Urdu `تا`). No en or em dashes in the interface. One `·` per line at most.

## 3. Colour

OKLCH throughout. One brand hue (green-teal, 175) carries structure; one signal hue (amber, 80) means
**now** and nothing else. Status colours are fixed across themes in meaning and always paired with a
distinct glyph shape.

### 3.1 Token layers

1. **Primitive**: raw OKLCH values, e.g. `teal-33 = oklch(33% 0.035 175)`, `amber-82 = oklch(82% 0.12 80)`.
2. **Semantic** (per theme, the table below): `bg`, `surface`, `ink`, `ink2`, `brand`, `signal`, status.
3. **Component**: `nav.activeBg → navActiveBg`, `switch.on → switchOn`, `todayHeader.bg → brand`,
   `button.primary.bg → btnBg`, `row.now.bg → rowNow`, `glyph.later → later`.

Components never use primitives directly. Source of truth: `design/tokens/themes.json`.

### 3.2 The five themes

| Token | Classic | White | Dynamic (sample: moss wallpaper) | Night | Black |
| --- | --- | --- | --- | --- | --- |
| `bg` | `oklch(97.5% 0.006 170)` | `oklch(99.2% 0.002 170)` | `oklch(97.5% 0.008 125)` | `oklch(19% 0.012 175)` | `oklch(14% 0.006 175)` |
| `surface` | `oklch(99.3% 0.003 170)` | `oklch(99.2% 0.002 170)` | `oklch(99.3% 0.004 125)` | `oklch(23% 0.014 175)` | `oklch(18% 0.008 175)` |
| `sunken` | `oklch(93% 0.012 170)` | `oklch(94.5% 0.008 170)` | `oklch(93% 0.014 125)` | `oklch(26% 0.014 175)` | `oklch(21% 0.01 175)` |
| `ink` | `oklch(24% 0.02 175)` | `oklch(24% 0.02 175)` | `oklch(24% 0.02 125)` | `oklch(93% 0.008 170)` | `oklch(93% 0.008 170)` |
| `ink2` | `oklch(43% 0.02 175)` | `oklch(43% 0.02 175)` | `oklch(43% 0.025 125)` | `oklch(76% 0.015 170)` | `oklch(76% 0.015 170)` |
| `line` | `oklch(90% 0.01 170)` | `oklch(91% 0.008 170)` | `oklch(90% 0.012 125)` | `oklch(31% 0.012 175)` | `oklch(26% 0.008 175)` |
| `brand` (Today header) | `oklch(33% 0.035 175)` | = `bg` | `oklch(35% 0.05 125)` | `oklch(27% 0.03 175)` | = `bg` |
| `onBrand` | `oklch(97% 0.008 170)` | = `ink` | `oklch(97% 0.01 125)` | `oklch(95% 0.008 170)` | `oklch(95% 0.008 170)` |
| `btnBg` / `btnInk` | 97% / 28% teal | teal 33% / 97% | 97% / 30% moss | 90% / 22% | 90% / 22% |
| `rowNow` | `oklch(92.5% 0.022 175)` | `oklch(94.5% 0.015 175)` | `oklch(92.5% 0.03 125)` | `oklch(27% 0.025 175)` | `oklch(22% 0.015 175)` |
| `signal` / `onSignal` | amber 82% / 24% | same | same | same | same |
| `now` | `oklch(55% 0.12 70)` | same | same | `oklch(80% 0.13 80)` | same as Night |
| `jamaat` | `oklch(38% 0.06 165)` | same | `oklch(38% 0.06 140)` | `oklch(74% 0.09 165)` | same as Night |
| `late` | `oklch(52% 0.12 65)` | same | same | `oklch(80% 0.13 80)` | same as Night |
| `missed` | `oklch(52% 0.15 30)` | same | same | `oklch(72% 0.14 30)` | same as Night |
| `madeup` | = `ink2` | = `ink2` | = `ink2` | = `ink2` | = `ink2` |
| `later` | `oklch(60% 0.015 175)` | same | `oklch(60% 0.02 125)` | `oklch(57% 0.015 175)` | `oklch(55% 0.012 175)` |
| `switchOn` / `switchKnob` | teal 33% / 97% | same | moss 35% / 97% | jamaat 74% / 20% | same as Night |

Rules:

- **No pure black.** Black theme's floor is `oklch(14% …)`; the watch uses `oklch(15% 0.01 175)`.
- **Amber means "now" and "best time over"**: the current prayer, the next jamaat pill, the countdown,
  and the disliked part of a prayer's time on the phase strip. Never decoration, never a switch.
- **Widgets** follow the app theme. **The watch** always uses its own dark set (Black values).
- **Dynamic** derives `brand`, neutrals and `jamaat` hue from Material You; `signal`, `late` and `missed`
  stay fixed so meaning never shifts.

### 3.3 Contrast (checked)

Every pair below was computed from the OKLCH values (script: WCAG relative luminance after OKLCH → sRGB)
and passes in all five themes:

- Text 4.5:1: `ink`/`bg`, `ink2`/`bg`, `ink2`/`surface`, `ink2`/`sunken`, `ink`/`rowNow`, `onBrand`/`brand`,
  `btnInk`/`btnBg`, `onSignal`/`signal`, `navInk`/`navBg`, `navActiveInk`/`navActiveBg`, `danger`/`bg`.
- Non-text 3:1: every status glyph on `bg` and `rowNow`, `later` on `surface`, switch knob on track,
  progress fill on track.
- One documented exception: the amber pill on the White theme's white header is 1.7:1 against the
  page; the pill is not a control and its text is 9:1 on amber.

## 4. Status glyphs

One set, everywhere (Today, Tracker, widgets, watch, notifications). 20–22px in lists, 18px in widgets.

| State | Glyph | Colour | Label |
| --- | --- | --- | --- |
| With jamaat | Filled circle, white check | `jamaat` / `onJamaat` | "With jamaat" |
| On time | Ring, check inside | `jamaat` | "On time" |
| Late | Tinted disc, clock hands | `lateFill` / `late` | "Late" |
| Missed | Dashed ring, cross | `missed` | "Missed" |
| Made up | Ring, return arrow | `madeup` | "Made up" |
| Now | Ring with centre dot | `now` | "Now" |
| Later | Plain ring | `later` | "Later today" |
| Not a prayer (Sunrise, Midnight…) | 6px dot | `later` | "Time, not a prayer" |

## 5. Space, shape, layout

- **8pt grid**: 4, 8, 12, 16, 24, 32, 48. Page gutter 16px (20px for text-only rows). Row gaps 2px; section
  gaps 24px.
- **Touch targets**: 48×48px minimum, 8px between adjacent targets.
- **Radii**: 8px (chips, code), 12px (rows, small buttons), 16px (buttons, cards), 28px (Today header's
  bottom corners, widgets). Pills (999px) only for status tags and the nav's active indicator.
- **Cards**: only where a group needs a boundary (Tracker week grid, settings groups). **Never a card
  inside a card**; inside a card, group with spacing or a hairline.
- **Lists**: hairline between rows *or* a card around the group, never both on every row.
- **Screens with a long list scroll**; fixed: the Today header and the bottom nav. A 24px fade at the
  bottom of a scroll area tells you there is more.
- **RTL**: logical properties only (`padding-inline`, `margin-inline`, `inset-inline`, `text-align:
  start/end`). Times, numbers and ranges sit in `<bdi dir="ltr">` so they don't reorder. Chevrons and the
  back arrow flip; the progress bar fills from the start edge; the clock and the Qibla compass do not
  mirror.

## 6. Motion

Tokens: **150ms** (feedback), **300ms** (move, sheet), **500ms** (rare, full-screen),
easing `cubic-bezier(0.16, 1, 0.3, 1)` for everything that enters or moves. No bounce, ever.

| What | Motion | Duration | Why |
| --- | --- | --- | --- |
| Press on any button or row | `scale(0.97)` on press (pointer-down), back on release | 150ms | Instant feedback |
| Status glyph changes (Mark prayed) | Cross-fade, new glyph from `scale(0.95)` | 150ms | State change, seen often |
| Current-row highlight moves to the next prayer | Highlight slides to the new row | 300ms | Spatial continuity, 5 times a day |
| Sheet opens / closes | Up from the bottom edge / back down the same edge, drag to dismiss with release velocity | 300ms in, 150ms out | Same path both ways; exit faster |
| Full-screen adhan alert | Opacity + 16px rise | 500ms in, 150ms out | Rare, important |
| Countdown, progress bar, clock | No animation; updates once a minute | 0 | Seen constantly |
| Tab switch, theme switch | No movement; theme cross-fades so brightness doesn't jump | 150ms | Frequent; avoid flashes |

- Animate `transform` and `opacity` only.
- **Reduced motion** (`prefers-reduced-motion`, Android "Remove animations"): no movement at all;
  cross-fades of 150ms only. The highlight jumps.
- Haptics: one light tick when a prayer is marked; none elsewhere.

## 7. Accessibility (WCAG 2.1 AA)

- Contrast as §3.3. Status never by colour alone (§4).
- Every control has a role and a name: `<button>`, `<a href>`, `role="switch"` + `aria-checked`, icon-only
  buttons carry `aria-label`, decorative SVG `aria-hidden="true"`, meaningful SVG `role="img"` +
  `aria-label`.
- Prayer names carry `lang="ur"` so TalkBack reads them in Urdu; English name follows as visible text or
  in the label.
- 200% text without loss of content (1.4.4); 320px width without horizontal scroll (1.4.10).
- Focus order follows the visual order; focus ring 2px `ink` with 2px offset.
- Every swipe or drag has a button alternative.

## 8. Copy

- Plain and specific: "Mark Asr prayed", "Silent 3:53 to 4:10", "Jamaat in 7 min", "Jamaat now".
- No exclamation marks, no "Oops", no filler verbs.
- Counts pluralise properly ("1 min", "2 min"; "1 prayer to make up").
- Placeholders that need real data stay in brackets: `[YOUR MASJID]`, `[APP NAME]`.

## 9. States every screen needs

- **Empty**: Tracker's first week: "Mark a prayer on Today and it shows here." Agenda with no reminders:
  "Add a reminder timed from a prayer, like leaving 10 minutes before jamaat."
- **Loading**: times are computed on the device, so no spinners on Today; Masjids nearby uses row-shaped
  placeholders.
- **Error**: inline and specific ("Google Tasks didn't answer. Marks are saved and will sync later.").
- **Edge**: jamaat 0–1 min after the start (silence clamps to the start, adhan always plays); "Jamaat now"
  from 0 to +5 min; after the silent window, the "Did you pray?" prompt.

## 10. The No list

- No purple or blue AI gradients; no gradients at all except the 24px scroll fade.
- No cards in cards.
- No bounce or elastic easing; no spring overshoot.
- One primary button per view, at most.
- No Inter, Roboto or Arial.
- No emoji, as icons or in copy.
- No pure black (`#000`).
- No all-caps labels, no em or en dashes, no more than one `·` per line.
- No colour-only status.
- No text under 12px (watch weekday initials excepted).
- No touch target under 48px.
- No fake status bars or keyboards in mockups.
- No paywall, "Pro" badge or upsell.
- Nothing taken from the reference app's name, icon, colours or adhan audio.

## 11. User options (not design decisions)

Preferences people disagree about are settings, each previewed live where it is chosen:

- **Language and numbers** (Settings): interface language (English, Urdu, Arabic, as phone); prayer names
  (Urdu Nastaliq, English, Arabic); digits (Western default, Urdu); clock (12-hour, 24-hour, as phone
  default). The Urdu 12-hour clock uses part-of-day words instead of AM/PM.
- **Widget setup** (shown when a widget is added): look (as app, light, dark, see-through), Hijri date,
  prayers shown, tap action, and what gives way at large text (hide start times by default).
- **Play the adhan and alerts as** (Settings › Notifications): Alarm (default; sounds on silent and
  vibrate), Notification (follows the ringer) or Music (media volume, headphones, Bluetooth, car).
  "Fajr always as an alarm" is on by default.
- **Calendar Year view**: Months, Every day or By prayer; the last choice is remembered.
- **Hijri date source** (Settings > Hijri date): Pakistan (Ruet-e-Hilal Committee, default in Pakistan),
  Umm al-Qura, calculated, or the masjid's timetable; adjust by hand ±2 days; new date at Maghrib.
- **Watch** (Settings > Watch): times shown, the Prayed button (ask how I prayed, or one tap decided by
  time), vibrate at adhan, tap before jamaat, adhan on the watch speaker, silence the watch with the phone.

## 12. Watch and complications

- Round 360px boards; content stays inside the inner 80% circle; lists narrow towards the top and bottom
  and show a curved scroll indicator on the right edge.
- Surfaces: watch background `oklch(15% 0.01 175)`, wells `oklch(24% 0.012 175)`, status glyphs from the
  Black theme. One primary button (jamaat green) per screen.
- Screens: home, today's times, this week, how did you pray, make up a missed prayer, adhan alert (cover
  to stop), jamaat heads-up, settings, complication picker, Qibla, Hijri month, Tile (before and after
  marking).
- Complication sources and types:

| Source | Short text | Ranged value | Long text | Icon |
| --- | --- | --- | --- | --- |
| Next prayer | name + jamaat | time through the prayer | name, jamaat, countdown | yes |
| Jamaat countdown | minutes | minutes to jamaat | countdown + silent start | no |
| Silent window | start time | time left in the window | window + prayer | while silent |
| Today's prayers | 2/5 | 2 of 5 | count + current | no |
| Hijri date | day + month | day of month | full date | yes |
| Qibla | bearing | no | bearing + distance | yes |

## 13. Navigation, calendar and other days

- **Four tabs**: Today, Qibla, Calendar, More. Calendar holds the tracker and opens on **Week** (the
  7×5 grid with full status glyphs; tap a day for its times). **Month** is the Hijri grid with a
  five-segment prayer strip under each past day and a day panel for any day, past or future. **Year** has
  three views. A **"N prayers to make up"** line is pinned above all three and opens the make-up list;
  the Calendar tab shows the same count as a badge.
- **Reminders** (formerly Agenda) live under More, with the next one linked at the foot of Today.
- The day strip is an overview; colour there is backed by the selected-day panel, which uses the full
  status glyphs, and by each day's accessible label.
- **Other days on Today**: arrows either side of the date step one day; tapping the date opens the date
  picker (Gregorian or Hijri grid). Another day shows its times, no countdown or Mark button, and a
  "Back to today" button. The Calendar's day panel shows the same times for past and future days.

## 14. Hijri date

Research and plan: `docs/research/hijri-pakistan.md`. Pakistan's date comes from the Central
Ruet-e-Hilal Committee's announcements (no official API), so the app computes Umm al-Qura offline and
applies a small hosted feed of month starts. Before an announcement, the 29th says "the month may end
tonight" and the next day is marked "expected".

## 15. Jamaat rules

Research: `docs/research/jamaat-times.md`. Each prayer has one base rule (fixed time, after the adhan,
before sunrise for Fajr, weekly from the latest start, or the masjid's timetable), optional rounding
(none, 5, 10 or 15 min; down, nearest or up), limits (never before, never after, at least N min after
the adhan) and exceptions (one day, date range, Ramadan, days of the week, clock change). Jumu'ah has a
khutbah time and up to three jamaats. Every rule edit previews the next 14 days and shades the days the
time changes.

## 16. Dark theme everywhere

Every phone screen takes the theme. Screens built on the full palette (Today, Calendar, Widgets) take all
five themes; the rest take light or dark, where dark maps each light token to its Night token
(`bg`, `surface`, `sunken`, `line`, `ink`, `ink2`; brand fills become the Night `jamaat` green with dark
text). Checked: body text 15:1, secondary 7:1, text on green fills 8:1, the later ring 4.2:1.

## 17. Data, backup and sync

Full design and research: `docs/design/data-and-backup.md`. The phone's database is the record. With
"Keep my record in Google Drive" on, each device writes only its own file in `My Drive / Prayer Times /
devices/`, and every device merges all files by key (latest hybrid-clock change wins). Drive access is
`drive.file` only. Settings › Backup and sync shows the devices sharing the record, "Sync now",
"Restore a day" (30 daily copies) and "Export as a spreadsheet"; "Connect another app" sits under
Advanced. Onboarding offers "Restore from Google Drive". The app does not sync Google Tasks
itself; other apps connect through the automation hooks.

**Add to calendar** (Settings): writes jamaat events 14 days ahead into a calendar the user picks,
using Android's calendar permission only (no Google sign-in). A Google calendar syncs the events to the
web and the Mac; "This phone only" uses a local calendar the app creates. Each event covers the silent
window by default (or jamaat + 15 min, or the whole prayer time), shows as busy, and has no calendar
alert because the app already alerts. Only the device where it's turned on writes events, so a tablet
sharing the record never duplicates them; turning it off removes only the app's own events.

## 18. Sun and moon

Today's header shows a thin sun arc from sunrise to sunset with the sun at the current time (amber, the
"now" colour), Dhuhr and Asr ticks, and "2 h 23 min to sunset"; tapping it opens Sun and moon. That
screen draws the sun's real path for the place (altitude from latitude, declination and hour angle,
facing south), the prayer points on it, the moon's position and phase, a person's shadow length (which
is how Asr is defined: 1× plus the noon shadow for Shafi'i, 2× plus for Hanafi), the Hijri month's moon
phases with the white days and the 29th's sighting note, and daylight across the month. The Calendar
month view links to it with a moon button. The sky drawing does not mirror in the Urdu interface,
because east is on the left when facing south.

## 19. School, prayer phases and lateness

Matches the Raycast extension's build; labels are the extension's, in sentence case.
Settings › Prayer time rules leads with **School** (Hanafi, Shafi'i, Maliki, Hanbali, Ja'fari (Shia);
new users start on Hanafi), which sets every rule, and previews today's times for it. **Rules for each
prayer** sits one level down; every rule has "School default (…)" first and shows "School" or "Changed".

| Setting | Choices |
| --- | --- |
| Counts as late after | End of the prayer's time (default), End of its preferred time |
| Asr starts at | One shadow length, Two shadow lengths |
| Asr preferred until | Sun turns yellow, about 20 min before sunset; Shadow twice its length; No preferred end |
| Maghrib starts at | Sunset, Eastern redness gone |
| Maghrib ends at | Isha starts; Red twilight gone, 15°; Red twilight gone, 12° (cautious); Islamic midnight |
| Maghrib preferred until | Stars appear, about 35 min after sunset; Short window, about 25 min after sunset; Isha starts; No preferred end |
| Isha ends at | Islamic midnight, Fajr |
| Isha preferred until | Islamic midnight, First third of the night, No preferred end |
| Calculation method | adds Ja'fari (Leva Institute, Qom) |

States, mirrored from the extension in this app's colours:

| Extension | This app |
| --- | --- |
| Running (blue) | Normal; the phase strip's first part, "Preferred until 4:32 PM" |
| Disliked (orange), preferred end to valid end | Amber part of the strip and an amber "Disliked · ends in 51 min" tag |
| Ending soon (red countdown to the late boundary) | Red part of the strip for the Ending soon time (default 30 min, 10 to 60); "Ending soon" notification |
| Late / missed | Late and missed status glyphs |

The extension's blue is not used: amber and red carry the warning states, and the running state needs no
colour of its own. Today's strip reads "Preferred until 4:32 PM" and "Ends 6:11 PM"; the board "Today at
5:20 PM" shows the disliked tag. Onboarding step 3 asks for the school. Combine Prayers is out of scope;
Ja'fari preferred-time rules are left out until verified.
