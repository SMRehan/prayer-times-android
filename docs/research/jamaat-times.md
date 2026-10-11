# How masjids set jamaat (iqamah) times

Goal: a jamaat rule model flexible enough for real masjids, not just "15 minutes after the start,
rounded to 5".

## What masjids actually do

| Pattern | Example | Seen in |
| --- | --- | --- |
| Fixed clock time, changed by hand now and then | Dhuhr 1:30 PM all year | UK timetables (Salford University, Manchester mosques) |
| Fixed time by season or clock change | Isha 7:00 PM weekdays and 6:00 PM weekends around the clock change | Central Mosque Rochdale |
| Fixed from a date | "From Friday 20 Dec, Isha at 6:30 PM daily" | Lincoln Central Mosque |
| Minutes after the adhan / start | Maghrib 5–10 min after sunset; Asr 15 min after | Common everywhere; WordPress Muslim Prayer Times plugin |
| Minutes before sunrise (Fajr) | Hanafi masjids pray Fajr in *isfar*, about 30–40 min before sunrise; more people attend then | islamqa (Albalagh, AskImam) |
| Different on weekdays and weekends | Isha earlier on Sat and Sun | Rochdale |
| One-off override | "Isha revised to 9:20 PM from Tue 1 Sep, back to 9:00 on 7 Sep" | Reading Mosque |
| Ramadan schedule | Isha + taraweeh fixed per half of Ramadan; first 10 nights differ | East London Mosque, Masjid Tawheed, ISGH Houston |
| Jumu'ah with several jamaats | Up to three times, each with its own label (khutbah, first, second) | WordPress plugin; many UK and US masjids |
| Published monthly timetable | Printed or PDF timetable with start and jamaat for each day | Most masjids; Mawaqit shows the imam's own times |

What this means: a single offset rule is right for some prayers (Maghrib, Asr) and wrong for others
(Dhuhr and Isha are usually fixed clock times; Fajr is often anchored to sunrise, not the start).

## The rule model

Each prayer has **one base rule**, optional **limits**, optional **rounding**, and a list of
**exceptions** that win over the base rule.

**Base rule** (one of):

1. **Fixed time**: e.g. 1:30 PM.
2. **After the start**: start + N min (0–90).
3. **Before the end**: N min before sunrise (Fajr) or before the next prayer starts.
4. **Weekly**: one time per week, taken from the latest start that week + N min, so the time only moves
   once a week (common for printed weekly boards).
5. **From the masjid's timetable**: imported CSV or a linked masjid.

**Rounding** (for rules 2–4): none; to the nearest 5, 10 or 15 min; always up; or always down.

**Limits** (any rule): not earlier than HH:MM; not later than HH:MM; never less than N min after the
start (protects the adhan and sunnah; fixes the "jamaat 1 min after start" edge case).

**Exceptions**, in priority order:

1. One day: "Today Isha is at 8:15 PM".
2. Date range: "From 20 Dec to 28 Feb, Isha 6:30 PM".
3. Ramadan: separate rule per prayer, optional split by first/second half or last ten nights.
4. Days of the week: e.g. Sat and Sun differ.
5. Clock change: the rule switches on the DST change date.

**Jumu'ah**: khutbah time + up to three jamaats, each labelled; auto-silent covers khutbah through the
last jamaat the user picks.

**Preview**: every rule edit shows the next 14 days of computed times, so the user sees when the time
jumps (rounding, weekly change, DST).

## Sources

- [WordPress plugin "Muslim Prayer Times": iqama rules](https://wordpress.org/plugins/muslim-prayer-times/)
- [Mawaqit app listing: iqamah times set by the imam](https://apps.apple.com/us/app/-/id1460522683)
- [Mawaqit Home Assistant integration (iqama sensors)](https://github.com/mawaqit/home-assistant)
- [islamic.app API: masjid iqama calendar feed](https://docs.islamic.app/api-reference/masajid.md)
- [Lincoln Central Mosque timetable, Dec 2024](https://www.lincolncentralmosque.org.uk/wp-content/uploads/2023/12/12-December-2024.pdf)
- [Central Mosque Rochdale notice](https://centralmosquerochdale.com/wp-content/uploads/2023/10/4-Rabi-Ul-Aakhir-1445.pdf)
- [Reading Mosque, Isha notices](https://www.readingmosque.com/tags/isha)
- [University of Salford prayer timetable](https://www.salford.ac.uk/askus/faith/muslim-prayer-timetable)
- [Manchester prayer times guide](https://acolyteliving.com/post/manchester-uk-prayer-times)
- [Albalagh: Fajr and Isha salat timings (Hanafi)](https://islamqa.org/hanafi/albalagh/22281/fajr-and-isha-salat-timings/)
- [AskImam: Fajr 30–40 min before sunrise](https://islamqa.org/hanafi/askimam/82560/is-it-better-to-pray-fajr-on-time-or-later-i-e-30-40-mins-before-sunrise-2/)
- [Dar al-Ifta Jordan: best time for Fajr](https://islamqa.org/shafii/darul-iftaa-jordan/227695/the-best-time-to-offer-fajr-prayer/)
- [East London Mosque news](https://www.eastlondonmosque.org.uk/news/25)
- [Masjid Tawheed: Jumu'ah and taraweeh time changes](https://masjidplus.com/snl/masjid-al-tawheed/updates-from-masjid-tawheed-9yo34gflwhl)
- [ISGH Houston Isha and taraweeh timings 2024 (PDF)](https://isgh.org/wp-content/uploads/2024/04/Isha-Taraweeh-Timings-2024updated-040224.pdf)
- [Lewisham Islamic Centre, Ramadan 2023](https://lewishamislamiccentre.com/2023/03/21/ramadan-kareem-2023-1444/)
