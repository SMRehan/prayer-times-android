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
