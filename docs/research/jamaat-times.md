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

## Regional practice

The table above is mostly UK and US masjids. Elsewhere a national authority often sets one gap after the
adhan per prayer, which is the "after the start" rule with a per-prayer N.

| Region | Who sets it | Gap after the adhan (minutes) | Confidence |
| --- | --- | --- | --- |
| Saudi Arabia | Ministry of Islamic Affairs circulars | 20–30 usual (2018); COVID: 10, Fajr 20 (2021); Ramadan 1446: Fajr and Isha 15; Hajj, Makkah only: Fajr 15, Dhuhr/Asr/Isha 10, Maghrib 5 | Medium, no current year-round circular found |
| Qatar | Awqaf | 10 for all (2020); Fajr and Asr 20 from 16 Sep 2020; Friday 20 between the two adhans | Medium, 2020 |
| Kuwait | Awqaf | Shortened for Dhuhr and Asr in Apr 2025 to save electricity, no figure | Low |
| UAE | Federal Awqaf | 5, Fajr 10 (2020 pandemic rule) | Low |
| Maldives | Islamic Ministry, nationwide (Jun 2025) | Fajr 15, Dhuhr 12, Asr 12, Maghrib 8, Isha 10 | High |
| Egypt | Awqaf | 10, Maghrib 5 (Mar 2020, COVID) | Low on whether still in force |
| Turkey | Each mosque or müftülük | No national figure; short (two to four rak'ahs, three verses for Maghrib); 2018 Istanbul: Fajr 30 after the ezan | Low |
| Malaysia | Each mosque's digital iqamah clock | No fixed figure ("according to need", short for Maghrib); 10 in one fatwa example; calling iqamah before the clock is makruh | Medium |
| Indonesia | Each mosque | No Kemenag rule; the quoted 10 and 5 are loudspeaker limits *before* the adhan | Medium |
| Pakistan and India | Masjid committees: fixed clock times changed by season | Islamabad and Rawalpindi started a government adhan and jamaat timetable on 1 Jan 2026 | Low, no timetable found |
| Shia mosques | Imam | At or near the start; most pray Dhuhr with Asr and Maghrib with Isha together | Medium, nothing Iran-specific |

What this adds to the model: a **combined** rule (Asr N min after Dhuhr's jamaat, Isha N min after
Maghrib's), valid before the later prayer's own start only where the two times overlap (Ja'fari). The
Raycast extension shipped this as `dhuhr+N` / `maghrib+N`; with the Ja'fari school the later prayer's time
starts at its jamaat, elsewhere a combined jamaat before the start is dropped. Ramadan offsets (Saudi Fajr
and Isha 15) are covered by the Ramadan exception below.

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
6. **Combined** (Asr, Isha): N min after Dhuhr's / Maghrib's jamaat (Shia mosques; see Regional practice).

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
- [Gulf News: Saudi Ramadan Fajr/Isha gap](https://gulfnews.com/world/gulf/saudi/saudi-arabia-orders-reduction-of-adhan-iqama-gap-to-10-minutes-for-fajr-and-isha-prayers-in-ramadan-1.94712564)
- [Gulf News: Shura 5-minute proposal, 2018](https://gulfnews.com/world/gulf/saudi/proposal-of-five-minutes-between-adhan-and-iqama-approved-1.2024331)
- [Okaz: 10 min, Fajr 20 (2021)](https://www.okaz.com.sa/ampArticle/2057022)
- [Okaz: Hajj gaps](https://www.okaz.com.sa/news/local/2199104)
- [Qatar Tribune: Fajr and Asr 20 min](https://www.qatar-tribune.com/article/160/TopNews/Waiting-time-between-adhan-and-iqama-increased-to-20-minutes-in-Qatar-Awqaf)
- [Gulf Times: Qatar 10 min](https://gulf-times.com/story/691936/awqaf-increases-waiting-time-after-adhan-to-10-minutes)
- [Gulf News: Kuwait shortens the gap](https://gulfnews.com/world/gulf/kuwait/kuwait-orders-shorter-prayer-time-and-mosque-restrictions-to-cut-electricity-use-1.500099132)
- [Gulf News: UAE call to prayer changes, 2020](https://gulfnews.com/uae/listen-call-to-prayer-changes-in-uae-due-to-coronavirus-1.70443976)
- [Edition.mv: Maldives standard gaps](https://edition.mv/news/42111)
- [Egypt Independent: Awqaf 10/5 min](https://www.egyptindependent.com/?p=2658943)
- [Haber7: Istanbul Fajr change, 2018](https://www.haber7.com/guncel/haber/2762132-dikkat-istanbulda-ezan-ve-namaz-saati-degisti)
- [Sorularla İslamiyet: ezan and kamet](https://sorularlaislamiyet.com/ezan-ve-kamet-hakkinda-bilgi-verir-misiniz)
- [Mufti WP: no fixed gap between adhan and iqamah](https://muftiwp.gov.my/en/artikel/al-kafi-li-al-fatawi/4640-al-kafi-1755-is-there-a-specific-period-of-time-between-adhan-and-iqamah)
- [Mufti WP: iqamah and the digital clock](https://muftiwp.gov.my/en/artikel/al-kafi-li-al-fatawi/4446-al-kafi-1702-the-ruling-of-calling-the-iqamah-without-following-the-mosque-s-digital-clock)
- [Detik: gap between adzan and iqamah](https://www.detik.com/hikmah/khazanah/d-7456507/berapa-jarak-waktu-antara-adzan-dan-iqamah-ini-penjelasannya)
- [NU Online: Kemenag loudspeaker limits](https://nu.or.id/nasional/se-menag-pengeras-suara-luar-sebelum-subuh-maksimal-10-menit-o8Lkr)
- [Pakistan Observer: Islamabad uniform timings from 2026](https://pakobserver.net/uniform-adhan-azan-prayer-timings-due-to-start-in-islamabad-from-jan-1-2026/)
- [Al-Islam.org: combining prayers](https://al-islam.org/ask/topics/9150/questions-about-Combining-Prayers)
