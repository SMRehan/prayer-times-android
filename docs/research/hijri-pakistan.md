# Pakistani Hijri date: sources and plan

Question: can the app show the Hijri date as Pakistan uses it (the one in the newspapers), instead of a
calculated date that is often a day ahead?

## How Pakistan sets the date

- The **Central Ruet-e-Hilal Committee** decides when each Hijri month starts, from moon-sighting reports
  collected the evening of the 29th. The Ministry of Religious Affairs (MoRA, mora.gov.pk) publishes the
  arrangements and decisions as press releases; newspapers and PTV carry the announcement the same night.
- Pakistan's date often runs **one day behind** Umm al-Qura (Saudi Arabia) because the month starts
  only after a local sighting.
- The Ministry of Science and Technology launched **pakmoonsighting.pk** in 2019 with a five-year
  calculated Hijri calendar. It has disagreed with the committee (Safar 1441: the site said 30 Sep, the
  committee said 1 Oct). Checked 11 Oct 2026: latest content is from 2020–2021, so it is not maintained.

## APIs checked

| Source | What it gives | Pakistan-accurate? |
| --- | --- | --- |
| Ruet-e-Hilal Committee / MoRA | Announcements as press releases and PDFs | Yes, but no API or feed |
| pakmoonsighting.pk | Calculated five-year calendar | No; stale since 2021 and sometimes contradicted the committee |
| AlAdhan API (`calendarMethod` = UAQ, HJCoSA, DIYANET, MATHEMATICAL) | Conversions; default is Umm al-Qura since Jan 2025; `adjustment` works only with MATHEMATICAL | No Pakistan method |
| hijri-calendars.com | Free Umm al-Qura conversion API | No, Saudi tables |
| moonsighting.org.uk | UK sighting-based API, token required | No, UK |

## Checked against this year's announcements (14 Oct 2026)

A crescent-visibility forecast for Karachi (Odeh's criterion, computed with the JPL DE421 ephemeris)
against what the committee actually announced:

| Month (1448) | Forecast start | Announced start | Umm al-Qura |
| --- | --- | --- | --- |
| Rabi al-Awwal | Sat 15 Aug | Sat 15 Aug | Fri 14 Aug |
| Rabi al-Thani | Sun 13 Sep (marginal: V = 5.78, just above the 5.65 naked-eye line) | **Mon 14 Sep**: cloudy, not sighted | Sat 12 Sep |
| Jumada al-Ula | Tue 13 Oct | Tue 13 Oct | Mon 12 Oct |

So on Fri 9 Oct it was 26 Rabi al-Thani in Pakistan and 28 in Makkah. Umm al-Qura was two days
ahead this month, which is why it can't stand in for the Pakistani date.

The forecast is right when the crescent is clearly visible or clearly not; it can miss when visibility
is marginal or the weather is bad. The app should say "expected" and, when V is near the line, "may be a
day later".

## Plan for the app

1. **Compute locally** with a crescent-visibility forecast for Pakistan (Odeh's criterion at Karachi and
   Islamabad), not Umm al-Qura. No network needed, and it matched the committee in 2 of the last 3 months
   where Umm al-Qura matched none.
2. **Pakistan source** (default when the location is in Pakistan): a small JSON file we host, listing
   the start date of each month as announced by the committee:
   `{"1448-05": {"starts": "2026-10-12", "announced": "2026-10-10T19:40+05:00", "source": "<MoRA press release URL>"}}`.
   The app fetches it once a day and on the 29th evening every 30 minutes until the month is settled.
   Someone (us, or a scheduled job that watches the MoRA press-release page) adds each month's line.
3. **Until the announcement**, the 29th shows "29 Rabi al-Thani, the month may end tonight" and the
   next day shows the date as "expected" until the feed confirms it.
4. **Manual adjustment** (−2 to +2 days) for people who follow a local committee or their masjid.
5. **Day changes at Maghrib** as an option, because the Hijri day begins at sunset.

Open decision for the owner: who maintains the feed (manual entry by us each month, or a scraper of the MoRA
press releases with manual review). Recommendation: scraper that opens a pull request, merged by hand.

## Sources

- [Daily Pakistan: Jumadi-ul-Awwal 1448 moon sighted, first day 13 Oct](https://en.dailypakistan.com.pk/12-Oct-2026/jumadi-ul-awwal-1448-ah-moon-sighted-in-pakistan-first-day-on-oct-13)
- [The Nation: moon not sighted, Rabi-ul-Sani begins 14 Sep](https://www.nation.com.pk/13-Sep-2026/moon-sighted-rabi-ul-sani-begin-tomorrow)
- [24 News: Rabi-ul-Thani moon not sighted](https://www.24newshd.tv/12-Sep-2026/rabi-ul-thani-moon-sighted-pakistan)
- [ARY: SUPARCO forecast for Rabi-ul-Sani](https://arynews.tv/rabiul-sani-moon-likely-to-be-sighted-on-sept-12-suparco)

- [Daily Times: Ruet-e-Hilal Committee meets for Zil Hajj moon sighting](https://dailytimes.com.pk/1306805/ruet-e-hilal-committee-to-meet-tomorrow-for-zil-hajj-moon-sighting-ahead-of-eid-ul-adha/)
- [MoRA press release: arrangements for moon sighting, Shaban 1443](https://mora.gov.pk/NewsDetail/YTAzNzgzNjYtNzNjMy00YjJjLTljNDQtYjc4MjMyNmExNDZk)
- [MoRA notification, Dul Hijjah 2026 (PDF)](https://www.mora.gov.pk/SiteImage/Misc/files/Dulhijah%202026(1).pdf)
- [Gulf News: Pakistan's first Islamic calendar (2019)](https://gulfnews.com/world/asia/pakistan/eid-al-fitr-in-pakistan-on-june-5-according-to-the-countrys-first-islamic-calendar-1.1558882822737)
- [Madhyamam: Pakistan launches first official moonsighting website](https://english.madhyamam.com/international/2019/may/28/pakistan-launches-first-official-moonsighting-website)
- [Express Tribune moon-sighting coverage](https://tribune.com.pk/moon-sighting)
- [AlAdhan Hijri calendar methods](https://api.aladhan.com/v1/islamicCalendar/methods)
- [Islamic Network community: calendarMethod and adjustment](https://community.islamic.network/d/109/3)
- [hijri-calendars.com](https://hijri-calendars.com/embed.php?lang=en)
- [moonsighting.org.uk Hijri date API](https://www.moonsighting.org.uk/moon/hijri-date-api-cat.html)

---

# Automatic month starts: research, 15 Nov 2026

Question: can the app learn each Pakistani month start by itself, instead of the hand-edited `announced`
table in `app/lib/core/engine/hijri.dart` plus the user confirming the month in Settings › Hijri date?

Short answer: yes, with a small hosted JSON feed written by a watcher that reads news feeds on the 29th
evening and publishes a month start only when two independent publishers agree. An open project,
[pakistan-hijri/hijri-api](https://github.com/pakistan-hijri/hijri-api), already does most of this and
has matched every month of the last year, so it is both a quick first step and a useful second source.

Everything below was checked live on 15 Nov 2026 unless a line says otherwise. Raw working notes
(longer, with every curl result) are in the side-session notes folder:
`primary-sources.md`, `secondary-sources.md`, `month-starts-and-feeds.md`.

## 1. The last 13 months, verified

Pakistan's 1st of each month, from at least two independent sources each (MoRA's own notification image
where one exists), against Umm al-Qura (AlAdhan `calendarMethod=UAQ`) and the tabular civil-epoch calendar
(AlAdhan `MATHEMATICAL`, which agrees with `PakistanHijri.tabular`).

| Month | Committee met (29th) | Sighted? | Pakistan 1st | Umm al-Qura 1st | Tabular 1st | Sources |
| --- | --- | --- | --- | --- | --- | --- |
| Jumada al-Akhirah 1447 | Fri 21 Nov 2025 | No | Sun 23 Nov 2025 | 22 Nov | 22 Nov | MoRA, Dunya, Daily Pakistan |
| Rajab 1447 | Sun 21 Dec | Yes | Mon 22 Dec | 21 Dec | 21 Dec | MoRA, APP, ProPakistani |
| Sha'ban 1447 | Mon 19 Jan 2026 | No | Wed 21 Jan | 20 Jan | 20 Jan | MoRA, Aaj, Dunya |
| Ramadan 1447 | Wed 18 Feb | Yes | Thu 19 Feb | 18 Feb | 18 Feb | MoRA, APP, Dawn |
| Shawwal 1447 | Thu 19 Mar | No | Sat 21 Mar | 20 Mar | 20 Mar | APP, Dawn, The News |
| Dhu al-Qa'dah 1447 | Sat 18 Apr | Yes | Sun 19 Apr | 18 Apr | 18 Apr | APP, Daily Pakistan, Radio Pakistan |
| Dhu al-Hijjah 1447 | Sun 17 May | Yes | Mon 18 May (Eid 27 May) | 18 May | 18 May | Dawn, Business Recorder |
| Muharram 1448 | Mon 15 Jun | No | Wed 17 Jun | 16 Jun | 17 Jun | Dawn, Aaj |
| Safar 1448 | Wed 15 Jul | Yes | Thu 16 Jul | 15 Jul | 17 Jul | MoRA, ARY, Minute Mirror |
| Rabi al-Awwal 1448 | Thu 13 Aug | No | Sat 15 Aug | 14 Aug | 15 Aug | MoRA, APP, Aaj |
| Rabi al-Thani 1448 | Sat 12 Sep | No | Mon 14 Sep | **12 Sep** | 14 Sep | MoRA, The Nation |
| Jumada al-Ula 1448 | Mon 12 Oct | Yes | Tue 13 Oct | 12 Oct | 13 Oct | MoRA, Bol News, The Pakistan Connect |
| Jumada al-Akhirah 1448 | Tue 10 Nov | No | Thu 12 Nov | 11 Nov | 12 Nov | APP Urdu, Pakistan Observer, 24 News HD |

What this says:

- **The bundled table is correct.** Rabi al-Awwal 15 Aug, Rabi al-Thani 14 Sep and Jumada al-Ula 13 Oct
  all match. The app is now past the table: Jumada al-Akhirah 1448 began **12 Nov 2026** and the app shows
  it as "expected" unless the user confirmed it. (The example line in "Plan for the app" above,
  `"1448-05": {"starts": "2026-10-12"}`, has the wrong date; it is 13 Oct.)
- Umm al-Qura matched Pakistan in 1 month of 13, and was two days early for Rabi al-Thani. The tabular
  calendar matched in 6 of 13. Neither can stand in for the committee.
- The next decision is **Rajab 1448 on the evening of Thu 10 Dec 2026**: 1 Rajab is 11 Dec if sighted,
  12 Dec if not.
- Regional splits are real but limited to the big months. For Shawwal 1447 parts of Khyber Pakhtunkhwa
  (Bajaur, Mohmand, Bannu, Lakki Marwat, rural Peshawar, Mardan, Charsadda) kept Eid on 20 Mar; Dawn reports
  parts of Bajaur began Ramadan with Saudi Arabia on 18 Feb. The Peshawar Masjid Qasim Ali Khan committee
  agreed with the central one for Shawwal; its Ramadan decision was not found.

A useful fact for the design: the committee meets on the 29th, so the only two answers are "sighted, the
1st is tomorrow" or "not sighted, the month has 30 days and the 1st is the day after". The watcher never has
to read a date out of a story; it has to decide sighted or not, and use any stated date as a check. And
from day 31 onwards the new month has certainly begun, so the unknown is one day wide and lasts about a day.

## 2. Official sources

| Source | URL | Format and access | Lag after the decision | Usable for detection? |
| --- | --- | --- | --- | --- |
| APP (state news agency), English and Urdu | `https://www.app.com.pk/wp-json/wp/v2/posts?search=…&after=…`, `https://urdu.app.com.pk/urdu/wp-json/wp/v2/posts?search=…`, also `/feed/?s=…` | WordPress JSON with exact PKT and UTC times; behind Cloudflare but no challenge with curl | 0.5 to 3 h (12 Oct: 20:19; 10 Nov Urdu: 20:08) | **Yes, best official one.** But English missed 12 Sep and 10 Nov, Urdu missed 12 Sep, and headlines carry date typos (APP Urdu wrote "12 October" for 12 Nov). |
| MoRA monthly calendar JSON | Google Apps Script `.../exec` loaded by MoRA's Monthly Hijri Calendar page (URL in notes) | 178-byte JSON: Hijri month, day-1 date, link to the notification | Updated by hand; on 15 Nov it still showed Jumada al-Ula, 5 days after the next decision | Confirmation only. URL can change without notice. |
| MoRA news | `https://mora.gov.pk/LatestNews` → `https://mora.gov.pk/NewsDetail/<base64 GUID>` (`/News` is 404) | Server-rendered HTML, no anti-bot. LatestNews is one 1.3 MB page with the whole archive since 2020. The decision itself is an image (scan or WhatsApp photo), so it needs OCR. HEAD requests return 500; use GET. | 38 h, 41 h, 5.5 days and 32 days for the four checked; Shawwal to Muharram 1447–48 and Jumada al-Akhirah 1448 never posted | No. Late and incomplete. Good as the "official" stamp when it does appear. The 2022 NewsDetail link in the sources above still works, so the URL scheme is stable. |
| Radio Pakistan | `https://www.radio.gov.pk/newslist/1` | HTML, latest 12 items only; no RSS, search or archive | Not measured | Only if polled live on the night. Did post Dhu al-Qa'dah 1447. |
| SUPARCO / PMD | PMD visibility PDFs, e.g. `https://cdpc.pmd.gov.pk/JAMADI_US_SANI_1447_AH.pdf`; SUPARCO forecasts reach the public through APP the day before | PDF / news | Before the decision | Forecast only, and wrong at times (SUPARCO said Rabi al-Thani would be visible on 12 Sep; it was not). PMD's server returned 500 on 15 Nov. |
| PID | `pid.gov.pk/press_detail/<id>` | HTML | n/a | No. No decision releases; last meeting notice found is from 2021. |
| PTV, X, Facebook, WhatsApp channel | | PTV behind a Cloudflare challenge (403); Facebook 400; X needs login and its embed endpoint returns stale tweets; nitter and xcancel are gone | n/a | Not feasible. |

So the official channels publish late (MoRA) or patchily (APP). None alone is enough.

## 3. Newspapers and TV sites

All of these fetch with plain `curl -A 'Mozilla/5.0'` unless noted. Lag is article time (PKT) after the
three recent decisions (12 Sep, 12 Oct, 10 Nov).

| Rank | Source | Poll | Routine months covered? | Lag |
| --- | --- | --- | --- | --- |
| 1 | Express Urdu | `https://www.express.pk/feed/` (50 items, about 11 h) | Yes, all four checked | 18:37, 20:15, 22:18 |
| 2 | Daily Pakistan English | `https://en.dailypakistan.com.pk/?s=moon+sighted&feed=rss2` (search feed, keeps history) | Mostly; missed Rabi al-Thani | 18:50, 21:44 |
| 3 | 24 News HD | `https://www.24newshd.tv/rss/pakistan` (`/feed` gives 406) | Jumada al-Ula and al-Akhirah | 20:02, 20:06. Rate-limits after about 10 requests. |
| 4 | Daily Jang | `https://jang.com.pk/rss/1/1` (time only in the RSS; quirky XML) | Jumada al-Akhirah, Rabi al-Awwal | Same evening |
| 5 | Dawn | `https://www.dawn.com/feeds/home` and `/feeds/pakistan`, full text in the feed; article pages give curl a Cloudflare 403 | Big months confirmed; routine months not verified | Feed holds only about a day, so poll on the night |
| 6 | Google News RSS search | `https://news.google.com/rss/search?q=Ruet-e-Hilal+committee+Pakistan&hl=en-PK&gl=PK&ceid=PK:en`, and an Urdu `رویت ہلال` query | Aggregates the above plus Dunya, Aaj, Bol, The Nation | What pakistan-hijri's watcher uses |

Not worth it: Express Tribune (holiday months only; `tribune.com.pk/moon-sighting` not updated since 2024),
Geo English and The News (holiday months only; The News moved Pakistan stories to `thenews.pk`, and
`thenews.com.pk/rss/1/1` is a year stale), Dunya (no working RSS), ARY (robots.txt forbids scraping and
blocks feeds), UrduPoint and Nawa-i-Waqt (bot challenge), Daily Times (10-item feed, forecasts only),
Dawn News Urdu (feeds stale since Jan 2026).

How the outcome is phrased:

- English: "X moon sighted, first day on Oct. 13"; "X moon not sighted in Pakistan; month to begin on
  November 12"; "not sighted anywhere in Pakistan".
- Urdu: `چاند نظر آگیا` (sighted); `چاند نظر نہیں آیا` or `نظر نہ آیا` (not sighted);
  `یکم جمادی الثانی 12 نومبر کو ہوگی`; `13 اکتوبر بروز منگل`; `شہادت موصول نہیں ہوئی` (no testimony received).
- Always test "not sighted" before "sighted", since one contains the other.

Traps a matcher must avoid:

- Forecasts and previews: SUPARCO and PMD predictions, "committee to meet today", Daily Pakistan's "Muharram
  likely to begin June 16" (it began 17 Jun).
- Stories edited in place: the slug and meta description keep "meeting underway" after the headline changes
  (Tribune, Geo, Jang), and The Nation's and 24 News's slugs drop the "not". Classify from the headline and
  body, never the URL.
- Relative days only ("tomorrow", "on Tuesday", `آج`, `کل`), or no date at all (Express Urdu's first
  Jumada al-Akhirah story). Resolve against the publish time in PKT, and remember some feeds label PKT
  times as +0000.
- Other committees: zonal testimonies (Quetta, Nokkundi), the private Peshawar committee (Popalzai, Masjid
  Qasim Ali Khan), Saudi, UAE and Indian moon news on the same evening.
- Last year's story for the same month, and junk search hits ("moon" matches Mamoon and moong; `چاند`
  matches `چاندی` silver-price stories).

## 4. Existing feeds and projects

| Candidate | What it is | Accuracy against section 1 |
| --- | --- | --- |
| **[pakistan-hijri/hijri-api](https://github.com/pakistan-hijri/hijri-api)** | MIT, created 6 Oct 2026, last push 11 Nov 2026, 13 stars. Static JSON on GitHub Pages: `https://pakistan-hijri.github.io/hijri-api/hijri/overrides.json` (the `shaheeranser.github.io` address in its README is now 404). One entry per month start since Muharram 1447, two source URLs each. A GitHub Actions watcher reads Google News RSS plus APP, Business Recorder and The News feeds, then opens a PR that a person merges. | **All 13 months match.** (Its five earlier 1447 entries were not checked.) For Jumada al-Akhirah 1448 (decided 10 Nov ~20:00) the watcher PR opened 05:37 PKT on 11 Nov and the confirmed entry was merged at 13:58 PKT, about 18 h after the decision. |
| Its generated calendar files | Per-year day tables | Do not use: days it marks predicted are raw Umm al-Qura, and the 1448 file skips from "30 Jumada II" on 11 Dec to "3 Rajab" on 12 Dec. Only `overrides.json` is trustworthy. |
| AlAdhan API | UAQ, HJCoSA, DIYANET, MATHEMATICAL | No Pakistan method; a fixed `adjustment` can't work because the offset varies (0, +1, +2). |
| UsmanGhias/pakistan-holidays | Holidays from the Cabinet's advance calendar | Eid al-Fitr, Ashura and Milad each a day off. |
| hijrinow.net "Pakistan" pages | Umm al-Qura relabelled | Wrong (Rabi al-Thani 12 Sep). |
| hamariweb, urdupoint | Hand-updated "today's Islamic date" pages | Cloudflare 403 to scripts. One hamariweb spot check matched. Not usable. |
| pakmoonsighting.pk, moonsighting.org.uk | | Stale since 2021; UK only. |

pakistan-hijri is young (six weeks, one or two maintainers), so the app shouldn't depend on it alone, but
its `overrides.json` is the best existing record and fits well as one input.

## 5. Extracting the decision

Recommended: **rules, not a model**, because the question is binary and the phrasing is narrow.

1. **Gate by date.** From the last known start S of the current month, the decision evening is D = S + 28
   days. Run only from D 18:00 PKT to D+1 14:00 PKT. Outside that window the watcher does nothing except a
   daily check for MoRA's official post.
2. **Collect.** APP English and Urdu (WordPress JSON, `after=D 12:00`), Express Urdu, Daily Pakistan search
   feed, Jang, 24 News HD (gently), Dawn, Google News RSS for the month's spellings in English and Urdu, and
   pakistan-hijri's `overrides.json`.
3. **Filter.** Published after D 17:00 PKT; headline names the month (a spelling list per month: Jamadi-us-Sani,
   Jumada al-Akhirah, جمادی الثانی and so on) and the moon (moon, crescent, Ruet-e-Hilal, چاند, ہلال); no forecast
   words (likely, expected, forecast, SUPARCO, to meet, امکان, پیشگوئی); no other committees or countries
   (private, Popalzai, Qasim Ali, zonal, Saudi, UAE, India).
4. **Classify.** "Not sighted" patterns first, then "sighted". Work out the implied 1st (D+1 or D+2). If the
   story states a date or weekday that disagrees, drop that story: that is how APP Urdu's "12 October" typo is
   caught.
5. **Agree.** Publish when **two different publishers** give the same outcome and none gives the other one.
   Publishers are counted by domain; APP English and Urdu count as one, Google News items count as their
   original publisher, and pakistan-hijri counts as one. On a conflict, publish nothing and alert.
6. **Overdue.** If nothing agrees by D+1 14:00 PKT, alert so the month can be entered by hand. The app keeps
   showing "expected" meanwhile, and from D+2 the month is certain anyway.
7. **Upgrade.** When MoRA's calendar JSON or a LatestNews post appears for the month, add its URL and mark
   the month official.

A local LLM (Ollama on the user's server) isn't needed for this. If a fallback is wanted later, use it only
for stories the rules can't classify, with a fixed JSON answer (`outcome`, `is_forecast`,
`is_central_committee`, `stated_date`), and never as one of the two agreeing sources on its own.

Ramadan, Shawwal and Dhu al-Hijjah need no special path: the committee and the rule are the same. They just
bring more stories, more regional and private-committee noise, and more readers who care. The feed follows
the central committee only; people who follow another committee use the existing ±2 day adjustment.

Polling: every 10 minutes from 18:30 to 01:00 PKT on D, then hourly until 14:00 on D+1. That is about 50
runs a month.

## 6. Hosting the feed

| Option | Reliability on the night | Works off the home network | Cost | Upkeep | Alerts |
| --- | --- | --- | --- | --- | --- |
| A. JSON in a public GitHub repo, served by GitHub Pages, watcher in GitHub Actions cron | Weak: GitHub delays scheduled runs under load and can drop them ("start of each hour" is the worst), and disables schedules after 60 days of no activity in a public repo. pakistan-hijri adds an external dispatcher for this reason. | Yes, public CDN | Free | Low | Failed runs and opened issues email the owner |
| A2. Same, but every update goes through a PR merged by hand | Adds the human delay: about 18 h in pakistan-hijri's last month | Yes | Free | One click a month | PR notification |
| B. A self-hosted server serves `/api/prayer/hijri` and runs the watcher | Good: always on, own scheduler, exact timing | Yes: the hub's `/api/prayer/*` routes are already public | Free (existing VM) | Mixes a public-data scraper into another service; one VM is a single point of failure for the phone | Hub already has Automate push and credential alarms |
| **C. Hybrid: watcher on the hub (or a tiny container beside it), output committed to a public GitHub repo, served by GitHub Pages** | Good timing from the hub; serving never depends on the hub | Yes, public CDN, no token | Free | Small: one container plus one repo | Automate push to the phone on conflict or overdue; GitHub issue as a second channel |
| D. App reads pakistan-hijri `overrides.json` directly | As good as their watcher and reviewer (about 18 h last month) | Yes | Free | None, until it changes or disappears | None |

C keeps the phone path simple (a public HTTPS file on a CDN, which also works on the watch's phone and with
no account), and puts the timing-sensitive part where scheduling is reliable. Pages for a public repo is
free; a private repo needs a paid plan for Pages, and `raw.githubusercontent.com` on a private repo needs a
token, which the app should not carry.

## 7. Feed schema and how the app merges it

```json
{
  "version": 1,
  "authority": "Central Ruet-e-Hilal Committee, Pakistan",
  "updated": "2026-11-10T20:40:00+05:00",
  "months": {
    "1448-06": {
      "starts": "2026-11-12",
      "sighted": false,
      "decided": "2026-11-10",
      "announced": "2026-11-10T20:08:00+05:00",
      "status": "confirmed",
      "sources": [
        "https://urdu.app.com.pk/urdu/...",
        "https://www.express.pk/story/2843467/..."
      ]
    }
  },
  "next": { "month": "1448-07", "decision_evening": "2026-12-10", "earliest": "2026-12-11", "latest": "2026-12-12" }
}
```

- `status` is `confirmed` (two publishers agree) or `official` (MoRA posted it too). Single-source reports
  never enter `months`.
- Keys are `YYYY-MM`. The app's `parseConfirmed` already reads `"1448-06"` the same as its own `"1448-6"`.
- `next` lets the app say "the month may end tonight" on the 29th and "Rajab starts 11 or 12 Dec" without
  computing it.

App side, in `PakistanHijri`:

1. Fetch once a day, and on the decision evening every 30 to 60 minutes (WorkManager's floor is 15 min).
   Keep the last good copy in settings so the app works offline.
2. Check each entry before use: the date parses, the month follows the previous known start by 29 or 30
   days, and it isn't more than a day in the future. Drop entries that fail.
3. Merge: `announced = {...bundled, ...feed}` (the feed may correct the bundled table), then the existing rule
   `{...confirmed, ...announced}` means a committee date replaces a hand-confirmed one. No new precedence
   logic is needed.
4. When the feed overrides a month the user confirmed with a different date, show a one-line note that the
   date was corrected.
5. The bundled table stays as the floor for a fresh install with no network.

## 8. Recommendation, ranked

1. **Build option C**: a small watcher (rules from section 5) running beside an existing self-hosted service, writing
   `hijri-pk.json` to a public repo served by GitHub Pages, publishing automatically when two publishers agree,
   with pakistan-hijri as one of the sources and an Automate push on conflict or overdue. About 1 to 2 days of
   work for the watcher and its tests, plus half a day for the app fetch, check and merge. Before trusting it,
   run it in dry-run against Rajab 1448 (10 Dec) and compare with pakistan-hijri.
2. **Ship option D first as a stopgap**: let the app read pakistan-hijri's `overrides.json` behind the same
   checks, so the "expected" label goes away from the next month. About half a day, and the app code is the
   same as for option 1; only the URL changes later.
3. Option A or A2 (GitHub Actions only) if running anything self-hosted is unwanted: simpler, but the cron is
   unreliable on exactly the evening that matters.
4. Option B (the hub serves the feed itself) only if the feed must stay off GitHub.

## 9. Decisions for the owner

1. Depend on pakistan-hijri at all: as a stopgap the app reads directly, as one source for our watcher, or
   not at all.
2. Build our own watcher, or stop at the stopgap.
3. Where the watcher runs: beside an existing self-hosted service (recommended), or GitHub Actions.
4. Publish automatically on two-publisher agreement (recommended), or every month through a PR you merge
   (adds hours, about 18 h in pakistan-hijri's case).
5. Where the app fetches from: GitHub Pages in a new public repo under your account (recommended; the repo
   and its history are public), or the hub.
6. How you want to be told about a conflict or an overdue month: Automate push, GitHub issue email, or both.
7. Whether a local Ollama fallback is worth adding later (recommendation: not for now).
8. Central committee only, with the ±2 day adjustment for anyone following another committee (recommended),
   or a per-region option for Khyber Pakhtunkhwa on Ramadan and Eid.
9. Whether to update the bundled table now with Jumada al-Akhirah 1448 = 12 Nov 2026, so current builds stop
   showing it as expected before any feed exists.

## Sources (checked 15 Nov 2026)

Official:

- [MoRA Latest News (archive list)](https://mora.gov.pk/LatestNews)
- [MoRA notification, Jumada al-Ula 1448](https://mora.gov.pk/NewsDetail/MWFmNzg5MzUtMjdkNy00NGVkLTg0OGUtM2FiMWFkMTQyNmFm)
- [APP WordPress posts API](https://www.app.com.pk/wp-json/wp/v2/posts?search=moon)
- [APP Urdu WordPress posts API](https://urdu.app.com.pk/urdu/wp-json/wp/v2/posts?search=%DA%86%D8%A7%D9%86%D8%AF)
- [Radio Pakistan news list](https://www.radio.gov.pk/newslist/1)
- [Radio Pakistan: Dhu al-Qa'dah moon sighted, 18 Apr 2026](https://www.radio.gov.pk/18-04-2026/moon-of-ziqaad-sighted-in-pakistan)
- [PMD visibility PDF, Jumada al-Akhirah 1447](https://cdpc.pmd.gov.pk/JAMADI_US_SANI_1447_AH.pdf)

Month starts (a selection; each month's full list is in `month-starts-and-feeds.md`):

- [Dunya: Jumada al-Akhirah 1447 moon not sighted](https://dunyanews.tv/en/Pakistan/919332-central-ruetehilal-committee-announces-jamadi-althani-moon-not-sigh)
- [ProPakistani: Rajab moon sighted, 21 Dec 2025](https://propakistani.pk/2025/12/21/rajab-moon-sighted-in-pakistan/)
- [The News: Sha'ban moon not sighted, month begins 21 Jan](https://www.thenews.pk/story/1393917-shaban-moon-not-sighted-holy-month-to-begin-on-jan-21)
- [Dawn: Ramadan 1447](https://www.dawn.com/news/1974092)
- [ARY: Eid al-Fitr on Saturday 21 Mar, Shawwal moon not sighted](https://arynews.tv/eid-ul-fitr-to-be-celebrated-on-saturday-march-21-as-shawwal-moon-not-sighted)
- [The News: private committee says Eid tomorrow](https://www.thenews.pk/print/1405570-private-moon-sighting-committee-says-eid-tomorrow)
- [Daily Pakistan: Zil Qadah moon sighted, 18 Apr 2026](https://en.dailypakistan.com.pk/18-Apr-2026/zil-qadah-moon-sighted-across-pakistan)
- [Business Recorder: Zil Hajj moon sighted, Eid al-Adha 27 May](https://www.brecorder.com/news/40421518/zilhajj-moon-sighted-in-pakistan-eidul-adha-2026-on-may-27)
- [Tribune: Muharram moon not sighted, Ashura 26 Jun](https://tribune.com.pk/story/2613375/muharram-moon-not-sighted-ashura-on-june-26)
- [Minute Mirror: 1 Safar 1448 on Thursday 16 Jul](https://minutemirror.com.pk/1st-safar-1448-ah-to-be-observed-on-thursday-july-16-591799/)
- [The News: Rabi al-Awwal moon not sighted, Milad on the 26th](https://www.thenews.pk/print/1431952-rabi-ul-awal-moon-not-sighted-eid-miladun-nabi-saw-on-26th)
- [The Nation: Rabi al-Thani begins 14 Sep](https://www.nation.com.pk/13-Sep-2026/moon-sighted-rabi-ul-sani-begin-tomorrow)
- [Express Urdu: Jumada al-Ula moon sighted, 12 Oct 2026](https://www.express.pk/story/2837774/jamadi-ul-awal-moon-sighted-in-pakistan-2837774)
- [Express Urdu: Jumada al-Akhirah moon not sighted, 10 Nov 2026](https://www.express.pk/story/2843467/jamadusani-moon-not-sighted-ruet-hilal-committee-announce-2843467)
- [24 News HD: Jumada al-Akhirah, 10 Nov 2026](https://www.24newshd.tv/10-Nov-2026/jumada-ul-sani-moon-sighted-pakistan)
- [Business Recorder: first Jumada al-Akhirah tomorrow](https://www.brecorder.com/news/40448338/first-jamadi-ul-sani-tomorrow)

Feeds:

- [Express Urdu RSS](https://www.express.pk/feed/)
- [Daily Pakistan English search RSS](https://en.dailypakistan.com.pk/?s=moon+sighted&feed=rss2)
- [24 News HD Pakistan RSS](https://www.24newshd.tv/rss/pakistan)
- [Daily Jang national RSS](https://jang.com.pk/rss/1/1)
- [Dawn home RSS](https://www.dawn.com/feeds/home)
- [Google News RSS: Ruet-e-Hilal committee Pakistan](https://news.google.com/rss/search?q=Ruet-e-Hilal+committee+Pakistan&hl=en-PK&gl=PK&ceid=PK:en)

Existing projects and calendars:

- [pakistan-hijri/hijri-api](https://github.com/pakistan-hijri/hijri-api) and its [overrides.json](https://pakistan-hijri.github.io/hijri-api/hijri/overrides.json)
- [AlAdhan Islamic calendar API](https://aladhan.com/islamic-calendar-api)
- [UsmanGhias/pakistan-holidays](https://github.com/UsmanGhias/pakistan-holidays)
- [hijrinow.net Pakistan, Rabi al-Thani 1448](https://www.hijrinow.net/en/hijri-calendar/pakistan/1448/rabi-al-thani)

Hosting:

- [GitHub Docs: the `schedule` event (delays, 60-day disable, default branch only)](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)

## 10. Update, 15 Nov 2026: the app reads Daily Jang, then pakistan-hijri

The owner chose a simpler design than section 8: the app itself confirms the month start, with no feed of
our own. Settings › Hijri date › **Confirm online** (on by default):

1. **Daily Jang first.** jang.com.pk's page header prints that day's Pakistani Hijri date as text, typed by
   hand each morning: `اتوار 4؍ جمادی الثانی 1448ھ 15؍ نومبر 2026ء`. Out of about 50 Pakistani news sites
   tried, it is the only one with the Hijri date in plain HTML (The News and Tribune have it only in page
   images; most sites show none or block scripts). robots.txt allows all; plain curl works. Wayback snapshots
   show the header was right on the mornings after the Muharram, Rabi al-Awwal, Rabi al-Thani and Jumada
   al-Ula 1448 decisions, switching between about 04:00 and 14:00 PKT. A reading of day N on date D gives the
   month's first day as D − (N − 1); "30" also proves the next month starts tomorrow.
2. **pakistan-hijri `overrides.json` as the backup** when Jang can't be read, is more than three days old,
   or fails the checks. A separate review found it accurate but run by one maintainer with no review, a
   watcher that has never worked on its own, and 15 to 18 hours of delay, so it is not the first choice.
3. **Neither:** the date says "expected" as before, and the user can still confirm it by hand.

Every online start must not be in the future (tomorrow allowed), must be within three days of the
calculated calendar, must leave its neighbouring months 29 or 30 days long, and never moves a bundled
announcement. An online start replaces one confirmed by hand. The app checks at start, when it comes back
to the foreground and every 30 minutes while open, but only while today's or tomorrow's month is expected
or only hand-confirmed, and at most every two hours (30 minutes after a failure).

Jang and The News are both Jang Group, so this is one publisher, not two. Not yet done: a background check
while the app is closed (widgets and the watch learn a new month only after the app has been opened and run a check), and the
same-night news watcher from section 5.

Code: `app/lib/core/engine/hijri_online.dart` (parsers and checks), `app/lib/data/hijri_online_service.dart`,
`app/lib/features/settings/hijri_online_controller.dart`, tests in
`app/test/core/engine/hijri_online_test.dart`.
