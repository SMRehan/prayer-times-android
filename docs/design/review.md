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

---

# Round 2 review: boards added or changed since v1 (14 Oct 2026)

Scope: everything added after the first pass. Today (Start · Jamaat and Ends · Preferred columns, pinned
header, adhan and auto-silent status), the notification bar and Live Update, Islamic dates, Calendar month
(event marks, red zero-prayer days), the year heatmap, Hijri date (seven calendars), Rules for each prayer
(Fajr and Dhuhr), the Qibla dial, the five-tab navigation and the Dark theme page.

Skills loaded for this pass: apple-design, emil-design-eng, break-ui, mobile-native, ui-ux-pro-max (searches:
color-only meaning, touch target size, small text, sticky headers; plus the `pro-rules.md` pre-delivery
checklist), minimalist-ui, redesign-existing-projects, design-taste-frontend, high-end-visual-design,
design-system, review-animations.

How it was checked: every board rendered headless at its real size, Today at 100%, 130% and 200% text and
in the Urdu interface (`StressToday`), light and dark; contrast measured with the OKLCH checker; every
`{{ hole }}` resolved for every tweak combination.

Not applied, on purpose: design-taste-frontend and high-end-visual-design are written for landing pages and
portfolios (taste-skill §13 lists native mobile as out of scope), so their hero, bento, eyebrow and
"double-bezel" rules don't apply to an Android utility. minimalist-ui's Phosphor icons and serif headings
stay out for the same reasons recorded in §5 of round 1.

## R2.1 What held up

- **Five tabs** (Today, Qibla, Calendar, Reminders, More) is within the bottom-nav limit of five
  (ui-ux-pro-max `bottom-nav-limit`); every tab has a text label and the current tab is marked.
- **Masjid glyph for jamaat** differs from "on time" by shape (filled disc with a masjid vs ring with a
  check), not colour alone.
- **Contrast**: preferred-until amber text 7.1:1 (light) and 10.5:1 (dark); zero-day number 6.4:1 and
  8.9:1; Islamic date tags 7.8:1 to 10.7:1; jamaat icon 9:1. All pass AA.
- **Pinned table header** stays put while the list scrolls and the list never hides under it.
- **Qibla dial** turns as one physical object with the Kaaba on its rim and a fixed index line, so the
  metaphor follows real-world physics (apple-design §16 Familiarity).
- **Back paths**: every screen under More returns to More; Islamic dates returns to Calendar (apple-design
  wayfinding: "how do I get out?").
- **Hijri date** now matches what Pakistan announced, and the settings say where each calendar's date comes
  from (apple-design Responsibility: don't show a date the user's community doesn't use).

## R2.2 Findings

Severity as in round 1: **High** = fails WCAG 2.1 AA or breaks a journey; **Medium** = visible defect or a
rule broken in several places; **Low** = polish.

| # | Sev | Screen | Finding | Rule it breaks | Fix |
| --- | --- | --- | --- | --- | --- |
| 1 | High | Today, 200% text | The prayer list shrinks to nothing: hero, sun arc and a status row that now wraps to three lines take the whole screen; only the column header is visible above the nav. | WCAG 1.4.4 / 1.4.10; apple-design §15 "scale layout with the text"; break-ui | Above 130% text, let the whole screen scroll as one (hero scrolls away, column header pins), hide the sun arc, and put adhan and silent status on one line of icons. |
| 2 | High | Calendar month | A red day (no prayer prayed) is told apart by colour only: the red fill is 1.17:1 against the page (1.41:1 dark), so the signal rests on the red number. | ui-ux-pro-max `color-not-only` (High); non-text contrast 3:1 | Add a shape: a small dashed ring around the number, or a "0" under it, and keep the tint. |
| 3 | Medium | Calendar month | The day strip under a zero day shows unmarked prayers in the same red as missed ones, but the make-up count doesn't include them. Two meanings, one colour. | apple-design Familiarity "same look, same behaviour"; break-ui | Draw unmarked prayers as hollow ticks (outline only); keep solid red for missed. |
| 4 | Medium | Today, worst case | Dhuhr's jamaat wraps to "12:30 / PM" because the masjid mark eats the column width. | break-ui "never truncate or wrap numbers you compare" | `white-space: nowrap` on every time; widen the Start · Jamaat column by the icon width (14px). |
| 5 | Medium | Today, 130% and 200% | Times split across lines ("Preferred until 4:32 / PM", "6:27 / AM") and the extra rows drop their times below the name. | break-ui; apple-design §15 | `nowrap` on time strings; at 130%+ shorten "Preferred until" to "Best until"; let extra rows stack name over time on purpose. |
| 6 | Medium | Today, 130%+ | The city name truncates to "Kar…" at 130% and disappears at 200%; the date block keeps its full width. | break-ui "never truncate what identifies the screen" | At large text, move the date under the city row so both get the full width. |
| 7 | Medium | All new boards | New colours were added as per-board literals (`prefText`, `jamaatText`, `zeroBg`, `zeroInk`, `event`), not as tokens. | design-system three-layer tokens; DESIGN.md §3.1 | Add them as semantic tokens to `design/tokens/themes.json` for all five themes and list them in DESIGN.md §3. |
| 8 | Medium | Rules for each prayer | "Fixed" rows (Fajr ends at sunrise, Dhuhr ends when Asr starts) are rendered as buttons that do nothing. | ui-ux-pro-max `disabled-state-clarity` | Render fixed rows as plain text rows (no button, no hover/press state), keep the "Fixed" tag. |
| 9 | Low | Today status, notification actions | Adhan/Silent status links are 40px tall; notification actions 44px. Android asks for 48dp. | ui-ux-pro-max touch target (48dp Android) | Keep the visual size, make the hit area 48dp. |
| 10 | Low | Islamic dates | A "White-day fasts" row repeats under every month and pushes the real events down. | apple-design Simplicity: show the common path first | Keep only the next white days; the weekly/monthly fasts card at the top already covers the rest. |
| 11 | Low | Islamic dates | The amber date block marks "major days" with colour only and no legend. | ui-ux-pro-max `color-not-only` | Drop the amber block (the tags already say Eid, Night, Fast) or add one line of legend. |
| 12 | Low | Hijri date | Seven cards with two to four lines each make the page scroll about 500px; the "26 / 28" at the right of each card has no label. | apple-design Simplicity; minimalist-ui | One-line rule per calendar, full text when selected; label the number "Today 28". |
| 13 | Low | Today | The pinned header uses a 1px divider. | apple-design §12 "scroll edge effects, not hard dividers" | Show a soft fade under the header only once the list has scrolled. |
| 14 | Low | Notification bar | The chip label ("Asr ends") is 11px. | ui-ux-pro-max readable font size | 12px minimum; the system font in notifications already renders slightly larger. |
| 15 | Low | Every phone board | Boards start at the top edge with no status bar; Android 15 draws apps edge to edge. | mobile-native §7 safe areas | In code, pad the Today header and the nav bar with the system bar insets; note it in DESIGN.md §5. |

## R2.3 Break-ui stress test (new boards)

Worst case used: Dera Ismail Khan Cantonment, Tue 8 Dec, jamaat 1 minute after start, every tracker
status, English titles, Urdu interface, text at 130% and 200%; Calendar with a zero-prayer day and a
29-day month; Islamic dates in dark; Hijri set to each of the seven calendars.

### What broke

| # | Severity | Field | Worst-case value | What happens | Fix |
| --- | --- | --- | --- | --- | --- |
| 1 | Broken | Today list height | text 200% | List area collapses to 0 rows | Finding 1 |
| 2 | Ugly | `jamaat` time | 12:30 PM next to the masjid mark | Wraps to two lines | Finding 4 |
| 3 | Ugly | phase labels, sun times | text 130–200% | "PM" and "AM" drop to the next line | Finding 5 |
| 4 | Ugly | `city` | Karachi at 130%, any city at 200% | Truncates, then vanishes | Finding 6 |
| 5 | Fragile | Islamic dates, Hijri, Calendar | any text size | These boards have no text-size tweak, so large text is untested | Add the `text` tweak used on Today |

### Decisions for you

- **Unmarked past days**: count them as missed (and owed), or keep them separate as "not marked"?
  Recommendation: separate. The app doesn't know the user didn't pray, and adding them to "owed" would
  inflate the make-up list.
- **Large text on Today**: scroll the whole screen, or keep the hero fixed and shrink it?
  Recommendation: scroll the whole screen above 130%; it's what Android's own clock and calendar do.

### What held up

- Urdu interface: columns mirror correctly, Nastaliq names keep their line height, times stay in reading
  order inside `bdi`.
- English titles with the long city: the hero, phase bar and status row fit at 100%.
- A 29-day Hijri month: grid, moon strip and daylight chart all handle it.
- Dark theme: every new board reads correctly on the Dark theme page.

## R2.4 Motion review (review-animations, emil-design-eng)

These boards are static, so this covers the motion they imply and the marking proposals in
`docs/research/marking-motivation.md`.

| Before | After | Why |
| --- | --- | --- |
| Mark glyph fills over 300 ms | Fill in 200 ms with `cubic-bezier(0.23, 1, 0.32, 1)`; haptic on the same frame | Feedback on a press belongs at 100–200 ms; apple-design §13 harmony: haptic and visual fire together |
| "27 times the reward" line fades in and stays 2 s | Fade in 150 ms, out 200 ms; no movement under reduced motion | Exit at least as fast as enter; reduced motion keeps opacity, drops travel |
| Islamic dates filter switches instantly | Move the selected pill with a 150 ms transform, list swaps without animation | The pill is state indication; animating the list on a filter used often is noise |
| Calendar day tap | No animation on the cell; the day panel updates in place | Tapped tens of times a day: emil frequency table says reduce to nothing |
| Pinned header divider always shown | Fade the edge in over 150 ms once scrolled | apple-design scroll edge effect; ties the divider to state, not decoration |

**Verdict: Approve with the five changes above.** Nothing animates on a high-frequency action, nothing
enters from `scale(0)`, and no layout property is animated. Reduced motion must be specified for the mark
moment before it is built.

## R2.5 Pre-delivery checklist (ui-ux-pro-max `pro-rules.md`)

- Light and dark contrast checked separately: pass (see R2.1), except the zero-day fill (finding 2).
- Touch targets ≥ 48dp: fail on two controls (finding 9).
- Colour never the only signal: fail on zero days and major-day blocks (findings 2, 11).
- Disabled states non-interactive: fail on fixed rule rows (finding 8).
- Largest text size: fail on Today (finding 1); other new boards untested (break-ui item 5).
- Semantic tokens only: fail on five new colours (finding 7).
- Icons from one family, consistent stroke: pass.
- No emoji as icons: pass.

## R2.6 Fixes applied (14 Oct 2026)

| # | Outcome | Where |
| --- | --- | --- |
| 1 | Fixed. Above 130% text Today scrolls as one screen, the sun arc hides, adhan and silent shrink to icon plus "On" or the times. At 200% the list starts right under the Mark button. | `Main.dc.html` (`lay`) |
| 2 | Fixed. Zero-prayer days get a dashed red ring in the month grid and red stripes in the year heatmap; the month summary says how many there are. | `Calendar.dc.html`, `TrackerYear.dc.html` |
| 3 | Fixed. Unmarked prayers are hollow outlines in the day strip; solid red stays for missed. Unmarked days are not added to "to make up" (your decision, recommendation taken). | `Calendar.dc.html` |
| 4 | Fixed. Every time is `nowrap`; the Start · Jamaat column is 6px wider and the gap between the two time columns is 8px, so 12:30 PM fits with its masjid mark. | `Main.dc.html` |
| 5 | Fixed. Phase labels keep their times whole ("Preferred until" may wrap, "4:32 PM" never splits); sun-arc times are `nowrap`. | `Main.dc.html` |
| 6 | Fixed. Above 130% the date block moves under the city row. | `Main.dc.html` |
| 7 | Fixed. `jamaatText`, `prefText`, `event`, `zeroBg`, `zeroInk` added to all five themes. | `design/tokens/themes.json`, DESIGN.md §3.2 |
| 8 | Fixed. Fixed rule rows are plain rows, not buttons. | `PrayerRules.dc.html` |
| 9 | Fixed. Adhan and silent status have 48px hit areas; notification actions are 48px. | `Main.dc.html`, `NotifBar.dc.html` |
| 10 | Fixed. Only the next white days are listed; the card at the top covers the rest. | `IslamicDates.dc.html` |
| 11 | Fixed. The amber date block is gone; tags carry the meaning. | `IslamicDates.dc.html` |
| 12 | Fixed. One-line rule per calendar, the full rule on the selected one; the number reads "Today 28". The page scrolls 312px instead of 494px. | `HijriSettings.dc.html` |
| 13 | Fixed. The pinned header ends in a 12px fade instead of a hairline. | `Main.dc.html` |
| 14 | Fixed. Chip label is 12px. | `NotifBar.dc.html` |
| 15 | Fixed in the spec. Edge-to-edge insets are a code concern; DESIGN.md §5 now says which edges take which inset. | DESIGN.md §5 |
| Motion | Applied. Mark fill 200ms with the haptic on the same frame; reward line 150ms in, 200ms out; segment pill 150ms; no animation on day taps. | DESIGN.md §6, `docs/research/marking-motivation.md` |

Still open: break-ui item 5. Islamic dates, Hijri date and Calendar month have no text-size tweak yet, so
their large-text behaviour is reasoned from the CSS (flex rows that wrap, no fixed heights on text) rather
than seen.

## Watch redesign (20 Oct 2026)

Brief: the owner found the watch app too dense and too many taps. Redrawn: Home (`WatchApp`), Today and This
week (`WatchDay`), marking, change and make up (`WatchMark`), and a new navigation map (`WatchFlow`). Tile,
complications, alerts, Qibla/Hijri and the phone's watch settings are unchanged. The repo files are the source of truth.

| Task | Before | After |
| --- | --- | --- |
| Mark the current prayer | Prayed, choice, back: 3 taps | Prayed: 1 tap, 4 s to undo |
| Change how it was marked | not possible without undoing | Change on the result: 2 taps |
| Mark another prayer today | back to home, Today chip, find it: 3+ | swipe up, tap the row: 1 swipe, 1 tap |
| Today's jamaat times | tap the Today chip, scroll | 1 swipe up, no scrolling |
| Make up a prayer | chip, row, back: 3 taps | swipe left, tap the row: 1 swipe, 1 tap |
| Qibla | tap the chip | 1 swipe right |

Density: Home went from nine text items (clock, name, jamaat, silent, two next prayers with two times each,
button, five chips) to three plus one button. Today dropped the adhan times and the non-prayer times
(Imsak, Sunrise, Duha); they stay on the phone.

How it was checked: every board rendered locally with the Design runtime in the browser pane, in Urdu and
English, demo and worst-case data (Jumu'ah, 12:45, 59 minutes, 18 to make up, three choices). Found and fixed:
Urdu weekday letters and date too small (12px to 17px); navigation map arrows overlapping the circles. The
Wear app was built and run on the Wear_61 emulator: Home, Today, This week, Make up, Qibla, the mark result
with its ring and the one-tap flow were seen. Not seen on the emulator: Change tiles, the Hijri page, real
paired data, and a physical watch.

Not done: no text-size tweak on the watch boards (Compose keeps the system font scale; checked only in code);
the design skills named in the standing process (apple-design, emil-design-eng, break-ui, ui-ux-pro-max) were
not re-run for this pass, so no checklist output is recorded here. Open for the owner: Today's 31dp rows (above).

### Watch redesign, second pass: reference photos (20 Oct 2026)

Five photos of the reference app on a Pixel Watch were forwarded (watch face with complications, times list
with side circles, Qibla compass, Hijri grid with month rail, two-row countdown on a day ring). Adopted as
layout and interaction: the side shortcut circles, the day ring with sun markers, current-green and
next-amber colour coding, the degree-ring compass, dual Hijri/Gregorian cells with a month rail. Not adopted:
its purple and blue colours, icon and name (DESIGN.md §1 forbids them); the watch-face complication layout
(ours stay as designed). Drawn: `WatchApp` (side circles), `WatchDay` (colour-coded Today), `WatchCountdown`
(new), `WatchMore` (Qibla and Hijri rebuilt), `WatchFlow` (Day page added).

Found while rendering: text with `{{ }}` holes inside SVG `<text>` does not render in the Design runtime, so
compass labels are HTML overlays; Urdu names need a line-height of about 2 above a second line.
Not built in the Wear app yet.

Day countdown restyled to match the phone (20 Oct 2026, the owner's request after seeing the first version): brand
green surface `oklch(33% 0.035 175)`, thin track ring `oklch(46% 0.03 175)` with the elapsed day in
`onBrand2`, the sun an amber disc with a brand-colour ring (a pale dot after sunset), sunrise and sunset as
outlined marks, the first row an amber pill (the thing to act on) and the second an outlined pill, off-white
text, hairline divider. This board now departs from DESIGN.md §12's rule that the watch always uses the Black
set; the other watch boards are still on it. Decision for the owner: move the whole watch to the brand surface, or
keep Black for battery on the always-on display.

All watch boards moved to the phone's brand-green look and the Wear app's tokens follow (`Theme.kt`):
surface, wells, text, ring, off-white primary button (21 Oct 2026, the owner: "match the aesthetics on all
screen"). This settles the open question above: the whole watch is on the brand surface; the cost is battery
on an always-on display, which Wear OS dims.

Jamaat and preferred time: Today rows show the jamaat time with a mosque mark and the preferred-until time
with an amber square (the phone's table legend); Home shows "Preferred until 3:54" under the countdown; the Day
page rows show "Jamaat" and "Preferred" or "Starts". The feed carries `prefLabel` and a `preferredUntil`
template. Built in the Wear app: Home, Today and the tokens (seen on Wear_61). Not built: the mosque mark in
Today rows, the Day, Qibla and Hijri redesigns.


## Calendar status lists, 6 Dec 2026

Boards: StatusList (tweaks: theme, status, view, names, text, data), WeekFix (before and after), StatusFlow, StatusStates, DarkStatus, StressStatus. CalendarWeek now shows 7 days newest first and its five tiles open the list; CalendarWeekBefore keeps the old 8-row board for comparison. The page generalises the Missed prayers page (the other session's MissedPrayers board, still uncommitted in the main checkout) to all five statuses.

- Week view: the range started 7 days back and included today, so it had 8 rows. It is now `weekRange(today, offset)`: 7 days ending today, newest first; earlier pages are the 7 days before, with no gap or overlap.
- One list page for every status (`/calendar/list?status=`), not separate screens. `/calendar/make-up` redirects to it on Missed. Default range last 7 days with an All dates button; a paged-back Week tile opens the list on that week (`from`, `to`).
- Status tiles double as the filter and the count (apple-design: one control per job). Chips for range, prayers, and sort/group.
- Made up is one tap with an Undo snackbar (emil-design-eng: reversible actions don't ask first). The row and its button are siblings: a labelled Pressable hides what is inside it from screen readers.
- Differs from the boards: sort and group open as a bottom sheet, not an anchored menu (simpler and reachable at 200% text).
- Decided (Rehan, 6 Dec): unmarked counts as missed everywhere. `owedKeys` in `status_list.dart` is the one definition behind the Calendar badge (`owedProvider`), the watch feed (`AlertSync.owedFor`) and the list. Counting starts on the first marked day (nothing marked: nothing owed), a prayer whose time has not ended is not missed, and today's ended-but-unmarked prayers count. The watch's "to make up" list can now be long; it is not capped.
