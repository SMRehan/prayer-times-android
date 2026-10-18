# Making marking a prayer feel rewarding

Question from the owner: how can marking a prayer give more of a "dopamine hit", so people pray more?

Short answer: make the moment of marking feel good and immediate, reward consistency rather than
perfection, make jamaat the visible top tier, and keep everything private. Avoid points, leaderboards
and guilt. The habit research supports forgiving streaks, and Islamic ethics (sincerity, avoiding
showing off) points the same way.

## What the evidence says

- **Habits take about two months, and one miss doesn't break them.** Lally and colleagues (UCL) tracked
  96 people forming a daily habit: automaticity plateaued after 66 days on average (range 18 to 254).
  Missing a single day did not measurably harm habit formation; repeated misses did. So a streak that
  resets to zero after one miss punishes the wrong thing.
- **Streaks work, but the design details matter.** Duolingo's published experiments: separating the daily
  goal from the streak raised day-14 retention 3.3%; a streak wager raised day-7 retention 14%;
  showing the streak more prominently raised daily users 3%. Duolingo also added ways to keep a streak
  through planned breaks. Third-party figures for "streak freeze" effects are not verifiable.
- **Streaks can backfire.** Studies of run-streakers found strong habit formation but also people
  pushing through injury, and stress and lost motivation after a long streak broke. Users can come to
  care about the number more than the activity.
- **Gamification helps on average but varies a lot.** Reviews find positive effects in most studies,
  strongest when the game elements support the person's own goals (autonomy, competence, relatedness in
  Self-Determination Theory) rather than replace them.
- **No study measures whether prayer trackers change how often people pray.** Everything below is
  inference from general habit research plus the religious constraints.

## What existing prayer trackers do

| App | Mechanic | Note |
| --- | --- | --- |
| Prayer Streak | Points per prayer, current and longest streak | Points turn worship into a score |
| Mizan | Streak only counts when all five are on time; a missed prayer means a small sadaqah | Strict; social streaks |
| Salah Tracker | Streaks, plus an "exempt" mark so menstruation doesn't break them | The exempt idea is essential |
| Niyyah | Private streak, no comparison | Closest to our values |
| Just Pray | Locks distracting apps until you pray | Heavy-handed; not for us |
| Prayer Streaks | Shareable streaks with friends | Risk of riya' |

## Religious constraints

- **Sincerity (ikhlas) over display (riya').** Classical scholars (al-Muhasibi, al-Ghazali) treat doing
  worship to be seen as a serious fault. So: private by default, nothing public, no leaderboards, no
  "share your streak" posters.
- **Consistency is the Sunnah's own metric.** "The most beloved deeds to Allah are the most consistent,
  even if small" (Bukhari 6464). Rewarding consistency fits; rewarding volume or competition doesn't.
- **Self-accounting (muhasaba)** is a recognised practice. An honest weekly review fits it better than
  badges.
- **Excused days.** Women don't pray during menstruation and postnatal bleeding; travellers shorten and
  combine. These must never count as misses or break anything.
- **No points, coins or prizes for worship.** Prayer is not a game currency.

## Proposals for the app

Ranked by expected effect for the effort.

1. **The mark moment.** One tap marks it; the glyph fills in 200 ms (`cubic-bezier(0.23, 1, 0.32, 1)`)
   with a light haptic tick on the same frame. Under reduced motion it cross-fades with no scale. Jamaat gets the masjid glyph and a slightly stronger haptic. Under the button, one line
   for two seconds (150 ms in, 200 ms out): "Asr with jamaat. 27 times the reward" (Bukhari 645), or for on time a rotating short
   hadith about that prayer. Variable but meaningful content, not confetti.
2. **Today's five.** A row of five small marks in the Today header that fills through the day. Completing
   all five gives a once-a-day quiet moment: the row turns green and says "All five today". Nothing
   flashier.
3. **Consistency, not a fragile streak.** Show "days with all five" over the last 7 and 30 days
   ("6 of the last 7"), and a gentle chain that a made-up prayer repairs. A single miss never shows a
   zero. Optional weekly goal the user picks: "all five on time on 5 days this week".
4. **Jamaat as the top tier.** Weekly count of prayers with jamaat and the Fajr-in-jamaat run, because
   Fajr and Isha in jamaat are singled out in hadith. This also supports the jamaat-first character of
   the app.
5. **Milestones at meaningful numbers.** 7 days, 40 days (a span used often in the tradition), 100 days
   of all five; shown once, privately, with a du'a rather than a badge.
6. **Friday review (muhasaba).** After Jumu'ah, one card: this week's five-by-seven grid, what improved,
   and one suggestion ("Fajr was late 3 times; want the Fajr alarm 10 min earlier?"). Dismissable.
7. **Excused days and travel.** A one-tap "excused" mode that pauses counting without a trace, and a
   travel mode that marks shortened prayers correctly.
8. **Ending-soon nudge instead of guilt.** The 30-minute ending reminder already exists; its copy stays
   factual ("Asr ends in 30 min"), never shaming. No "you broke your streak" messages.
9. **Watch and widget marking.** One tap from the watch or widget with the same haptic, because the
   moment right after praying is when people are least likely to open an app.
10. **Optional family circle, later.** Two or three people who opt in see only "all five today: yes" for
    each other, for mutual encouragement. Off by default, never public.

## Not doing

Points, coins, levels, leaderboards, public sharing, sounds on every mark, paywalled features, app
locking, and penalties.

## Sources

- [BPS Research Digest: how long it takes to form a habit (Lally et al.)](https://bps.org.uk/research-digest/how-form-habit)
- [Spring.org.uk: 66 days is a rough average](https://www.spring.org.uk/2023/01/form-a-habit.php)
- [Duolingo: how streaks keep learners committed](https://making.duolingo.com/how-streaks-keep-duolingo-learners-committed-to-their-language-goals)
- [Duolingo blog: improving the streak](https://blog.duolingo.com/improving-the-streak)
- [Lenny's Newsletter: behind the product, Duolingo streaks](https://lennysnewsletter.com/p/behind-the-product-duolingo-streaks)
- [Qualitative study of run streaking and habit formation (PMC)](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11494719/)
- [The dark side of streaking (medRxiv preprint)](https://www.medrxiv.org/content/10.1101/2024.12.26.24319676.full.pdf)
- [Islamic lifestyle applications and spiritual needs (Taylor & Francis, 2025)](https://www.tandfonline.com/doi/full/10.1080/10447318.2025.2595545)
- [IslamOnline: purity of intentions](https://islamonline.net/en/purity-of-intentions-2/)
- [Suhuf: riya' and social media (2024)](https://doaj.org/article/010beb4af5eb4b45a7696d2bda6b2017)
- App listings: [Prayer Streak](https://play.google.com/store/apps/details?id=com.prayerstreak.app),
  [Mizan](https://play.google.com/store/apps/details?id=com.mycompany.mizan&hl=en_US),
  [Salah Tracker](https://play.google.com/store/apps/details?id=com.salahtracker.app&hl=en_US),
  [Just Pray](https://apps.apple.com/us/app/just-pray-muslim-prayer-habit/id6747154163),
  [Niyyah](https://mwm.ai/apps/niyyah-salah-tracker/6781700285),
  [Prayer Streaks](https://mwm.ai/apps/prayer-streaks/6759468443)
