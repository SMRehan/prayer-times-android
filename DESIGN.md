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
| `jamaatText` (jamaat mark and label) | `oklch(38% 0.06 165)` | same | `oklch(38% 0.06 140)` | `oklch(74% 0.09 165)` | same as Night |
| `prefText` (preferred-until time) | `oklch(45% 0.1 65)` | same | same | `oklch(82% 0.11 80)` | same as Night |
| `event` (Islamic date mark) | `oklch(64% 0.14 70)` | same | same | `oklch(80% 0.13 80)` | same as Night |
| `zeroBg` / `zeroInk` (day with no prayer) | `oklch(93% 0.04 30)` / `oklch(45% 0.15 30)` | same | same | `oklch(32% 0.07 30)` / `oklch(88% 0.06 30)` | 30% / 88% |

Rules:

- **No pure black.** Black theme's floor is `oklch(14% …)`; the watch uses `oklch(15% 0.01 175)`.
- **A prayer's time has four colours, by period** (the same on Today, the live and always-on
  notifications, the widgets, the watch and the Raycast menu bar): dark green from the start until the
  "before the preferred end" minutes (default 15) ahead of the preferred end; light green from there to the
  preferred end; yellow from the preferred end; red for the last "Ending soon" minutes (`live.endBefore`,
  default 30). The masjid mark sits on the strip at jamaat: jamaat is a marker, not a colour.
  A school's earlier preferred end always stands, even inside the Ending soon stretch: yellow then runs
  from it to the end, and red begins only where Ending soon is later than the preferred end. With no
  earlier preferred end the preferred time is taken to end where Ending soon begins: dark green, light
  green, red. A window shorter than Ending soon is red throughout.
  **Ending soon is a setting, not a time**: it is never a cell in a table or times row and its clock time is
  never printed. The rows are Start, Jamaat, Pref. (only when the school has an earlier preferred end) and
  End.

  | Token | Dark backgrounds (Night, Black, a dark card) | Light backgrounds (Classic, White, a light card) |
  | --- | --- | --- |
  | `periodDark` | `#4E9C7E` | `#1E5C44` |
  | `periodLight` | `#C6EFD6` | `#3E9E6E` |
  | `periodYellow` | `#F2D13B` | `#9A7B00` |
  | `periodRed` | `#E5484D` | `#C4302B` |
  | `onPeriod` (text on them) | `#06130D` | `#FFFFFF` |

  Today's header and the Smart countdown card are dark in Classic, so they use the dark set; the set is
  chosen by the background's lightness (`period_colours.dart`, `periodColor` in the widget feed). The
  part of a strip still to come is drawn at 45%.
- **A countdown aims at one thing at a time and says which**: Starts, Jamaat, Pref. ends (only when the
  school has an earlier preferred end), Ending soon (only where red begins there), Ends; no time cell is
  highlighted while it counts to Ending soon; every block, pill and chip carries that word
  ("Pref. ends · 8m"), never a bare time. Chips: Start, Jmt, Pref, Soon, End (the status-bar chip fits eight
  characters).
- **`signal` (amber) is not a period colour any more**: the strip, the Today pill, the notifications and the
  widgets use `periodYellow` for the yellow stretch. Never decoration, never a switch.
- **Widgets** follow the app theme. **The watch** always uses its own dark set (Black values).
- **A day with no prayer** is red and has a second cue: a dashed ring in the month grid, stripes in the
  year heatmap. Red never carries the meaning alone.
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
| With jamaat | Filled circle, the masjid mark | `jamaat` / `onJamaat` | "With jamaat" |
| On time | Ring, check inside | `jamaat` | "On time" |
| Late | Light-green disc, clock hands | `lateFill` / `late` (green, hue 150) | "Late" |
| Missed | Dashed ring, cross | `missed` (red) | "Missed" |
| Ended, not marked | Same as Missed (counts as missed on tracked days; still offered in "Add the rest to make up") | `missed` | "Missed" |
| Made up (qaza) | Yellow disc, return arrow | `madeupFill` / `madeup` (yellow, hue 85–95) | "Made up (qaza)" |
| Now | Ring with centre dot | `now` | "Now" |
| Later (not started) | Plain ring | `later` (neutral grey, no chroma) | "Later today" |
| Not a prayer (Sunrise, Midnight…) | 6px dot | `later` | "Time, not a prayer" |

Status colours: late light green, qaza yellow, missed red, not started grey. The grey has no chroma so it
never reads as the late green; late also differs by its filled disc. Values in design/tokens/themes.json.

## 5. Space, shape, layout

- **8pt grid**: 4, 8, 12, 16, 24, 32, 48. Page gutter 16px (20px for text-only rows). Row gaps 2px; section
  gaps 24px.
- **Touch targets**: 48×48px minimum, 8px between adjacent targets. A control may look smaller (the
  adhan and silent status on Today) as long as its hit area is 48px.
- **Edge to edge** (Android 15+): the app draws under the status and navigation bars. The Today header and
  any screen header pad their top by the status-bar inset; the bottom nav pads by the navigation-bar inset.
  The boards are drawn without system bars, so add these insets in code.
- **Radii**: 8px (chips, code), 12px (rows, small buttons), 16px (buttons, cards), 28px (Today header's
  bottom corners, widgets). Pills (999px) only for status tags and the nav's active indicator.
- **Cards**: only where a group needs a boundary (Tracker week grid, settings groups). **Never a card
  inside a card**; inside a card, group with spacing or a hairline.
- **Lists**: hairline between rows *or* a card around the group, never both on every row.
- **Screens with a long list scroll**; fixed: the Today header and the bottom nav. A 24px fade at the
  bottom of a scroll area tells you there is more. A pinned column or month header ends in a 12px fade,
  not a hairline.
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
| Status glyph changes (Mark prayed) | Glyph fills from `scale(0.95)` + opacity, light haptic on the same frame | 200ms, `cubic-bezier(0.23, 1, 0.32, 1)` | Feedback for the press; haptic and visual fire together |
| Reward line after marking ("Asr with jamaat. 27 times the reward") | Fades in, stays 2s, fades out | 150ms in, 200ms out | Exit no slower than enter; opacity only under reduced motion |
| Filter or segment change (Islamic dates, Calendar views) | Selected pill slides; content swaps without animation | 150ms | The pill shows state; animating content on a frequent control is noise |
| Tapping a day in the Calendar | No animation; the day panel updates in place | 0 | Tens of times a day |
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
- 200% text without loss of content (1.4.4); 320px width without horizontal scroll (1.4.10). Today above
  130% text: the whole screen scrolls as one (the list's column header still pins), the sun arc hides, the
  date moves under the city so neither truncates, and adhan/silent shrink to icon plus "On" or the times.
  Times never break across lines (`white-space: nowrap`).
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
- Surfaces (changed 24 Oct): **the watch follows the phone's theme, light or dark** (it also follows the phone's
  dark mode). The feed carries the palette in use (`colors`), so the face is the theme's `bg` (in dark, true black `#000000` for the OLED, the one place the no-pure-black rule does not apply), wells its `sunken`,
  text `ink` and `ink2`, rings a neutral mix of the two (`ring`), and the status colours the theme's own. The
  primary button is the phone's control colour (`controlAccent`: brand in light, jamaat green in dark) with its
  `onControl` text. Amber text uses `prefText` (the bright amber stays for pills and marks), so it keeps its
  contrast on a light face. Brand green is never the face. Boards have a `theme` tweak (light = Classic, dark =
  Night) and use CSS variables for every colour.
- Three screens: **Home, Today and Qibla (compass)**, plus the result of a mark (with undo), how did you
  pray, adhan alert (cover to stop), jamaat heads-up, settings, complication picker and the Tile (before and
  after marking). There is no week, Hijri month or make-up page on the watch; those live on the phone.
- **Home is smart (changed 25 Oct)**: it leads with the prayer on now until it is marked, then the next one
  (the tile and the smart countdown complication do the same). It shows the day's five marks, the name, what it
  counts to (starts, jamaat, preferred ends, ends) with that time, then one button. Marking moves it on and leaves
  the result as a chip (tap to change or undo). Originally: the prayer's name, its jamaat time (or the adhan time when there is no
  jamaat) and the countdown, then one button. The edge ring is the prayer's window filling up; an amber mark
  on it is where jamaat falls. No clock (the watch face has one), no list of next prayers, no silent line.
  Marked, Home shows the result glyph, the name, the status and the next prayer.
- **Navigation is swipes**: from Home, up for Today (or turn the crown), right for Qibla. Small dots show where you are. There is no chip menu.
- **Marking is one tap by default**: Prayed marks by the clock (jamaat or on time inside the window, late
  after the late time, made up once the window has ended; the silent window counts as jamaat). A
  four-second ring then counts down on the result with Undo and Change. Change opens up to four large tiles,
  no scrolling. In Today, tapping an unmarked started row marks it the same way; a marked row opens Change.
  Settings > Watch on the phone can switch back to asking.
- **Shortcut circles and pages (from photos of the reference app on a watch)**: Pages above and below Home: **Day** (swipe down) is a 24-hour ring, noon at the top, with
  sunrise and sunset markers, the five prayer ticks and a "now" dot, and two rows: the current prayer
  counting down to its jamaat in green, the next prayer counting down to its start in amber. **Today** colours
  the current time green and the next amber. **Qibla** is a compass rose with a degree ring (a number every
  30, a tick every 5), a crosshair, the Kaaba mark on the ring at the bearing, and "Qibla 268° W" beneath;
  the mark turns green and the ring pointer too when you face it, with one small haptic tick (within 3 degrees; it
  lets go beyond 6, so a wobble at the edge does not buzz again). The phone's Qibla screen uses the same dial and
  the same rule (a light impact). **Hijri** shows each day's Hijri and
  Gregorian number together, a dot on fast days, and a month rail (previous, current, next) on the left edge.
  Layout and interaction are borrowed; the colours are ours (jamaat green, amber), not the reference app's
  purple and blue, which §1 rules out.
- **Watch language**: every word on the watch is English. Only the five prayer names follow the phone's
  name setting (English, or Urdu/Arabic script in Nastaliq). Digits follow the phone's numeral setting. Boards
  have one `names` tweak, not a language tweak.
- Watch boards are drawn on a 360-unit circle. The Wear app scales that to the real screen (1 unit is 1/360
  of the width), so sizes in the boards are proportions, not dp. Today's rows come out near 31dp tall on a
  227dp watch: smaller than 48dp, taken so five prayers fit without scrolling; the whole row is the target.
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

- **Five tabs**: Today, Qibla, Calendar, Reminders, More. Calendar holds the tracker and opens on **Week** (the
  7×5 grid with full status glyphs; tap a day for its times). **Month** is the Hijri grid with a
  five-segment prayer strip under each past day and a day panel for any day, past or future. **Year** has
  three views. A **"N prayers to make up"** line is pinned above all three and opens the make-up list;
  the Calendar tab shows the same count as a badge.
- **Reminders** (formerly Agenda) is its own tab; the next one is also linked at the foot of Today.
- **Today's list** has three columns: the prayer, **Start · Jamaat** stacked in one column (jamaat in
  bold with a small masjid mark), and **Ends** with **Preferred until** under it (amber mark, matching the
  amber part of the phase strip). The column header stays pinned while the list scrolls.
  Above the Mark button, two status items show whether the **adhan** and **auto-silent** are on for the
  current prayer; each opens its setting.
- **Back** from a screen under More returns to More, never to Today. Qibla has the compass only (no map).
- **Islamic dates**: Calendar month marks event days (white-day fasts and the like) and links to an
  Islamic dates list: month starts, fasts (Mondays and Thursdays, white days, Arafah, Ashura, six of
  Shawwal), nights (Shab-e-Miraj, Shab-e-Barat, Laylat al-Qadr), Eids and Pakistani holidays, with Saudi
  dates beside Ramadan, the Eids, Arafah and Hajj. Filters: All, Fasts, Eids, Nights.
- **A day with no prayer prayed is red**: all missed or nothing marked, in the Calendar month grid and the
  year heatmap. Its day panel offers to mark what was prayed or add the rest to make up.
- **No needless scrolling**: if a screen overflows by less than about 80px, tighten it until it fits.
- The day strip is an overview; colour there is backed by the selected-day panel, which uses the full
  status glyphs, and by each day's accessible label.
- **Other days on Today**: arrows either side of the date step one day; tapping the date opens the date
  picker (Gregorian or Hijri grid). Another day shows its times, no countdown or Mark button, and a
  "Today" button. The Calendar's day panel shows the same times for past and future days.

## 14. Hijri date

Research and plan: `docs/research/hijri-pakistan.md`. Pakistan's date comes from the Central
Ruet-e-Hilal Committee's announcements (no official API). Offline, the app forecasts each month start from
crescent visibility in Pakistan (it matched 2 of the last 3 announcements; Umm al-Qura matched none), and a
small hosted feed confirms each announced month. Before an announcement, the 29th says the committee looks
for the moon tonight and later dates are marked "expected".
While a month is only expected, Settings › Hijri date asks when it began, offering only first days that
leave the month before 29 or 30 days long, and a Confirm button; a confirmed month drops "expected"
everywhere (synced, untouched by the manual shift), shows "Confirmed by you" with Change, and the
committee's own date replaces it once that reaches the app.

Calendars offered: Pakistan (Ruet-e-Hilal), Saudi Arabia (Umm al-Qura), Türkiye (Diyanet), MABIMS
(Malaysia, Indonesia, Brunei, Singapore), North America (Fiqh Council), calculated from the new moon, and
the masjid's timetable, each with a one-line rule and today's date under it.

## 15. Jamaat rules

Research: `docs/research/jamaat-times.md`. Each prayer has one base rule (fixed time, after the adhan,
before sunrise for Fajr, weekly from the latest start, or the masjid's timetable), optional rounding
(none, 5, 10 or 15 min; down, nearest or up), limits (never before, never after, at least N min after
the adhan) and exceptions (one day, date range, Ramadan, days of the week, clock change). Jumu'ah has a
khutbah time and up to three jamaats. Every rule edit previews the next 14 days and shades the days the
time changes.

**Formula rule.** A prayer's base rule can be a formula in a small Python-like language with no way to run
code (`lib/core/engine/rule_expr.dart`): `ceil(start, 15) + 15` rounds the start up to 15 minutes and adds 15.
Values are minutes after midnight (`at(13, 30)` is 1:30 PM); names are `start`, `end`, `preferred_end`,
`sunrise`, `sunset`, `midnight`, `latest_start_week`, `weekday`, `is_friday`, `day`, `month`, each prayer's
`_start` and `_end`, and the jamaat of an earlier prayer (`dhuhr_jamaat`); functions are `ceil`, `floor`,
`round` (with a step), `min`, `max`, `abs`, `clamp` and `at`; operators are `+ - * / // % **`, comparisons,
`and or not` and `a if condition else b`. The limits still apply to the result; a formula that fails gives
no jamaat time and the editor says why. The Raycast extension does not read formula rules.

## 16. Dark theme everywhere

Every phone screen takes the theme, and the Dark theme page shows every phone screen in dark (Today,
alerts, notification bar, calendar, lists, all settings, first run). Watch screens are dark by design. Screens built on the full palette (Today, Calendar, Widgets) take all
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

Today's header shows the sky under the phase strip: the sun's height across the whole day, from last
night's Isha to tomorrow's sunrise, with a lane of every prayer's time (muted; the current one a step
stronger, a tick on marked ones, Duha as a dashed outline), a masjid disc at each jamaat, two rows of times
(starts and ends, then jamaats with the masjid glyph), and at now the sun (amber) or, once the sun is 6°
down, the moon in its real phase, with "Moon 34% lit" in the line under it. By default the sky shows
exactly the strip's stretch at the strip's scale, so start, jamaat, now and end sit under the same points
on the strip. The first swipe zooms out to 48px an hour around the finger (300ms; a cross-fade with reduced
motion) and pans the day; a bracket marks the strip's stretch, and "Now 06:40" zooms back. A new prayer or
day also resets it. It paints 20px into the header's side padding and fades out over 24px at both edges.
The strip and the sky don't mirror in RTL: time runs left to right. Tapping the sky opens Sun and moon.

The phase strip is the prayer once it has started. Before it starts (between prayers, or once the current
one is marked) it runs from now to the prayer's end, so the grey up to the start shrinks as time passes. The same rule holds on every strip: the Smart countdown widget, the always-on notification, the
live notification's Android 16 progress bar (grey from now until within a minute of the start) and the
watch's ring and tile.
Its times sit under their own points: before the start, Start and End always show and Jamaat and Pref.
join once there is room; after it, the time the countdown aims at is placed first; a label that would touch
another is left out, never moved. Folded, the smart countdown (full text, "Starts in 1 h 42 min") rises
into place beside "Starts 15:27" as the status line fades, and folding ticks once (Haptic.settle). That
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

## 20. iOS

Research: `docs/research/ios-platform.md`. The iOS app uses this whole system (tokens, fonts, status
glyphs, copy, motion, the No list). This section lists only what changes on iPhone. Boards are prefixed
`Ios` and live on the canvas pages that start with "iOS".

**Frame.** iPhone 17, 402 × 874 pt. Top safe area 62 pt, bottom 34 pt. Boards draw the Dynamic Island
outline only, never a fake clock or battery (§10). The Today header runs under the status bar; every
other screen starts its content below 62 pt.

**Themes.** Light is Classic and dark is Night, following the system appearance. White and Black stay as
options. Dynamic is Android only (it comes from Material You).

**Type.** IBM Plex Sans and Noto Nastaliq Urdu stay, at iOS text-style sizes, scaled with Dynamic Type:

| iOS style | Size / line-height | Weight | Used for |
| --- | --- | --- | --- |
| Large title | 34 / 1.2 | 600 | Calendar, Reminders, More (collapses on scroll) |
| Title 2 | 22 / 1.25 | 600 | Sheet titles |
| Headline | 17 / 1.3 | 600 | Row titles that need weight, inline nav title |
| Body | 17 / 1.35 | 400 | Row labels, settings |
| Subheadline | 15 / 1.35 | 400 | Times in lists (600 for jamaat) |
| Footnote | 13 / 1.35 | 400 | Row secondary text, section footers |
| Caption | 12 / 1.3 | 500 | Tab labels, column headers |

**Chrome.** The system tab bar (a floating Liquid Glass capsule since iOS 26) with the same five tabs.
Navigation bars are the system's: large titles on Calendar, Reminders and More; an inline title on
Qibla; a back chevron with the parent's name on pushed screens, plus the edge swipe. Tab and bar icons
are SF Symbols (`clock`, `location.north.circle`, `calendar`, `bell`, `ellipsis`); the boards draw
stand-ins. The app's own glyphs (status marks, masjid) stay custom.

**Settings.** Inset grouped lists. A single choice is a checkmark at the trailing edge, not a radio
circle. Switches are iOS switches, `jamaat` green when on. Footers under a group explain it in one or
two lines.

**Sheets.** Date picker, new reminder and the Islamic dates filter open as sheets with a grabber, medium
and large detents, swipe down to close. A destructive choice uses an action sheet.

**Touch targets.** 44 pt minimum (HIG); 48 pt where the layout allows, as on Android.

**Adhan and alerts.** "Play the adhan as": **Alarm** (full adhan through Silent and Focus, AlarmKit),
**Notification** (a short adhan under 30 s, Time Sensitive), **Silent notification**. "Fajr always as an
alarm" stays. There is no "Music" route. Because iOS keeps only 64 pending notifications, alerts are
scheduled about five days ahead and refreshed in the background; Adhan and alerts shows "Alerts set
through Wed 21 Oct".

**Silence for jamaat.** iPhone doesn't let apps silence the phone. The app sets up a Shortcuts
automation instead: arrive at the masjid turns on Do Not Disturb, leaving turns it off (recommended), or
a one-tap "Silence for jamaat" shortcut for the Action button or Control Center. Today's status shows
"Silent at the masjid" (or "Silence not set up"), never a time window it can't keep.

**Live Activity.** Replaces the Android notification bar and Live Update: Lock Screen banner plus the
Dynamic Island (compact, minimal, expanded), only in the 15 minutes before jamaat and in the ending-soon
time. The full-adhan alarm uses the same look for its countdown.

**Widgets.** Home Screen small, medium and large; Lock Screen circular, rectangular and inline. The
medium and large widgets have a "Mark prayed" button.

**Permissions, in context.** Location and notifications during onboarding; alarms when the user picks
"Alarm"; calendar (write only) when they turn on Add to calendar.

**Haptics.** Light impact when a prayer is marked; selection tick on segmented controls.

## 21. Masjid mark and the live notification

**Masjid mark.** One shape everywhere a masjid appears (beside jamaat times, inside the jamaat glyph, the
status-bar icon, watch rows, boards), simplified from the app icon's Faisal Mosque: a tent-roofed hall with a
finial, two needle minarets, a platform. 24-unit path, filled, no strokes:
`M3 20V7.2L3.8 1.6L4.6 7.2V20ZM19.4 20V7.2L20.2 1.6L21 7.2V20ZM5.4 19.2L12 11L18.6 19.2ZM11.6 11.4V9.6H12.4V11.4ZM1.8 19.4H22.2V21.2H1.8Z`.
Inside the jamaat glyph it is drawn at 0.6 scale, centred at (12, 12.4). Sources: `lib/ui/icons.dart`
(`masjidPathData`, `masjidPath()`), `wear/.../WatchScreens.kt` (`masjidPath`), `res/drawable/ic_stat_prayer.xml`.

**Live notification (Android, matches the Raycast menu bar).** One notification per prayer that changes
through the prayer, live (Android 16 status-bar chip) only inside its windows. Minutes are settings
(Notifications > Live notification), with the Raycast extension's defaults:

| Window | From | Until | Icon colour |
|---|---|---|---|
| Approaching, started | x1 = 15 min before the start | y1 = 5 min after the start | very light green `#B4E0C6` |
| Jamaat | x2 = 10 min before jamaat | y1 = 5 min after jamaat | the app's own colour (brand) |
| Preferred ending | x3 = 15 min before the preferred time ends | the preferred end | yellow `#E8B420` |
| Ending | x4 = 30 min before the end | the end | red `#C63B2B` |

Between windows the same notification stays, not live, saying "Asr now" or, after the preferred time, "preferred
time over". A later window takes over from an earlier one it overlaps. After the end it becomes an ordinary
notification ("time has ended", with Prayed late and Made up). Marking the prayer anywhere removes it and nothing
more is planned for that prayer. It replaces the jamaat heads-up, "Did you pray?" and "Ending soon" while on.
