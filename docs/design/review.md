# Design review: prayer app boards (v1, 34 boards)

Review of the 34 `.dc.html` boards in `design/canvas/project/` as they stood on 11 Oct 2026, before the
redesign pass. Each finding names the screen, the skill rule it breaks and the fix. The fixes are applied
in the redrawn boards; `DESIGN.md` at the repo root holds the rules they now follow.

Mode (design-taste-frontend §11.A): **redesign, preserve**. The calm layout, the coloured Today header, the
11-time list, the jamaat column and the five-tab navigation were approved and stay. What changes is the
system underneath: tokens, type details, contrast, status glyphs, states, journeys and edge cases.

Skills applied: apple-design, emil-design-eng, mobile-native, minimalist-ui, design-taste-frontend,
high-end-visual-design, redesign-existing-projects, ui-ux-pro-max (searches + `pro-rules.md` checklist),
design-system (token layers), review-animations, break-ui.

## 1. What held up

These already meet the bar and were left alone:

- One primary action per screen almost everywhere (Today "Mark Asr prayed", alert "Stop adhan", Reliability
  "Fix battery setting", New reminder "Save reminder").
- Tracker states differ by shape as well as colour (filled check, ring check, clock, dashed cross), so
  colour is never the only signal (ui-ux-pro-max `color-not-only`).
- Tabular figures on every time (`font-variant-numeric: tabular-nums`), so countdowns and columns don't
  jitter (break-ui, redesign typography).
- Real `<button>`, `<a href>`, `<input>` + `<label>`, `role="switch"` with `aria-checked`, `aria-label` on
  icon-only buttons, `aria-hidden` on decorative SVG.
- No pure black anywhere; the darkest surface was `oklch(13% …)`.
- No Inter, no emoji, no gradients, no glow, no stock photos. IBM Plex Sans is a deliberate choice, not a
  default.
- Body text contrast passes in all themes (checked: ink on bg 13:1 classic, 15:1 night).
- No paywall, no "Pro" badge anywhere.

## 2. Findings

Severity: **High** = fails WCAG 2.1 AA or breaks a journey; **Medium** = visible inconsistency or a skill
rule broken in many places; **Low** = polish.

### 2.1 System-wide

| # | Sev | Screen | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- | --- |
| S1 | High | All boards | Every colour is a hard-coded `oklch()` literal; only Today has a theme switch, so Tracker, settings and widgets can't be seen in Night or Black | design-system: three-layer tokens, "never raw values in components"; ui-ux-pro-max `pro-rules` "token-driven theming" | One token set in `design/tokens/themes.json` (primitive → semantic → component); every redrawn board takes a `theme` prop and reads the same palette |
| S2 | High | Today, Tracker, widgets | "Later" ring is `oklch(75–80%)` on a near-white surface: 1.8–2.1:1. Night `48%` on `19%`: 2.8:1. It is the only cue that a prayer is still to come | ui-ux-pro-max `pro-rules` "Icon contrast ≥ 3:1"; WCAG 1.4.11 | `later` token: 60% L in light (3.7:1), 57% in Night (3.3:1), 55% in Black (3.4:1) |
| S3 | Medium | Today, Tracker, widgets, watch | Status glyphs differ by screen: Today has one "done" glyph for jamaat and on-time, the tracker widget uses plain filled dots, Tracker has four shapes. "Made up" has no glyph at all | apple-design §16 Familiarity: "things that look the same must behave the same"; break-ui "every status at once" | One six-glyph set (jamaat, on time, late, missed, made up, now) plus "later", used on Today, Tracker, widgets and watch |
| S4 | Medium | Today, Settings, alert | All-caps tracked labels: `PRAYER START JAMAAT`, `TOMORROW`, `PRAYER TIMES`, `ALERTS`, `SYNC AND LOOK`, `IT IS TIME FOR` | redesign-existing-projects "All-caps subheaders everywhere"; design-taste §4.7 eyebrow restraint | Sentence case, 13px semibold `ink2` |
| S5 | Medium | Today, Alerts, Auto-silent, Jamaat, Calendar, Monthly, watch | En dashes as range separators (`3:53 – 4:10`, `Sat–Thu`, `September – October`) and lines with two or three middle dots (`Jamaat 3:55 PM · started 3:41 · ends 6:11 PM`) | design-taste §9.G dash ban; §9.F "middle dot is rationed, max 1 per line" | Ranges read `3:53 to 4:10`; one `·` per line at most, otherwise a comma or a second line |
| S6 | Medium | Auto-silent, Jamaat, Agenda add, Tracker, Sync, Onboarding | Steppers, "Made up", "Sync now", "Allow" and "Switch" are 40px tall | ui-ux-pro-max `touch-target-size`: 48dp on Android | 48px minimum hit area on every control |
| S7 | Medium | Nav, Today, Tracker, Monthly, Calendar | 10–11px text: nav labels, list header, Gregorian dates under Hijri days, weekday under dates | ui-ux-pro-max §6 "Text < 12px"; Material bottom-nav label is 12sp | 12px floor; 11px only for the watch's weekday initials |
| S8 | Medium | Today, Tracker | The bottom nav is hand-copied into Today and Tracker with dead `#qibla` / `#calendar` links and "More" pointing at Auto-silent from Tracker; other boards import `Nav.dc.html` | redesign "Dead links"; apple-design wayfinding "where can I go" | Every tab screen imports the one `Nav` board; tabs link to real boards |
| S9 | Medium | Auto-silent vs Jamaat, Appearance | Switch "on" is amber with a teal knob on Auto-silent, teal with a white knob elsewhere | design-taste §4.2 colour consistency lock; apple-design consistency | One switch spec: track `switchOn`, knob `switchKnob`, amber reserved for "now" |
| S10 | Medium | All | Physical CSS (`padding-left`, `text-align: right`, `left: 24px` on switch knobs) won't mirror for an Urdu RTL interface | break-ui environment `dir="rtl"`; apple-design §16 Flexibility | Logical properties (`padding-inline-start`, `text-align: end`, `inset-inline-start`); times wrapped in `<bdi dir="ltr">` |
| S11 | Low | Dynamic theme | Sample wallpaper colour is blue (hue 255), the house AI fingerprint | design-taste §4.2 Lila rule; redesign "purple/blue AI aesthetic" | Sample a moss wallpaper (hue 125). Real Dynamic follows the user's wallpaper |
| S12 | Low | Onboarding Welcome | "العربية" is set in IBM Plex Sans, which has no Arabic glyphs, so it falls back to a random system face | redesign typography "browser default fonts" | IBM Plex Sans Arabic for Arabic; Noto Nastaliq Urdu for Urdu |
| S13 | Low | Boards in general | No motion is specified anywhere, so the build will pick defaults | review-animations: justified motion, sub-300ms UI, reduced motion; emil "should this animate at all" | Motion table in `DESIGN.md` §6 (press, status change, sheet, alert); everything else static |
| S14 | Low | Onboarding | Inactive step dots are `82%` L on the page: 1.6:1 | WCAG 1.4.11 non-text | `later` token (3.7:1); "Step 2 of 5" stays as the accessible name |

### 2.2 Today (`Main.dc.html`)

| # | Sev | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- |
| T1 | High | The root is a fixed 844px box with `overflow: hidden` and fixed 34/42px rows. At Android font scale 1.3 the list needs about 600px and tomorrow's Fajr is clipped with no sign that more exists | break-ui "last row cut off at a hard edge"; apple-design §15 "scale layout with the text"; mobile-native §3 | List scrolls (`overflow-y: auto`), rows use `min-height`, header stays fixed; a 24px fade above the nav shows there is more |
| T2 | High | Nastaliq at `line-height: 1.5` inside a 42px row. Nastaliq's deep descenders need ~2.0; at 200% text the glyphs overrun the row above | break-ui "tall scripts clipped"; apple-design §15 "increase leading for scripts with tall ascenders/descenders" | `line-height: 2` for Nastaliq, `min-height` rows, no `overflow: hidden` on text |
| T3 | Medium | Header shows "3:55" for jamaat but the list shows "3:55 PM" | apple-design §16 Craft, consistency | One time format per screen; header `3:55 PM` |
| T4 | Medium | Today can't tell "prayed with jamaat" from "prayed alone on time": both use one filled check labelled "Prayed with jamaat" | S3; ui-ux-pro-max `pro-rules` "contextual semantics" | Jamaat glyph (filled check) vs on-time glyph (ring check), same as Tracker |
| T5 | Medium | City name in the header has no `min-width: 0` or truncation; "Dera Ismail Khan Cantonment" pushes the date block to two lines and overlaps it | break-ui "text overflows its box" | City button `flex: 1; min-width: 0`, ellipsis; the full name is on Locations |
| T6 | Low | English titles: the header title drops from 34px Nastaliq (line-height 1.6) to 34px Plex (1.3), so the header height jumps when the setting changes | apple-design spatial consistency | Header title box has a fixed min-height for both scripts |
| T7 | Low | Hero holds six things: title, start/end line, jamaat block, progress bar, pill + silent link, button | design-taste §4.7 hero stack discipline (max 4 text elements) | Merge "started/ends" into one line under the title; move the silent window into the pill row; keep the button |

### 2.3 Tracker

| # | Sev | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- |
| K1 | High | "Made up" is one of our five states but has no glyph and no legend entry; Tue Isha stays "missed" after it is made up | Product requirement; break-ui "every status at once" | Made-up glyph (ring with a return arrow), legend entry, and the made-up cell drawn in the week |
| K2 | Medium | Friday row's second column is headed ظہر but holds Jumu'ah | apple-design wayfinding, mapping | Friday's cell carries a small "J" tag; footnote "Fridays: Jumu'ah in the Dhuhr column" |
| K3 | Medium | English column heads ("Maghrib", "Jumu'ah") at 18px don't fit a 58px column at 390px | break-ui long labels | English heads 13px semibold; Urdu heads stay 18px |
| K4 | Medium | No empty state for the first week; the grid would show 35 empty cells | redesign "no empty states" | First-week copy: "Mark a prayer on Today and it shows here." Drawn as a note in DESIGN.md, not a board |
| K5 | Low | Week grid sits in a white card with a border on a tinted page, then a legend, then another section: three containers stacked | minimalist-ui: cards only where elevation means something | Keep the one card for the grid; legend and "To make up" sit on the page |

### 2.4 Alerts and full-screen adhan

| # | Sev | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- |
| A1 | High | The jamaat heads-up (10 min **before** jamaat) offers "With jamaat" and "Prayed", so you can record a jamaat that hasn't happened | apple-design §16 Responsibility, Agency | Heads-up actions: "Snooze 5 min", "Skip silence". A separate "Did you pray Asr?" notification at the end of the silent window carries "With jamaat", "On time", "Not yet" |
| A2 | Medium | Full-screen alert: `IT IS TIME FOR` eyebrow, pill with two separators | S4, S5 | "Time for" removed; title + one info line |
| A3 | Low | Lock-screen board paints a fake clock and date | Design type craft: "no fake status bars" | Kept, smaller and labelled as the lock screen; no battery or signal icons |

### 2.5 Auto-silent and jamaat rules

| # | Sev | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- |
| J1 | High | When jamaat is 1 minute after the start (Maghrib at many masjids), "2 min before jamaat" starts silence **before** the adhan, so the adhan alert can be muted by our own Do Not Disturb rule | break-ui extreme values; apple-design Responsibility | Silence starts at `max(jamaat − 2 min, start)`, and the app's DND rule always lets its own alarm stream through. The Today pill and widget show the clamped window |
| J2 | Medium | Jamaat editor: the "Today 3:41 → 3:40 + 15 → 3:55" box is a filled card inside the editing card | User's No list "no cards in cards"; minimalist-ui | Plain line under the controls, no fill |
| J3 | Medium | Long masjid names ("Jamia Masjid Example Long Name, Sample Town Block 12-B") overflow the Settings value column and the Auto-silent subtitle | break-ui long names | Settings values truncate at 45% of the row; subtitles wrap to two lines |
| J4 | Low | The amber "In 5 min" tag on Auto-silent is the only amber outside "now" | S9 | Kept: it is "now" (the next window). Done/later tags lose their pill shape |

### 2.6 Sync, settings, calendar, onboarding

| # | Sev | Screen | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- | --- |
| O1 | Medium | Sync | Status card contains a filled `code` block and an outlined button: card in card | No list; minimalist-ui | `code` sits on the card with no fill, monospace only |
| O2 | Medium | Calendar, Agenda | Agenda is only reachable from the nav highlight "Calendar"; the Calendar screen has no way to it | apple-design wayfinding; ui-ux-pro-max §9 navigation | Calendar / Agenda segmented control at the top of both, like Qibla's Compass / Map |
| O3 | Low | Monthly | Weekday 10px under the date | S7 | 12px |
| O4 | Low | Locations | "Current location · 24.86° N, 67.00° E · GMT+5" | S5 | Two lines: place, then coordinates and zone |

### 2.7 Widgets and watch

| # | Sev | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- |
| W1 | High | Tracker widget uses identical filled dots for jamaat and on-time, and 80% L rings (1.8:1) for later | S2, S3 | Same glyph set as the app; `later` token |
| W2 | Medium | 4×2 widget header puts date + Hijri on the left and city on the right with no truncation; a long city collides | break-ui | City truncates first; Hijri drops at 3 columns wide |
| W3 | Medium | 4×2 widget at 130% text: each of 5 columns is ~66px; "مغرب" at 22px Nastaliq plus "12:19" fits, but the 15px jamaat time + 12px start + glyph exceed the 156px height | break-ui environment "large text" | Start time drops first at large text; glyph moves beside the name |
| W4 | Medium | Watch app list shows `6:11 · 6:16` with no label for which is start and which is jamaat | apple-design wayfinding, "direct, specific labels" | Jamaat time only (the one you act on), start in muted text with an "adhan" icon |
| W5 | Medium | Watch Tile shows the Prayed button but not what happens after you tap it | apple-design feedback "completion"; emil "state indication" | Second Tile state: "Asr marked with jamaat", Undo, next prayer |
| W6 | Low | Next-jamaat widget's amber circle looks like a button but isn't one | ui-ux-pro-max "disabled/decorative clarity" | Icon without a filled circle; the widget itself is the tap target |

## 3. Break-ui stress test

Phase 1 values on Today, Tracker, widgets and watch: city, Hijri date, prayer names (Urdu and English),
start and jamaat times, status per prayer, jamaat countdown, silent window, masjid name, week grid, count
of times shown. No limits exist yet (no schema), so every free-text field is **unbounded** today; the
worst cases below are realistic, not random.

Worst-case dataset (now the `data: worst` tweak on Today, Tracker, Widgets and the watch boards):

- City: `Dera Ismail Khan Cantonment`
- Masjid: `Jamia Masjid Example Long Name, Sample Town Block 12-B`
- Hijri: `29 Jumada al-Akhirah 1448`
- Jamaat 1 minute after start: Maghrib 6:11, jamaat 6:12, now 6:11
- All 11 times on (Imsak, Fajr, Sunrise, Duha, Dhuhr/Jumu'ah, Asr, Maghrib, Isha, Midnight, Qiyam,
  tomorrow's Fajr), widest times (`12:19 PM`, `11:41 PM`)
- Every status at once: made up, late, jamaat, on time, missed, now, later
- English titles, and the Urdu RTL interface
- Text at 130% and 200%

### Part 1: what broke (old boards)

| # | Severity | Field | Worst-case value | What happens | Fix |
| --- | --- | --- | --- | --- | --- |
| B1 | Broken | Today list | 11 times at 130% text | Tomorrow's Fajr and Qiyam cut off below the nav, no scroll, no hint | T1: scrolling list, `min-height` rows, bottom fade |
| B2 | Broken | Silent window | Jamaat 1 min after start | Silence 6:10 to 6:27 starts before the 6:11 adhan; the adhan is muted by our own rule | J1: clamp to start, allow app alarms through DND |
| B3 | Broken | Today, RTL | Urdu interface | Times like `3:53 – 4:10` reorder to `4:10 – 3:53` in RTL; switch knobs and padding don't mirror | S10: `<bdi dir="ltr">`, logical properties |
| B4 | Broken | Nastaliq names | 200% text | Glyphs overrun the 42px row and the row above | T2: line-height 2, min-height |
| B5 | Ugly | City | `Dera Ismail Khan Cantonment` | Pushes the date block to the right edge and wraps it under | T5: ellipsis |
| B6 | Ugly | Tracker heads | English titles | `Maghrib` and `Jumu'ah` overflow 58px columns | K3: 13px English heads |
| B7 | Ugly | Widget 4×2 | City + Hijri | Header row overlaps | W2 |
| B8 | Ugly | Watch | `Dera Ismail Khan Cantonment` on a round screen | Not shown today; when added it must stay inside the 80% safe circle | Watch shows city only on the Qibla screen |
| B9 | Ugly | Jamaat countdown | `in 1 min` | Fine, but "Jamaat in 0 min" would show at the jamaat minute | Copy rule: "Jamaat now" from 0 to +5 min, then the post-jamaat prompt |
| B10 | Fragile | Masjid name | `Jamia Masjid Example Long Name, Sample Town Block 12-B` | Settings value column and widget subtitle have no truncation | J3: truncate in Settings, wrap to 2 lines on Auto-silent, ellipsis on widgets |
| B11 | Fragile | Every free-text field | city, masjid, reminder title | No maximum length anywhere | Limit masjid and reminder titles to 60 characters in the form and the database |

### Part 2: choices that belong to the user

These were first listed as design decisions. They are user preferences, so each is now a setting with a
sensible default:

| Choice | Where | Options | Default |
| --- | --- | --- | --- |
| Digits | Settings > Language and numbers | Western `3:41`, Urdu `۳:۴۱` | Western |
| Clock | Settings > Language and numbers | 12-hour, 24-hour, same as phone. In Urdu the 12-hour clock names the part of the day (صبح، دوپہر، سہ پہر، شام، رات) instead of AM/PM | Same as phone |
| What gives way on the 4×2 widget at large text | Widget setup (shown when adding the widget) | Hide start times, show the next three prayers, keep the normal text size | Hide start times |
| Calendar Year view | Calendar > Year, remembered; also Settings > Calendar year view | Months (stacked bar per month), Every day (calendar heatmap), By prayer | Months |

### Part 3: what held up under the worst case

- `Jumu'ah` in English fits every Today row and the Tracker legend.
- Tabular figures kept `12:19 PM` and `11:41 PM` aligned in the 72px columns.
- Status glyphs stayed distinguishable in Black at 3:1 or better once S2 was fixed.
- The five-tab nav fits at 320px with 12px labels.

## 4. Motion review (review-animations)

The boards had no motion, so this reviews the motion spec written into `DESIGN.md` §6, against the ten
standards.

| Before | After | Why |
| --- | --- | --- |
| No press feedback specified | `transform: scale(0.97)` on `:active`, 150ms `cubic-bezier(0.16, 1, 0.3, 1)` | Buttons must respond on press (emil, apple-design §1) |
| Status glyph would swap instantly on "Mark prayed" | 150ms cross-fade, glyph `scale(0.95 → 1)` | State indication; tens of times a day, so short |
| Countdown / progress bar might animate per tick | No animation; value updates once a minute | 100+ views a day: never animate (emil frequency table) |
| Current-row highlight could jump between rows | 300ms move of the highlight on the prayer change | Spatial consistency, happens 5 times a day |
| Full-screen alert enter unspecified | 500ms opacity + 16px rise, once per prayer; exit 150ms | Rare and important; exit faster than enter (asymmetric timing) |
| Sheets (Locations, Calendar day) unspecified | Enter 300ms, exit 150ms, same edge both ways, drag-to-dismiss with velocity | apple-design §7 spatial consistency, §5 velocity handoff |
| No reduced-motion rule | Opacity only, 150ms, no movement | review-animations standard 8 |

Verdict: **approve** for the spec as written. Durations over 300ms are limited to the full-screen alert
(rare) and the current-row move (5 a day), both justified.

## 5. Skill rules not adopted, and why

- **high-end-visual-design**: double-bezel nested cards, pill CTAs with nested arrow icons, `py-24`
  sections and scroll-entry reveals on every block. These are landing-page moves; in a utility opened
  five times a day they add noise and break the "no cards in cards" rule.
- **minimalist-ui**: warm cream palette, serif display headings, bento grids. The approved direction is a
  cool green-teal; serifs would clash with Nastaliq.
- **ui-ux-pro-max palette**: the `--design-system` and colour searches for "calm prayer / spiritual"
  return violet `#7C3AED` on lavender. Rejected under the No list; the type search's accessibility pick
  (Lexend + Source Sans 3) was weighed against IBM Plex Sans, which wins on its Arabic sibling face.
- **design-taste-frontend**: "no hand-rolled SVG icons". The canvas requires inline SVG, so the boards
  keep hand-drawn 2px-stroke icons; the app build uses Material Symbols Rounded at weight 400 for system
  icons and our own glyphs only for prayer status.
- **apple-design §12 translucent materials**: Android's nav bar is opaque in Material 3; a blurred bar
  would be the iOS idiom on Android.
