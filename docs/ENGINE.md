# The Sitara engine: complete guide

This document explains the engine that turns a person's birth details into their daily reading.
It is written so that a developer, a product lead or a new CEO can understand every part of it
without asking anyone. No astrology knowledge is assumed: section 2 explains every term.

Last updated: 4 Dec 2026. Code: `engine/` in this repo, on branch `engine-v1` until it is merged.

Contents

1. What the engine is, in one page
2. The astrology, explained for someone who has never studied it
3. Why we built our own instead of buying an API
4. How it is built: modules, files and data flow
5. Step 1, the birth chart (NatalChart)
6. Step 2, the day facts (DailyContext)
7. Birth times and time zones: the hard part
8. Unknown or approximate birth time
9. How we know it is correct: validation
10. Every convention we chose, and why
11. Steps 3 to 5: rules, writer and server (status and design)
12. Running, testing and changing the engine
13. Costs
14. Known limits and open items
15. Where decisions are recorded
16. Reusing the engine in another app

---

## 1. What the engine is, in one page

Sitara tells people how their day will go. Underneath, it uses Vedic astrology. On top, every
word the user reads is plain English with no jargon. The engine is everything between the two:

```
Birth details (date, time, place)          Where the person is today (city)
            |                                          |
            v                                          v
   Step 1: Birth chart  (once, at signup)    Step 2: Day facts  (once per person per day)
   where the Sun, Moon and planets were      sunrise, the Moon's position, hourly rulers,
   at the moment of birth                    windows to avoid, the person's daily star
            \                                          /
             \________________   _____________________/
                              v v
              Step 3: Rules  (scores the day, picks the best hour, chooses what to say)
                              |
                              v
              Step 4: Writer  (an AI model writes the words, a validator checks every fact)
                              |
                              v
              The reading the app shows (headline, best hour, areas of life, one small thing)
```

Steps 1 and 2 are pure astronomy and arithmetic: given the same inputs they always give the same
outputs, and we can check them against the industry reference. Step 3 is our product judgement
written as code (also deterministic). Step 4 is the only part that uses an AI model, and it is not
allowed to choose any fact, time or small thing; it only phrases what step 3 decided.

Status on 4 Dec 2026:

| Step | What | State |
| --- | --- | --- |
| 1 | Birth chart, dasha periods, birth time to UTC | Built. Matches Swiss Ephemeris on all 53 test charts |
| 2 | Day facts for the person's current city | Built. Matches all 35 reference days |
| 3 | Rules: day score, best hour, areas, theme, plus a template writer | Built and backtested. Template copy revised 4 Dec 2026 (round 2 lines, rotating variants) |
| 4 | AI writer: prompt, validator, retry and template fallback | Built. Model: Claude Sonnet 5.5 (D82), after winning both blind tests (24 and 27 of 35 days) |
| 5 | Supabase tables and server functions | Deployed 4 Dec 2026 (D83). Deploy steps in section 11 |

The app does not use the engine yet. It still reads mock files in `mocks/`. The engine produces
exactly the same data shapes as those mocks, so switching over needs no change to the screens.

---

## 2. The astrology, explained for someone who has never studied it

You do not need to believe in astrology to work on this engine. You only need to know what is
being calculated. All of it is real astronomy (where things are in the sky) plus traditional
lookup tables (what each position is said to mean).

**The zodiac.** Imagine the path the Sun appears to take across the sky over a year. Split that
circle (360 degrees) into 12 equal slices of 30 degrees. Each slice is a **sign**: Aries, Taurus,
Gemini, Cancer, Leo, Virgo, Libra, Scorpio, Sagittarius, Capricorn, Aquarius, Pisces. A planet's
position is given as a **longitude**, a number from 0 to 360 along this circle. Longitude 45 is 15
degrees into Taurus.

**Sidereal versus tropical.** There are two ways to decide where 0 degrees is. Western astrology
(tropical) starts the circle where the Sun is on the March equinox. Vedic astrology (sidereal)
starts it against the fixed stars. Because the Earth wobbles slowly on its axis, the two starting
points drift apart by about 1 degree every 72 years. Today they are about 24 degrees apart. That
gap is called the **ayanamsa**. There are several published formulas for it; India's government
calendar uses **Lahiri**, and so do we. This is why someone's Western "Sun sign" is often one sign
later than their Vedic sign. The app labels the two clearly: "Sun sign" means Western, "Moon sign"
means Vedic.

**Planets.** Vedic astrology uses nine bodies, called grahas: Sun, Moon, Mars, Mercury, Jupiter,
Venus, Saturn, and two points called **Rahu** and **Ketu**. Rahu and Ketu are not physical objects.
They are the two points where the Moon's orbit crosses the Sun's path (the lunar nodes), always
exactly opposite each other. They are where eclipses happen.

**Retrograde.** Seen from Earth, planets sometimes appear to move backwards for a while because of
how orbits line up. That is "retrograde". Rahu and Ketu, as we calculate them, always move
backwards.

**Nakshatras.** A finer split of the same circle into 27 equal slices of 13 degrees 20 minutes
each, named Ashwini, Bharani and so on up to Revati. The Moon moves through about one nakshatra a
day, so it is the main clock of Vedic daily astrology. Each nakshatra is split again into 4
**padas** (quarters).

**Moon sign.** The sign the Moon was in at birth. Vedic astrology treats it as the most personal
point in the chart, so Sitara leads with it (decisions D27 and D28). The Moon moves about 13
degrees a day, so it changes sign every two and a half days. On about 44 percent of all birthdays
it changes sign at some point during the day, which is why the birth time matters.

**Lagna (ascendant).** The sign rising on the eastern horizon at the moment and place of birth.
The whole sky turns once a day, so the lagna changes roughly every two hours. Without an accurate
birth time there is no lagna.

**Houses.** Twelve areas of life (self, money, siblings, home, children, health, partners and so
on). We use **whole-sign houses**: the lagna's sign is the 1st house, the next sign is the 2nd, and
so on. Each planet's house is simply how many signs after the lagna it sits.

**Dasha (Vimshottari).** A timeline that splits a 120-year life into periods ruled by the nine
planets, in a fixed order: Ketu 7 years, Venus 20, Sun 6, Moon 10, Mars 7, Rahu 18, Jupiter 16,
Saturn 19, Mercury 17. Where you start depends on the nakshatra the Moon was in at birth, and how
far through it the Moon was. Each big period (**maha dasha**) splits into nine sub-periods (**antar
dashas**) in the same order. The "current dasha" colours the background mood of years at a time.
Because it depends on the Moon's exact position, it needs a fairly accurate birth time.

**Transits.** Where the planets are today (as opposed to at birth).

**Tara (the daily star).** Count the nakshatras from the person's birth Moon nakshatra to today's
Moon nakshatra, and take the remainder after dividing by 9. That gives one of nine "taras" with
traditional meanings (for example 2 is plenty, 7 is low energy, 9 is very supportive). This is one
of the strongest personal daily signals.

**Chandra (Moon from Moon).** Which house today's Moon is in, counted from the birth Moon's sign.
The 11th is the best (gains, wishes), the 8th the hardest (low energy). The other main daily
signal.

**Sunrise and the Vedic day.** The Vedic day runs from sunrise to the next sunrise, not midnight to
midnight. Sunrise is calculated for the person's current city.

**Hora.** The time from sunrise to sunset is split into 12 equal parts, and sunset to the next
sunrise into another 12. Each part (a hora, about an hour) is ruled by a planet, in a fixed cycle
called the Chaldean order (Saturn, Jupiter, Mars, Sun, Venus, Mercury, Moon). The first hora of the
day is ruled by the planet of the weekday (Sunday Sun, Monday Moon and so on). We use horas to
pick the person's best hour and to say what it suits (Mercury: talking and writing; Venus: people
you care about).

**Rahu Kaal, Yamaganda, Gulika.** Three windows of about 90 minutes each in daytime, considered
poor for starting new things. Daytime is split into 8 equal parts and a fixed table says which
part each window takes on each weekday. Sitara never schedules a best hour inside them.

**Abhijit.** A short window around local midday considered auspicious (the 8th of 15 equal parts
of daytime).

**Choghadiya.** Daytime and night are each split into 8 parts labelled good, neutral or bad
(Amrit, Shubh, Labh, Char, Udveg, Kaal, Rog). Popular in western India. Used as a small bonus when
choosing the best hour.

**Panchang.** The traditional Hindu almanac entry for a day: **vara** (weekday lord), **tithi**
(lunar day, one of 30, from the angle between Sun and Moon), **paksha** (waxing or waning half),
**yoga** (one of 27, from the sum of Sun and Moon longitudes) and **karana** (half a tithi). We
compute all of them; the rules use tithi lightly.

**One small thing** (5 Dec 2026, replaced the old "remedies"; the word "remedy" is no longer used
anywhere the user reads). One small, free action a day linked to a planet in today's sky: an action
("Sip a glass of water slowly"), a colour to wear, a small kindness, or rarely a mantra. 90 items,
10 per planet, in `content.ts` (`SMALL_THINGS`), drafted with Grok and edited by Hitesh. Sitara never
recommends gemstones or anything paid (D25). Standing safety rule (Hitesh): nothing involving
unfamiliar places, strangers, physical strain, or food or health claims, and wording a first-time
reader cannot misread ("on paper or your phone", "at an easy pace"). The app shows it under "One
small thing" with "Suits today's <Planet>", the planet a tappable explainer.
**Dumb-proof review, 9 Dec 2026.** Hitesh got "Name how you feel right now in one word." and could
not tell whether to say it, write it or whisper it. The whole bank was then reviewed (Claude, then a
second opinion from Claude Fable) and Hitesh approved the result: 26 small-thing texts, 6 "why" lines
and 15 good-hour lines reworded or tagged daytime only. Ids did not change, so the 14-day no-repeat
history stays valid, and readings already written keep their old wording. Every line, its reason and
who found it: `docs/review/small-things-2026-12-09.md`. Tests now ban "wherever", "don't know well"
and "today" in any-hour small things, and require daytime tags on good-hour lines about errands,
shopping or new people.

---

## 3. Why we built our own instead of buying an API

The original plan (D6, now replaced) was to buy calculations from an astrology API such as
DivineAPI (about $19 a month). On 2 Dec 2026 Hitesh decided **D61: our own engine, no API**.

Reasons:

1. **Accuracy we can prove.** We built a 53-chart test set with the Swiss Ephemeris (the reference
   every serious astrology program uses). Our engine matches it to within 3 arcseconds on the Moon.
   An arcsecond is 1/3600 of a degree; a nakshatra is 48,000 arcseconds wide. Vendors, by contrast,
   do not publish which conventions they use, and our vendor simulation showed small convention
   differences (ayanamsa, node type, dasha year length) can shift a dasha date by weeks.
2. **Cost.** The library is free (MIT licence). There is no per-call charge, ever.
3. **Privacy.** Birth data is personal data under India's DPDP Act. With our own engine it never
   goes to a third party.
4. **No licence trap.** The Swiss Ephemeris itself is AGPL (which would force us to open-source the
   server) or CHF 700 for a commercial licence (D7). astronomy-engine has neither problem.
5. **Control.** Sunrise rules, polar cities, historical Indian time zones and unknown birth times
   all need special handling that APIs do poorly or not at all.

The library is **astronomy-engine** version 2.1.19 by Don Cross
(https://github.com/cosinekitty/astronomy). It computes where the Sun, Moon and planets are, as
seen from Earth, with accuracy around 1 arcminute or better, and has no dependencies. We add the
Vedic layer (ayanamsa, nakshatras, dashas, horas) ourselves.

---

## 4. How it is built: modules, files and data flow

Language: **TypeScript**. The same files run in two places without any build step:

- **Node.js 22 or later** on a laptop, for tests. Node 22 can run `.ts` files directly.
- **Supabase Edge Functions** (which run on Deno) in production. `engine/deno.json` tells Deno
  where to fetch astronomy-engine.

```
engine/
  package.json        npm metadata and pinned dependencies: astronomy-engine 2.1.19 (calculations), @anthropic-ai/sdk 1.17.0 and zod 4.6.7 (AI writer only); "npm test"
  deno.json           the same dependency for Supabase Edge Functions
  README.md           short status and how to run
  src/
    constants.ts      names and fixed tables: signs, nakshatras, dasha order and years, weekday lords
    astro.ts          sidereal planet positions, lagna, retrograde, ayanamsa
    time.ts           local clock time to UTC, with historical Indian time overrides
    natal.ts          step 1: the birth chart and dasha table (NatalChart)
    daily.ts          step 2: the day facts for a city (DailyContext)
    rules.ts          step 3: scores the day and makes every decision (DayBrief). Sitara specific
    pair.ts           two people's day side by side: parts easy for both and the shared hour (reusable)
    content.ts        Sitara's "one small thing" bank and plain-English meanings (product copy)
    smallthing.ts     picks the day's small thing: 14-day no-repeat, mantra rules, daylight-only items
    wishlines.ts      the good wish line bank: story, person, open and starter lines (product copy, docs/good-wish.md)
    wish.ts           the good wish block: today's suggestable Jupiter hours and lines, no repeats per person
    reading.ts        template writer: DayBrief to the reading JSON the app shows. Sitara specific
  test/
    natal.test.ts     53-chart comparison with Swiss Ephemeris
    daily.test.ts     35-day comparison with Swiss-generated day files
    reading.test.ts   35 readings compared with the approved mock readings, field by field
    rules.test.ts     good hour lines: time-of-day tags and no repeat within 7 days
    wish.test.ts      good wish: bank copy rules, Jupiter hours, Thursdays, no repeats, events whitelist
    writer.test.ts    AI writer without network: validator, retry and template fallback
    server.test.ts    step 5 helpers: local time slots, 7-day memory across stored days, batch ids and checks, added people and the shared hour
    pipeline.test.ts  end to end for a week: exact time, unknown time, polar night
    fixtures/         baseline.json (Swiss results), mocks/ (reference days), readings/ (approved readings)
    writer/           step 4: AI writer. brief.ts (facts and draft), prompt.ts, validate.ts, writer.ts. Sitara specific
    server/alerts.ts  step 5 health checks: which problems deserve an alert email (pure, tested)
    server/day.ts     step 5 helpers with no Supabase code: makeNatal, makeReading (one person, one date, with memory), personDays and pairDay (people added by hand), nightly time slots, batch ids, prices
  scripts/
    blindtest.ts      writes 35 days with Haiku and Sonnet for a blind comparison (needs an API key)
    make_readings.ts  regenerates the reading fixtures after an intentional rules or copy change
    backtest.ts       runs the rules over many synthetic people and days and prints how often each kind of day occurs
    sync_supabase.sh  copies engine/src into supabase/functions/_shared/engine before a deploy

supabase/ (repo root, step 5)
  0004_engine.sql     tables profiles, readings, reading_memory, engine_runs; row-level security (run after 0001 to 0003)
  0005_schedules.sql  pg_cron jobs that call nightly (hourly) and collect (every 15 minutes)
  0006_server_grants.sql  table grants for service_role (the functions); needed because nothing is granted by default
  functions/
    import_map.json   npm versions for Deno (same pins as engine/package.json, plus supabase-js)
    _shared/common.ts loading and saving rows, live writing; _shared/engine/ is the synced copy (not in git)
    _shared/alert.ts  sends alert emails through Resend, at most once per problem per day
    refresh/          app calls it on every open: writes the asked-for day once if missing, facts first
    person/           someone added by hand: their days and the shared hour, stores nothing (D100)
    nightly/          hourly: recent openers at 6pm local get tomorrow sent as one Message Batch
    collect/          every 15 minutes: checks finished batch answers, never overwrites, records cost
```

Dependency direction (important for reuse): `constants`, `astro`, `time`, `natal`, `daily` are pure
calculation and import nothing Sitara specific. `rules`, `content` and `reading` import the
calculation files, never the reverse.

The data shapes are defined in `docs/chart-contract-v1.md` ("chart contract v1"). The rule is that
the app reads only these shapes and never any raw library or vendor output, so the engine can be
changed without touching screens.

Data flow in production (step 5, planned):

1. At signup or when a person edits birth details: `buildNatal(birth)` runs once and the
   NatalChart is stored.
2. Each day for each person: `buildDaily(natal, date, currentCity)` gives the DailyContext.
3. The rules (step 3), `scoreDay(natal, daily, yesterday)`, turn NatalChart + DailyContext +
   yesterday's headline area and tone into a DayBrief.
4. The writer turns the DayBrief into the reading JSON (`docs/reading-contract-v0.md`). Today that
   is the template in `reading.ts` (`renderReading`); in step 4 an AI model writes the words and the
   template becomes the fallback. `buildReadings(natal, dailies, firstName)` does steps 3 and 4 for a
   run of days, adding look-ahead ("Tomorrow starts lighter", tomorrow's hour) and look-back.

---

## 5. Step 1, the birth chart (NatalChart)

Code: `engine/src/natal.ts`, function `buildNatal(input)`.

### Input

| Field | Meaning |
| --- | --- |
| `user_id` | Our id for the person |
| `date` | Birth date, `YYYY-MM-DD`, local to the birth place |
| `time` | Birth time `HH:MM` local, when known exactly |
| `time_precision` | `exact`, `range` or `unknown` |
| `range` | For `range`: `{from, to}` local times. The "closer to morning or night?" answer (D43) arrives as `00:00` to `11:59` or `12:00` to `23:59` |
| `place` | `{name, lat, lon, tz}`: coordinates and the IANA time zone name, for example `Asia/Kolkata` |
| `fold` | Only for clock times that happen twice when summer time ends: 0 = first, 1 = second |
| `offset_override` | A fixed UTC offset such as `+05:30` that wins over everything (for a user correction) |
| `use_overrides` | Whether to apply the historical Indian time table (default yes) |

### What it does, in order

1. **Converts the local birth time to UTC** (universal time), using `time.ts`. Section 7 explains
   why this is the hardest part.
2. **Computes planet positions** for that instant with `siderealLon(body, utc)` in `astro.ts`:
   astronomy-engine gives the tropical position, we remove nutation (a small wobble, see section
   10) and subtract the Lahiri ayanamsa.
3. **Computes the lagna** with `siderealLagna(utc, lat, lon)`, using the standard spherical
   astronomy formula from local sidereal time and the tilt of the Earth's axis.
4. **Describes each position**: sign, nakshatra, pada, retrograde flag, and house (only when the
   lagna is known).
5. **Builds the dasha table** with `vimshottari(moonLon, utc)`: all 9 maha periods with their 9
   antar periods each, dated.
6. **Flags anything uncertain** (`tz_flags`) and marks the dasha `reliable: false` when the birth
   time is not good enough.

### Output (abridged)

```json
{
  "contract": "chart-contract/v1",
  "user_id": "u_asha",
  "computed_at": "2026-12-04T05:30:00.000Z",
  "engine": {"source": "sitara-engine", "ephemeris": "astronomy-engine 2.1.19", "ayanamsa": "lahiri",
             "node": "mean", "dasha_year_days": 365.25, "house_system": "whole_sign"},
  "birth": {"date": "1993-04-17", "time": "07:42", "time_precision": "exact", "range": null,
            "place": {"name": "Pune", "lat": 18.52, "lon": 73.857, "tz": "Asia/Kolkata"},
            "utc": "1993-04-17T02:12:00.000Z", "utc_offset_used": "5:30:00", "tz_flags": []},
  "sun_sign_tropical": "Aries",
  "moon": {"sign": "Aquarius", "lon": 309.52, "nakshatra": "Shatabhisha", "pada": 1},
  "moon_sign_options": null,
  "lagna": {"sign": "Aries", "lon": 26.98},
  "planets": {"Sun": {"sign": "Aries", "lon": 3.32, "nakshatra": "Ashwini", "pada": 1, "retro": false, "house": 1}},
  "dasha": {"system": "vimshottari", "balance_at_birth_years": 14.14, "reliable": true,
            "maha": [{"lord": "Rahu", "start": "...", "end": "...", "antar": ["..."]}]}
}
```

`currentDasha(dasha, date)` returns which maha and antar are running on a given date.

---

## 6. Step 2, the day facts (DailyContext)

Code: `engine/src/daily.ts`, function `buildDaily(natal, date, city)`.

### Input

- The person's stored NatalChart.
- The local date (`YYYY-MM-DD`) in their current city.
- Their **current** city `{name, lat, lon, tz}`. This is where they are today, not where they were
  born. A person born in Pune living in London gets London sunrise and London hours.

### What it computes

1. **Sunrise, sunset and next sunrise** for the city, searching forward from local midnight. The
   Sun counts as risen when the centre of its disc is 34 arcminutes below the horizon (that is the
   point where atmospheric bending makes it look like it is touching the horizon). This is the
   convention Indian almanacs use.
2. **Panchang at sunrise**: weekday lord, tithi, paksha, yoga, karana, the Moon's nakshatra and
   sign, and the exact times today when the Moon leaves its nakshatra and (if it does) changes
   sign. These change times matter because a day can feel different before and after them.
   Found by stepping forward 15 minutes at a time and then halving the interval until it is under
   a second.
3. **Windows**: Rahu Kaal, Yamaganda, Gulika (eighths of daytime by weekday table), Abhijit, all
   24 horas with their ruling planet, and 16 choghadiyas with good, neutral or bad.
4. **Transits**: today's sign, longitude, nakshatra and retrograde flag for all nine bodies.
5. **Current dasha** on that date.
6. **Personal**: today's tara (1 to 9 with name) and the Moon's house counted from the birth Moon.

All times come out as ISO timestamps in the **city's own time zone**, for example
`2026-12-02T06:27:24+05:30`. The app shows them exactly as written and never converts them with
the phone's zone (a traveller's phone can lag behind).

**Polar cities.** Where the Sun does not rise or set that day, the panchang is taken at local noon
and all windows are empty. The app shows a gentle fallback.

---

## 7. Birth times and time zones: the hard part

Planet positions are easy once you know the exact universal time of birth. Getting from "7:42 am
in Mumbai on 17 April 1940" to universal time is where most astrology software quietly goes wrong.

**What we use.** The IANA time zone database (the one every phone and computer uses) through
JavaScript's built-in `Intl` API. It knows every past change to a region's clock: summer time,
wartime changes, zone renamings.

**What IANA gets wrong for India.** Before 1955 Mumbai kept its own "Bombay Time" (UTC+4:51), and
before 1948 Kolkata kept "Calcutta Time" (UTC+5:53:20). IANA treats both cities as being on Indian
Standard Time. An old Mumbai birth would be off by 39 minutes, enough to change the lagna. So
`time.ts` has a small **override table**: within 80 km of Mumbai before 1955, use +4:51; within
80 km of Kolkata before 1948, use +5:53:20. We do not override wartime (1942 to 1945), when India
moved clocks one hour ahead to +6:30, because IANA already has that right. These values came from
the 30 Nov 2026 test kit and are flagged `override_unconfirmed` until cross-checked against a
second reference (decision D8).

**Clock changes (summer time).** In countries with summer time, one hour a year happens twice
(clocks go back) and one hour never happens (clocks go forward).
- A time that happens twice is flagged `ambiguous_time`. By default we take the first occurrence;
  the app can ask "before or after the clocks changed?" (P24) and pass `fold: 1`.
- A time that never happened is flagged `nonexistent_time`, and we use the offset from before the
  jump (the same as Python's standard library).

**All flags** in `birth.tz_flags`:

| Flag | Meaning |
| --- | --- |
| `ambiguous_time` | This clock time happened twice that night |
| `nonexistent_time` | This clock time was skipped by a clock change |
| `historical_local_time` | The Bombay or Calcutta override was applied |
| `override_unconfirmed` | That override value still needs a second source |
| `offset_override` | A manual offset was supplied |
| `time_unknown_noon_used` | No birth time; positions are for local noon |
| `time_range_midpoint_used` | A time range; positions are for its midpoint |

---

## 8. Unknown or approximate birth time

Many people do not know their birth time. This is a first-class path, not an error (D9, D31, D43).

**Unknown time** (`time_precision: "unknown"`):
- Positions are calculated for local noon.
- `lagna` is null and no planet has a house.
- `planets.Moon` is null, because the Moon may have been in a different nakshatra in the morning.
- `moon_sign_options` lists the Moon sign at 00:00 and at 23:59:59. If they differ, it holds two
  signs and the app says "likely" (this happens on about 44 percent of birthdays).
- `moon` still holds the noon Moon as the best guess.
- `dasha.reliable` is false; the rules ignore dasha for this person.

**A time range** (`time_precision: "range"`), including the morning or night answer:
- Positions use the midpoint of the range.
- The lagna is kept only if it is in the same sign at both ends of the range.
- The Moon is kept only if it stays in one nakshatra across the whole range. Then the dasha is
  also marked reliable.
- `moon_sign_options` covers just the range, so a morning or night answer often narrows two signs
  to one.

Measured over every date 1960 to 2010 in Indian time: the Moon changes sign during 43.9 percent of
birthdays and changes nakshatra during 95.9 percent. That is why the tara (which needs the
nakshatra) is skipped for unknown times, while the Moon sign (which usually holds) is still used.

---

## 9. How we know it is correct: validation

There are two automated test files. Both must pass before any change is merged.

### `test/natal.test.ts`: 53 birth charts against Swiss Ephemeris

The charts in `tools/api-eval/charts.csv` were chosen to break things: Indian births across the
Bombay Time and Calcutta Time eras and wartime, summer time gaps and overlaps in the US, UK and
Europe, southern hemisphere, a polar birth in Tromso, unknown times, and dates near sign and
nakshatra boundaries. `tools/api-eval/vedic_baseline.py` computed each one with Swiss Ephemeris
2.10.03 in Lahiri mode; the results are in `engine/test/fixtures/baseline.json`.

Results:
- Moon within 3 arcseconds on every chart; all other planets within 15 arcseconds.
- Lagna within 1 arcminute on every chart, including Tromso.
- Zero differences in sign, nakshatra, pada or retrograde flag.
- Dasha balance within 0.001 years, every maha and antar date within 1 day.
- UTC conversion and the ambiguous and nonexistent flags identical on all charts.
- The Bombay Time override turns the IANA Mumbai 1940 chart into the Bombay Time chart.
- Unknown time and morning or night ranges behave as section 8 describes.

### `test/daily.test.ts`: 35 days against Swiss-generated day files

`mocks/` holds 5 test people over 7 days (1 to 7 Dec 2026) generated by
`tools/api-eval/make_mocks.py` with Swiss Ephemeris. Our engine regenerates each day and compares.
- Sunrise and sunset within 23 seconds (the tolerance allowed is 60).
- Moon nakshatra and sign change times within 6 seconds.
- Rahu Kaal, Yamaganda, Gulika, Abhijit, all 24 horas and all 16 choghadiyas match.
- Panchang names, transits, current dasha and tara match exactly.

### Still to do

A cross-check of conventions against a public almanac such as Drik Panchang for a handful of dates
and cities (D8). The 8-chart Jagannatha Hora check was skipped by Hitesh on 4 Dec 2026 in favour of
this.

---

## 10. Every convention we chose, and why

Astrology programs disagree in small ways. Each choice below matches Swiss Ephemeris in Lahiri mode
and the most common Indian practice, so our numbers match what an Indian astrologer's software
shows.

| Choice | What we do | Why |
| --- | --- | --- |
| Ayanamsa | Lahiri: 23.857092 degrees at 1 Jan 2000, plus IAU 2006 precession | India's official calendar standard; what Swiss uses for Lahiri |
| Equinox | Mean equinox (nutation removed) | Swiss measures sidereal positions this way. Leaving nutation in caused errors of up to 18 arcseconds |
| Rahu and Ketu | Mean node (Meeus formula) | The most common Indian default; the true node wobbles daily |
| Houses | Whole-sign | The traditional Vedic system and the simplest to explain |
| Dasha year | 365.25 days | Most common; a 360-day year would shift dates by months over a life |
| Sunrise | Disc centre at -34 arcminutes | Indian almanac convention (not the top edge, as Western almanacs use) |
| Polar lagna | Ascendant must lie within 180 degrees after the midheaven | Swiss rule; without it Tromso's lagna came out 180 degrees wrong |
| Hora | 12 equal day parts and 12 equal night parts, Chaldean order from the weekday lord | Standard |
| Weekday | The civil date's weekday | Matches the reference mocks; the Vedic day technically starts at sunrise, which the windows respect |
| Panchang time | At sunrise (local noon where there is no sunrise) | Indian almanac convention |
| Time zones | IANA, plus the Bombay and Calcutta table | IANA is wrong for those cities before 1955 and 1948 |

Changing any of these is a product decision: it would change readings for existing users. Record
it in the decisions log first.

---

## 11. Steps 3 to 5: rules, writer and server (status and design)

### Step 3, rules (built: rules v1; rules v2 is the default from 7 Dec 2026, below)

**Live since 8 Dec 2026.** Hitesh approved rules v2 and all six Supabase Edge Functions (the server
code that makes readings) were deployed from commit 1071fca: refresh 12, person 7, events 5,
nightly 11, collect 11, notify 5. No SQL was needed. Readings already saved were not rewritten, so a
person sees v2 from the next day that is written for them. To go back, deploy all six again from
commit aa99604, the last one before rules v2, with the commands in the handbook (the `nightly`,
`collect` and `notify` functions need `--no-verify-jwt`, or their scheduled calls could be refused).

**How to tell which rules made a reading.** A reading made by v2 has a `shadow` field, which holds
what v1 would have said about the same day. The `generator` text also names the rules ("sitara-engine
rules v2 + AI writer") from the deploy after 1071fca; readings written by 1071fca itself still say
"rules v1" there by mistake (the label was fixed in the next commit), so use `shadow` for those.

**Tomorrow's good hour (fixed and live 8 Dec 2026).** In the evening Today names tomorrow's good
hour. It was worked out as if tomorrow had no yesterday, but the real reading counts today's headline
area and recent "good for" lines. Over 1,160 test days the hour differed from the Tomorrow tab on 77
(about 1 in 15), and only the "Good for" line differed on 371 more. `buildReadings` now scores tomorrow with today as its yesterday, and both match on
all 1,160. Nothing else in a reading changes. A reading already saved keeps its old line.
Deployed from commit 5da8d95 to the four functions that make readings: refresh 13, person 8, nightly 12,
collect 12 (events 5 and notify 5 unchanged). To go back, deploy those four from 285a9b1.

The rules turn the chart and the day facts into a **DayBrief**: every fact and decision a reading is
written from, with no English in it. They are code, not AI, so the same day always gives the same
brief and we can test it. Code: `engine/src/rules.ts`, function `scoreDay(natal, daily, yesterday)`.

**Where v1 comes from.** The approved mock readings the app shows today were made by a Python
script, `tools/make_readings.py`, which follows the daily rules layer design
(https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb). Rules v1 is an exact TypeScript port of that
script's logic, and `test/reading.test.ts` proves it: for all 35 mock days the engine's reading is
identical, field by field, to the one Hitesh approved. Since then one deliberate change was made:
the band cut-offs were tuned after the backtest (D80, see below), which turned 4 of the 35 mock days
from "slower" to "ordinary". The test fixtures in `engine/test/fixtures/readings/` were regenerated
from the engine at that point; `mocks/readings/` (what the app shows today) still holds the original
Python output until the app is wired to the engine. All other scores are the design doc's starting
guesses and are expected to change with real use.

**What it decides, step by step:**

1. **Waking day segments.** The day from 06:00 to 23:00 local is cut at the moments the Moon changes
   nakshatra (the tara moves to the next one) or sign (the Moon's house moves on). Most days have
   one or two cuts.
2. **Valence of each segment** = chandra score + tara score.
   - Chandra (today's Moon house counted from the birth Moon): 1st +1, 2nd -1, 3rd +2, 4th -1,
     5th -1, 6th +2, 7th +1, 8th -3, 9th -1, 10th +2, 11th +3, 12th -2.
   - Tara: 1 Janma -1, 2 Sampat +2, 3 Vipat -2, 4 Kshema +1, 5 Pratyari -2, 6 Sadhaka +2,
     7 Vadha -3, 8 Mitra +1, 9 Parama Mitra +2.
   - Unknown birth time: no tara (it needs the birth nakshatra) and one segment for the whole day.
3. **Tone.** The hours-weighted average valence is banded: **rough** (-3.5 or less), **careful**
   (below -2), **steady** (up to +1), **good** (below +3), **strong** (+3 or more). If two
   neighbouring segments differ by 4 or more, the day is **split** (it changes character). A day is
   **hard** when it is careful, rough, or a split day whose second half is better. The cut-offs live
   in `TUNING` in `rules.ts`. The design doc's first draft used rough at -3 and careful below -1,
   which made 24 percent of days hard; Hitesh asked for about 1 in 6 (D80, 4 Dec 2026). Because day
   scores bunch on whole numbers, the choice was 1 in 7 (careful below -2, keeps split days) or 1 in
   5.5 (also raises the split jump to 5, which removes most split days); 1 in 7 was chosen.
4. **Areas of life.** Five areas: work, money, love (shown as "People"), health and mind (merged
   into "How you feel" on screen). Each follows the day score by a weight (mind 1.0, health 0.8,
   others 0.7), plus a nudge from the tara (plenty helps money, achievement helps work, low energy
   hurts health). Only areas that moved (score beyond plus or minus 1) are shown, at most three,
   positive first.
5. **Theme and headline area.** The Moon's house counted from the lagna (or from the birth Moon if
   the time is unknown) names the part of life the day leans towards (for example the 7th is
   partners). The headline area is the theme plus whichever area moved most, with a small penalty
   for repeating yesterday's. **Since 17 Dec 2026 the theme also has a direction** (`theme_good`):
   good when its own row (How you feel for health and mind) scores above zero, hold back otherwise,
   and every part of the reading follows it. See "One story per reading" below.
6. **Good for beginnings?** "begin" when the day scores +1 or more and the tithi is not one
   traditionally poor for starts (Chaturthi, Navami, Chaturdashi, Amavasya) and the yoga is not
   Vyatipata or Vaidhriti. Otherwise "maintain".
7. **The best hour.** Every hora between 07:30 and 20:00 that does not touch Rahu Kaal, Yamaganda or
   Gulika is scored: the valence of the segment it falls in, +1 if its ruling planet is the person's
   reference planet or a friend of it, -1 if an enemy, +0.5 if it naturally rules the headline area,
   +0.5 if it overlaps a good choghadiya. The reference planet is the lord of the lagna sign, or of
   the Moon sign when the time is unknown. On a split day the hour must be in the better half; if no
   hour qualifies there, the split story is dropped. For unknown birth time the hour widens to a
   two-hour window on round hours, because we cannot be exact.
8. **What the hour suits.** Only when the hour's planet is friendly. `content.ts` holds 99 lines
   (`HOUR_LINES`), 13 to 15 per planet: one for each theme of the day (work, money, people, body and
   energy, inner day), 2 or 3 general lines and 5 to 7 everyday life situations (travel, friends,
   relatives, new people, guests, cooking, groceries, chores, studying, gifts, hobbies, prayer,
   video calls with family abroad, time alone). Each follows what the planet traditionally stands
   for: the Sun is confidence and being seen ("a job interview or a presentation"), the Moon home,
   family and memory ("a video call with family far away"), Mars energy and effort ("a deep clean or
   a big clear-out"), Mercury talk, errands and learning ("studying or revising"), Jupiter growth,
   elders, faith and long journeys ("prayer or quiet worship"), Venus pleasure, guests and gifts
   ("choosing a gift"), Saturn patience, routine and the old ("laundry, dishes and the weekly
   chores").
   **Choice rule:** the theme line unless it was shown in the last 7 days or does not fit the time;
   otherwise a general or situation line picked by a hash of person and date, skipping anything
   shown in the last 7 days. **Time rule:** lines tagged "day" (outdoors, offices, errands, queues)
   only when the hour starts before sunset in the person's city; lines tagged "evening" (a date,
   getting ready to go out) only when it starts at 16:00 or later.
   **Wording rules:** a line says what the hour suits, never what will happen ("a good hour for
   catching up with relatives", not "relatives may visit"), and unplanned things carry an "if"
   ("guests, if anyone drops by"). No line assumes the person has a partner, children, pets,
   siblings or a job, because the engine does not know. No commute lines: people cannot choose when
   to commute, so it would read as a promise about traffic. No health, legal or money advice
   ("rest and a slower pace", not "drink water"; "sharing work you are proud of", not "signing").
   No idioms a non-native reader could miss, and nothing physically hard or with strangers; 15 lines
   were reworded or day-tagged for this on 9 Dec 2026 (`docs/review/small-things-2026-12-09.md`).
   History: approved by Hitesh 4 Dec 2026 as 84 lines, then revised the same day after a review by
   Hitesh and Grok (near-duplicates removed, coachy lines softened, time tags and more situations
   added). Doc: https://claude.ai/artifact/RQGvkAg5g3q5JQWQtV5hxu, decision D81.
   The server must store each person's last 7 lines and pass them in (`PrevDay.recent_suits`).
   `test/rules.test.ts` checks the time and no-repeat rules over 120 London winter days.
9. **Slow patch** (shown in the app as the "Leave empty" row until the next app build). Rahu Kaal,
   shown only if it starts after 07:30 and does not overlap the hour. Until 9 Dec 2026 the same window
   had three names on one screen ("Leave empty", "stuck stretch", "slow patch"); it is now "slow patch"
   everywhere the server writes it, and every mention says what the time suits. The row line reads
   "Better for routine things. New starts and big decisions fit better after 1:49pm." (was "Better to
   hold fresh starts and big decisions until after.", where "hold" could read as "do" and "after" had
   no time). The "Why this reading?" entry is tagged "Slow patch": "12:26 to 1:49pm is Rahu kaal in
   Pune today. In Vedic tradition this stretch comes every day, and it is kept for routine things, not
   new starts." Why: Hitesh could not tell what "stuck stretch" or "Leave empty" meant (9 Dec 2026,
   `docs/review/reading-copy-2026-12-09.md`).
10. **Night.** If the Moon changes sign between 22:00 and the next sunrise (about 1 night in 7), the
    reading gets a Night part: "A turning point. The Moon moves into a new sign overnight, at 1:12am, so
    tomorrow may feel different." Until 4 Dec 2026 it also fired on nakshatra changes (43 percent of
    days) and said "Unsettled"; Hitesh approved the quieter version after the backtest.
11. **The day in parts.** Morning, afternoon and evening are each banded from three samples. Then
    the band follows what is inside the part (Hitesh, 4 Dec 2026, after "Even, Even, Even" on his
    Saturday): the part holding the good hour is lifted from steady to good ("Easy"), and a part
    holding only the slow patch is capped at steady and labelled "A slow patch". Before this, all
    three parts shared one label on 57% of known-time days and on every unknown-time day; after it,
    on none in the same 300-person, 120-day sample (`scripts/parts_stats.ts`). If all three still
    match, `home.parts_summary` says it once ("Even all day"). The slow-patch row line: see rule 9.
    **A part that holds the slow patch** (9 Dec 2026) says "A slow patch from 12:26pm to 1:49pm,
    better for routine things than for starting something new." and then one sentence that names the
    part, by its band (`REST_OF_PART` in `reading.ts`): "The rest of the afternoon moves easily / is
    ordinary, with nothing pressing / is slower, so plan fewer things for it / is low in energy, so a
    light plan is enough." When the patch runs to the end of the part it says "Before 4:33pm, the
    afternoon is ..." instead, so the sentence points the right way. A patch that began in the part
    before reads "The slow patch runs on until 1:49pm." If the good hour comes after the patch:
    "... Then the clearest part of the day from X."; if it comes first: "The clearest part of the day
    from X. Then a slow patch from Y to Z, ...". Before this the part's usual line followed
    "Otherwise,", which pointed at nothing, and could even produce "Otherwise, slower after that, so a
    light pace suits it."
    The headlines shown after the good hour (`headlines.after` for the evening, `after_day` for the
    afternoon) take their mood from that part's shown band, not from `evening_band`/`afternoon_band`
    (one sample at the part's middle), and name the slow patch when the part holds it: "An even
    evening, with a slow patch until 5:56pm." (6 Dec 2026: "An even evening." sat above "A slow
    patch"). The reading fixtures in `test/fixtures/readings` were regenerated from the engine for
    this change, so they no longer match `tools/make_readings.py` on these two fields.
12. **One small thing.** Planets tried in order: the Moon on a weaker day (average below +1), otherwise the first natural ruler of the headline
    area; then the ruler of today's Moon nakshatra; then the weekday's planet. `smallthing.ts`
    (`pickSmallThing`) takes the first item, in a rotation hashed from person, date and planet, that
    passes these rules: nothing repeats within 14 days for the person (ids stored in the day's
    memory row as `small:<id>` inside `lines_used`; if the rules' planets have nothing left, any other
    planet); a mantra only if the person's current city is in India (zone Asia/Kolkata), it is at
    least 14 days after their consent date, and no mantra was shown in the last 10 days; a
    daylight-only item (`day: true`, for example "Stand in daylight for two minutes") is skipped on a
    day without sunset (polar) and otherwise comes with `until` (sunset) and an `after_dark`
    alternative from the same planet, which the app shows after local sunset (as D81 does for
    day-only good hour lines).

13. **The good wish block** (6 Dec 2026, `wish.ts`, full guide `docs/good-wish.md`). Each hour of the
    day (hora) belongs to a planet; in Vedic tradition Jupiter's hour is the hour of blessings and
    generosity. `jupiterHours(daily)` keeps today's Jupiter horas that start between 9:00 and 21:00
    local and do not overlap Rahu kaal, Yamaganda or Gulika. If none, `home.wish` is null. Otherwise
    `wishBlock(uid, daily, seen)` adds lines from the bank in `wishlines.ts`: one story line (Thursday
    stories first on Thursdays, Jupiter's own weekday), three person lines, one open line (for the card
    that names nobody) and up to 12 writing-sheet starters (6 for any time, 3 each for day, afternoon,
    evening and night). Each bank is rotated by `pickIndex` per person and day, and ids the person was
    shown recently go last: the last 16 story, 12 person, 8 open and 15 starter ids. "Shown" comes from
    `profiles.wish_seen`, which the `events` function fills when the app reports `wish_shown` (only
    lines a person really saw count, so a week without a card does not use up lines). The app, not
    the engine, decides whether the card appears (at most weekly) and whose name goes in: names never
    reach the server. Not present for someone else's day (`personDays`).

**The template writer** (`engine/src/reading.ts`, `renderReading`) turns a DayBrief into the reading
JSON with fixed sentences that follow the voice guide: headline, the line under it, the push
notification (90 characters at most), chapters, areas, parts, headlines for before, during and after
the hour and the "why" lines; `buildReadings` adds the small thing. `thirdPerson` rewrites it for someone else's day ("it isn't
{name}"). `buildReadings` runs a sequence of days so a hard day can say when it gets lighter and the
evening view can show tomorrow's hour. In step 4 an AI writer replaces the fixed sentences, and this
template stays as the fallback.

**Round 2 lines (built 4 Dec 2026).** After Grok reviewed real readings and Hitesh approved the
result, every template line was rewritten to follow these rules: say what an hour suits, never what
will happen; anything unplanned keeps an "if", and never two "if"s in one sentence; no order at the
start of the line under the headline or the push; no assumptions about the person's life; no streak
words ("another", "again"); no filler ("kinder hour", "a better hour"). The full before and after
list, with the reason for each change, is the doc "Reading template lines, round 2":
https://claude.ai/artifact/ETvgDv7FnzeN76uMRuNZ2w . Examples: "Another slower one, but your kinder
hour comes later" became "A slower day, and that's the day, not you. Your good hour is 6:31pm";
"Say yes to the invitation" became "Good for plans and people, if any are on"; "A good day to ask,
settle or plan" became "A calm day for everyday money things, like bills and lists". Two good hour
lines changed with it: "the task you've been putting off" is now "a task that's been waiting", and
"clearing the air" is now "clearing the air, if anything needs it". After the second blind test run (4 Dec 2026) two more template changes: the split-day headline
carries one time only ("A strong start, with its best hour at 7:52am"; it used to add "until about
8:08am", which both models kept dropping), and the no-birth-time line under the headline is just
"Your good window is around 7 to 9am" (the "if anything can wait until then" tail read badly).
**Fixes after the second blind test (4 Dec 2026, approved by Hitesh from Grok's review).** Errors that
showed up in both models' readings came from the engine, so they were fixed here:
- the "clearest part of the day" never starts inside the slow patch (a no-birth-time window can
  overlap it; the line then says the clearest part starts when the slow patch ends);
- a split day whose morning still bands easy gets "A good day, at its best from 4:53pm", never
  "A slow start" above "An easy start";
- a slower part that holds the good hour says "After that the day slows down, so a light pace is best" (worded "Slower after that, so a light pace suits it" until 9 Dec 2026), never
  "A slow start" next to "the clearest part of the day";
- a slow patch belongs to the part that holds most of it (11:49am to 12:50pm is afternoon);
- the strong afternoon line is "A strong stretch", not "the strongest stretch of the day" (the best
  hour may be in the morning);
- the evening headline after the hour rotates (pools after_strong, after_good, after_steady) instead
  of "A bright evening." every time;
- stock phrases no longer double up: the hard-day tail is "if you feel like it" (it read "look up
  to, if you feel up to it"), "nothing pressing" and "asks little of you" each live in one pool;
- the Mars people-theme hour line "clearing the air, if anything needs it" is replaced by "doing
  something active with someone" (a push nudging towards conflict at 8am is wrong even with an
  "if"); "Good for long talks and slow dinners" is now "Good for unhurried time with people";
- the Night line says "tonight" or "overnight" before the time, so "at 3:44am, so tomorrow may
  feel different" reads clearly. The astrology wording stays: the Night line is the one place it is
  allowed (decided with the quieter Night part).
`test/reading.test.ts` checks the first four and the Mars line across all 35 fixtures.
Labels use "good hour" (and "good window" without a birth time)
everywhere, matching the app's standard from v0.8.0 ("Tomorrow's good hour"); headlines may still
describe the day's "best hour".

**Rotating lines** (`POOLS` in `reading.ts`). Stock phrases that used to appear on most readings now
come from pools of 4 or 5 variants: ordinary morning, ordinary afternoon, quiet evening, energy low,
energy high, work moving, work slower, money careful, the line shown inside the good hour, the "it's
not you" phrase in hard-day headlines, the line under the headline when there is no good hour, and
the opening of the line under the headline when the hour has a use. For each pool the engine starts
at a hashed position (person, date, pool), skips any line shown in the last 7 days or already used in
this reading, and if every line was shown recently, takes the least recently used one. Each reading
lists the rotating lines it used in `lines_used`; the server must store each person's last 7 days of
`lines_used` and pass them in (`buildReadings(..., recentLinesBefore)` or `renderReading`'s
`look.recent`), the same way as `recent_suits`. `test/reading.test.ts` checks over 60 Pune days that
no line repeats early, none appears twice in one reading, and every push fits in 90 characters.

**Backtest** (`engine/scripts/backtest.ts`). 1,000 synthetic people (births 1960 to 2004, 30
percent with unknown birth time, six cities in India, the UK and the US) for every day of 2027,
through the real engine end to end. Results:

Current settings (D80, careful below -2, rough at -3.5 or below), run on 4 Dec 2026:

| Measure | Result |
| --- | --- |
| Tone | steady 50.7%, good 17.4%, split 16.2%, strong 7.8%, careful 5.4%, rough 2.5% |
| Hard days | 14.1%, about 1 day in 7, about 4 days a month |
| Hard streaks | 1 day 35,188; 2 days 5,523; 3 days 1,714; 4 days 2; longest 4. About 1.7 streaks of 3 or more per person per year (was 6) |
| Everything else | unchanged from the first run below (areas, hours, remedies and windows do not depend on the cut-offs, except their bands) |

First run, with the design doc's draft cut-offs (rough at -3, careful below -1): 365,000 person-days in 796 seconds (about 2 milliseconds per person-day, so
computing 500 users' days takes about one second).

| Measure | Result | What it means |
| --- | --- | --- |
| Tone | steady 40.7%, good 17.4%, split 16.2%, careful 11.8%, strong 7.8%, rough 6.2% | Most days are ordinary, which is honest |
| Hard days (careful, rough, or a split day that starts badly) | 24.1%, about 7 days a month | A person meets a "slower" reading roughly twice a week |
| Hard streaks | 1 day 45,905; 2 days 11,809; 3 days 5,125; 4 days 612; 5 or more 132; longest 6 | About 6 streaks of 3 or more hard days per person per year |
| Headline area | mind 21.8%, money 20.7%, love 20.4%, work 20.0%, health 17.0% | Balanced |
| Same headline area as yesterday | 33.2% | Expected: the Moon stays in a sign for about 2.5 days |
| Same remedies as yesterday | 0.5% | Remedies vary well (before 5 Dec 2026; one small thing now never repeats within 14 days) |
| Good for beginnings | 28.8% of days | |
| Best hour found | 100% of days outside polar night | |
| Hour planet friendly, so the reading says what the hour suits | 92.8% | Almost every day gets a "good hour for ..." line |
| Best hour planet | Sun 23.9%, Venus 16.4%, Saturn 14.8%, Moon 13.1%, Mercury 11.2%, Jupiter 11.1%, Mars 9.4% | "Speaking up for yourself" (Sun) appears on about 1 day in 4 |
| Best hour time | morning 35.8%, afternoon 42.5%, evening 21.7% | |
| Rahu Kaal shown as a window to leave empty | 90.3% | |
| Night part shown ("Unsettled", "if sleep comes late, it isn't you") | 43.1% | Fires on any Moon nakshatra change after 10pm, which is most nights in some weeks |

After D81 (84 good hour lines, quieter Night part), 300 people x 2027 on 4 Dec 2026: all 84 lines
used, none repeated within 7 days, the most common ("putting your name to something") on 5.1 percent
of days (the old Sun line was on 23.9 percent); Night part on 16.7 percent of days (was 43.1).

**Findings from the first run:**
1. Hard days at 24 percent. Decided: D80, now 14 percent (above).
2. Repetition of the "what the hour suits" line: only 7 phrases, one per planet, and the Sun's
   appears on a quarter of days. This is why the plan proposes about 60 lines (several per planet,
   picked by the day's theme). Approved and built 4 Dec 2026, now 99 lines (item 8 above).
3. The Night part appears on 43 percent of days and always says "Unsettled". Proposal: show it only
   when the Moon changes sign overnight, or give it neutral wording. Approved and built 4 Dec 2026:
   sign changes only, neutral wording (5 of the 35 mock days now have a Night part).

**Planned for rules v1.1** (proposals; each changes what users read, so each needs Hitesh's OK):
memory of what was said on earlier days with the same Moon nakshatra, so a repeat refers to the
pattern instead of saying the same thing; remedy rotation that avoids the last few days; and tuning
from the backtest findings above.

### Rules v2: more personal readings (built 7 Dec 2026, default)

**Why.** A measurement on 7 Dec 2026 (200 random people with exact birth times, 4 cities, 30 days)
found that rules v1 gave most people in a city the same few good hours: about 5 different good
hours per city per day, and two random people in the same city got the identical hour about 30
percent of the time. The cause was that the good hour depended mostly on things everyone in a city
shares (the hour's planet, the Moon's position that day). v1 also had an honesty bug: the Why this
line said the hour's planet was "a friendly planet for your Moon sign", but the code actually tested
the rising sign (lagna). In the 24-person comparison it was false for 8 of 16 exact-time people.
Hitesh asked for all the engine changes in one release, after a side-by-side comparison of 24
people's readings, old against new (doc https://claude.ai/artifact/WaGtr4zTCi3zKzTjS1VvGF; design
note https://claude.ai/artifact/MfmaFQc9kPgvemZ74WBq4c).

`RULES_VERSION` in `rules.ts` is `"v2"`. `scoreDay(natal, daily, prev, { rules: "v1" })` and
`buildReadings(..., { rules: "v1" })` still produce the old readings exactly; the mock fixture test
(`test/reading.test.ts`) runs in v1 so the 35 approved mock readings stay locked.

**What v2 adds** (code: `engine/src/personal.ts` for the new factors, `rules.ts` for how they are used):

1. **Good hour tested against the Moon sign as well as the rising sign.** Each hour belongs to a
   planet (the hora lord). v1 gave +1 if that planet was a classical friend of the lagna lord (the
   ruler of the rising sign) and -1 if an enemy. v2 tests it against both the lagna lord and the
   birth Moon sign lord, +/-0.5 each (or +/-1 against the Moon sign lord alone when the birth time
   is unknown, because then there is no lagna). The Why this line now names the sign that is really
   friendly ("a friendly planet for your Moon sign", "for your rising sign", or both), or says "it
   is the clearest stretch of your day" when neither is.
2. **Natal dignity.** If the hour's planet was exalted or in its own sign at birth, +0.5; if
   debilitated, -0.5 (tables `EXALT`, `OWN`, `DEBIL` in `personal.ts`).
3. **Dasha bonus.** Vimshottari dasha is the classical system of life "chapters", each ruled by a
   planet (a long maha dasha, split into shorter antar dashas). If the hour's planet rules the current
   maha or antar dasha, +0.5. Exact birth times only, because the dasha needs the Moon's position to
   within minutes of arc.
4. **A fair tie-break.** Hours scoring within 0.25 of the best (`HOUR_TIE`) are treated as equally
   good and one is picked by a hash of the user id and date (`pickIndex`). The same person always
   gets the same pick for a day, but two people with identical scores no longer always land on the
   earliest hour.
5. **Fast-planet transits from the Moon (gochara).** Gochara is the classical reading of where
   today's planets sit, counted in houses from the birth Moon sign. For the Sun, Mercury, Venus and
   Mars, each planet in one of its good houses adds to the day, unless another planet sits in the
   matching "vedha" (obstruction) house, which cancels it. Tables `GOCHARA_GOOD` are transcribed
   from Phaladeepika chapter 26, verses 3 to 8 (https://www.siva.sh/phaladeepika/26/), with the
   classical exemptions (the Sun and Saturn do not obstruct each other, nor do the Moon and
   Mercury). Each planet's term is **centred**: `2 x (good ? 1 : 0) - 2 x P_GOOD`, where `P_GOOD` is
   how often that planet is in a good, unobstructed house (measured over 4,800 chart-days: Sun 0.27,
   Mercury 0.32, Venus 0.53, Mars 0.17). Without centring, planets that are rarely in good houses
   would pull almost everyone down almost every day. Each counts 0.25, all four together at most
   +/-0.75 (`PERSONAL_TUNING`). The same planets also nudge their areas of life by 0.5 (Sun: work and
   health; Mercury: work and money; Venus: love and money; Mars: health and work). Off when the birth
   Moon sign is uncertain (unknown time and the Moon changed sign that day).
6. **Jupiter and Saturn, capped and never named.** The slow planets get the same gochara test but
   count at most +/-0.5 together, and a safety rule: **on their own they can never make a steady day
   read as slower.** If the slow term is negative and the day would otherwise be steady or better, it
   is shrunk so the day, and every part of the day that was steady or better, stays above the
   "careful" cut-off. No copy ever names Jupiter or Saturn transits, and there is no "Sade Sati" (the
   feared 7.5-year Saturn period) anywhere in the product, by design: it is the sky, not you, and it
   passes. `test/personal.test.ts` checks the safety rule with a deliberately huge Saturn weight.
7. **"Your chapter" line under Why this.** Exact birth times only. Shown only when the dasha planet
   really caused something on screen: it rules today's good hour, or it chose the small thing. Text
   example: "Your chart is in a Saturn chapter until March 2027. Saturn also rules your good hour
   today, one reason that hour stands out." At most once every 3 days (tracked with the marker
   `why:chapter` in `lines_used`). On someone else's day (`home_third`) it only ever refers to the
   good hour, because their day has no small thing. In the 24-person sample it appears on about 24
   percent of exact-time days.
8. **Small thing from the chapter planet.** The "one small thing" normally picks its planet from the
   weekday lord, the Moon's nakshatra lord and the good hour's lord. In v2 the current antar dasha
   planet goes first, but only on days it is already one of those three (active today). That keeps it
   honest and stops one planet taking over: it now leads on about 32 percent of exact-time days (an
   earlier draft that also used the maha dasha led on 59 percent).
9. **Shadow score.** Every v2 reading also stores what v1 would have said about the day, as
   `reading.shadow = { rules: "v1", tone, hard, v_day }`. It is never shown. Purpose: instead of an
   A/B test (which would give half the users worse readings), we keep both answers for everyone and
   later compare them with how people say their day went. That comparison needs a Yesterday check-in
   analytics event, which needs an app change and a privacy line, so it is not in 1.0.0 unless Hitesh
   decides otherwise.

**Tuning after v2 (D80 kept).** The new fractional terms moved days that sat exactly on the old
integer cut-offs, so slower days rose to 19 percent at first. After centring the terms and re-tuning,
`TUNING` (v2) is careful below -2.1 and rough at -3.6 or less (v1 keeps -2 and -3.5 in `TUNING_V1`).
Backtest, 300 people x 365 days: 14.5 percent slower days (v1: 14.0 percent), still about 1 in 7.

**Measured effect** (`scripts/compare_engines.ts`, `scripts/same_hour.ts`, 7 Dec 2026):

| Measure | v1 | v2 |
| --- | --- | --- |
| Same-city pairs with the identical good hour | 26.2% | 20.9% |
| Different good hours per city per day | 5.2 | 6.4 |
| Good hour morning / afternoon / evening | 36 / 43 / 22% | 28 / 43 / 29% |
| Same main theme as yesterday | 33.3% | 27.7% |
| Why this line false about the Moon sign (16 exact-time people) | 8 | 0 |
| Readings with a substantive change (24 people, 9 Dec 2026) | | 16 (12 of 16 exact, 4 of 8 unknown) |

The identical-hour rate cannot go much lower by scoring alone: a city has only about 6 candidate
hours in a waking day, so two people pick the same one often. The fix for the App Review note's
old claim that two people always see different hours is its wording, not more scoring.

**Validation sources.** Gochara and vedha: Phaladeepika 26.3 to 26.8 (siva.sh transcription,
checked table by table in `test/personal.test.ts`). Dignity: standard exaltation, debilitation and
own signs (BPHS ch. 3). Friendships: naisargika maitri (BPHS ch. 3), already used by v1.

**Writer check added with v2.** The comparison found Sonnet writing "A even-paced day". The
validator (`writer/validate.ts`) now rejects "a" before a word starting with a vowel (with a short
list of words where "a" is right, such as "a one-off" or "a useful"), so the writer retries.

**Two old copy bugs fixed with v2 (Hitesh's go, 8 Dec 2026; v1 output unchanged):**
- A slower day whose good hour comes after the morning used to open "A heavy morning" even when the
  Morning row read "Even". Now the headline names the part before the good hour that really reads
  low (careful or rough), for example "A heavy afternoon, and it isn't you. It should feel lighter
  from 6:01pm."; if no earlier part reads low it says "A slower day".
- Unknown birth time: the two-hour window was the good hour rounded down to the hour, which could
  start before sunrise (7 to 9am in London with an 8am sunrise). If rounding down lands before
  sunrise, the window now starts at the next round hour.
Both are checked by a test in `test/personal.test.ts` across 60 people x 10 days.

### One story per reading: direction, the chain and the misread test (17 Dec 2026)

Full write-up with numbers, deviations and how to change a line safely:
`docs/review/reading-lines-2026-12-17.md`. Approved line list: https://claude.ai/artifact/YMG8Ed5C5qmh5Gn34fdNwd .

**Why.** The line under the headline used to say "Today leans towards money" whatever the money row
said, the day parts never named the area, and the area's row showed on only half of days. People read
"leans towards money" as money coming in; one reading put "The day still leans towards money and the
practical side of life" right above "Money · hold back". A reading that contradicts itself reads as
random, and 0 of the first ~25 users came back on a second day.

**The chain** (each step agrees with the one above it):
headline, then the line under it (area + direction, `THEME_LINE`), then the part holding the good hour
("The clearest part of the day from 4:10pm, a good time for <use>"), then the first row of What moved
today (always the day's area, same direction, action label from `WORD`), and nothing else pulls against it.

**What the rules layer adds** (`rules.ts`, `scoreDay`):
- `theme_good`: direction of the day's area (row value above zero).
- `theme_use`: the best hour's own line for the day's area (`HOUR_LINES[lord].theme[area]`), only on a
  good day (never on a hold-back day: those always get a use written for that direction), only if it
  fits the time of day, is not in a skip list, and was not used in the last 7 days; else null, and
  `reading.ts` names the area from `AREA_USE` (3 per area and direction, the next one each day by day
  number, so two days running differ and the "Tomorrow's hour" preview matches tomorrow's reading;
  `hourUse()` gives the AI writer the same words). The good hour row and the memory
  (`good_for`) use the same words.
- Skip lists in `content.ts`: `HOLD_BACK_SKIP` (hour uses that push a hold-back area forward, for
  example "choosing a gift" on a go-easy money day), `GOOD_DAY_SKIP` ("rest and a slower pace" on a
  high-energy day), `THEME_OFF` (the hour's own area line points the other way, for example a
  favourite film on a get-moving day), `SMALL_HOLD_BACK_SKIP` (small things, by id).

**What the template writer does** (`reading.ts`): `THEME_LINE`, `THEME_EVENING` (whole evening lines,
never a cut-down day line), `THEME_STILL` and `THEME_ANGLES` for carry-over days (only when yesterday had
the same area and direction), action labels in `WORD`, present-tense part lines, people evening lines
only when the People row is good, and feel labels "Ordinary" and "Slower" (were "Even" and "Patchy").
The reading adds a top-level `theme_good` (true or false), which the next day uses to decide a carry-over. `LEGACY_THEME` keeps the old lines only to recognise the area of readings
stored before this change.

**What the AI writer gets** (writer-v6): the area in plain words (`theme`), `theme_direction`, and the
exact `good_for` words; prompt rule 16 (one direction, keep the words after "a good time for", banned
phrases); `validate()` takes a guard from the template reading (`guardFrom`) and rejects output that drops
the good-hour words, calls a hold-back area good, or uses "leans towards", "practical side", "money day",
"gains", "luck" or "wait until tomorrow".

**Fable copy audit (17 Dec 2026, 1:22am IST, approved):** later lines never promise what the parts
do not show, one name for the hour, Why names the day's area, the slow patch never sends new starts
"after" it, pair and third-person lines never take sides. Full list in `docs/review/reading-lines-2026-12-17.md`
section 4b; writer is now writer-v7.

**How it is checked.** `test/coherence.test.ts` (120 readings, every `npm test`) and
`node scripts/coherence_stats.ts [people] [days]` (default 150 x 60 = 9,000 readings). On 17 Dec 2026:
area row first 100% (was 50.1% as any row), same direction 100% (was 85.1%), area named in the good hour
100%, misread words 0, hold-back rows called good 0, skip violations 0, part lines over 190 characters 0.

### Reusable layers, built but not wired (7 Dec 2026)

Two classical calculations are computed and tested so later features can use them. Nothing calls
them from a reading yet.

- **Guna milan (Ashtakoota), `engine/src/guna.ts`.** The traditional eight-part match of two
  people's birth Moons: Varna 1, Vashya 2, Tara 3, Yoni 4, Graha Maitri 5, Gana 6, Bhakoot 7, Nadi
  8, total 36. The texts score a "boy" and a "girl" and some parts are not symmetric;
  Sitara never asks gender or relationship, so product code should use `gunaMilanBothWays`, the
  average of both orders. With an unknown birth time the Moon's nakshatra may be unknown, so Tara,
  Yoni, Gana and Nadi are left out (`partial: true`, lower `max`) instead of guessed. Vashya point
  tables differ between sources; ours is the common one, noted in the file. Intended for the paid
  "How you two really are together" reading (phase 2). Product rules if it is ever shown: no
  "doshas", no pass or fail verdict, no score out of 36 on screen without Hitesh's decision, no
  relationship labels. Tests (`test/reusable.test.ts`): Yoni table symmetric with the seven classical
  enemy pairs at 0, 9 nakshatras per Gana and per Nadi, same nakshatra scores the classical 28 of 36.
- **Ashtakavarga, `engine/src/ashtakavarga.ts`.** For each planet, which signs are supported
  (bindus) by the eight reference points of the birth chart. Tables from BPHS ch. 66. The totals are
  fixed for every chart (Sun 48, Moon 49, Mars 39, Mercury 54, Jupiter 56, Venus 52, Saturn 39,
  Sarvashtakavarga 337), and the tests check them, so a typo in any table fails. Needs the lagna:
  exact birth times only (`ashtakavargaOf` returns null otherwise). Possible later use: a finer
  transit score than the gochara rules above.

### Step 4, AI writer (built; model: Claude Sonnet 5.5, D82)

The template writer always produces a correct reading, but the same day type always reads the same
way. The AI writer rewrites the prose so it reads freshly, while the engine keeps control of every
fact. Code: `engine/src/writer/`.

**What the model gets** (`brief.ts`): the day's facts in plain words (`factsFrom`: tone, hard or not,
theme, best hour with its "good for" line, the window to leave empty, the night shift time, the band
of each part of the day) and the template's version of every line it may rewrite (`draftFrom`):
headline, the line under it, push notification, the during, after and after-day headlines, one line
per part of the day and one per area. Everything else (times, windows, why, small thing, chapters,
structure) is never touched by the model. `applyDraft` puts the rewritten lines back.

**What the model never gets** (privacy, 5 Dec 2026, matches the privacy policy on sitara.today:
Anthropic never receives a person's name, birth date, time or place). No first name, no birth
details, no chart or Moon sign, no account id. The only times sent are today's sky times in the
person's current city. Nightly batch requests use a random `custom_id` (`newRequestId`); the map
from id to person and date stays in `engine_runs.notes.map` (`collect` still reads the old
`<user id>_<date>` format for batches sent before the change). The validator rejects any output
that contains the person's first name (read from the template reading on our side; it only counts
the capitalised name mid-sentence or as an opening "Name,", so names that are also words do not
trip it). `test/server.test.ts` asserts the request body carries none of these.

**The prompt** (`prompt.ts`, version `writer-v5` since 9 Dec 2026, which adds rule 15: every sentence makes sense on its own, never opens with "Otherwise", "That" or "This" unless what it points to is in the same sentence, uses "It" only for the day or the hour, has no idioms, and every suggestion is one clear act; and renames the engine's term to "slow patch". Before that `writer-v4`, 6 Dec 2026, which added rule 14: the headline must
not read the same as `yesterday_headline` from the facts, and must not lean on "again" or "still";
`writer.ts` also rejects an output whose headline has the same shape as yesterday's, times ignored.
Before that `writer-v3`, 4 Dec 2026; the blind test's first run used
`writer-v1`, the second `writer-v2`; v3 adds: never a "so..." add-on after what the hour suits, never
an object, fact or feeling the draft lacks, no coaching, and the engine's "stuck stretch" stays
"stuck"): the voice guide's philosophy and rules (`docs/voice-guide.md`), plus: keep every time
exactly as written, add no times, keep the "if" in unplanned things, never two "if"s in a sentence,
keep each line's length and purpose, no sentence twice, no order at the start of the line under the
headline or the push, no assumptions about the person's life, no nudge towards conflict, no filler.
It ends with a self-check from the Grok review: the line under the headline fits the day's shape,
every "it" points to something, the hour is never in the past tense, no daytime-only use for an
evening hour, and nothing a sceptic in London would hear as fortune-telling or a life coach. The system prompt never
changes between readings, so it can be cached; facts and draft go in the user message.

**The call** (`writer.ts`): `client.messages.parse` with a JSON schema (structured outputs), effort
`low` (short copy does not need deep thinking), at most 4,000 tokens. Default model Claude Sonnet 5.5 (`DEFAULT_MODEL`, decided 4 Dec 2026, D82).

**The validator** (`validate.ts`) checks every rewrite before anyone sees it:
- every clock time is one the engine gave, and every time in a draft line is kept exactly; a window
  counts as one time however it is spelled ("7 to 9am", "7am to 9am", "between 7am and 9am"), so
  rewording a window is fine but dropping or changing either end is not; a window joined from two
  times the engine gave (the hour's start and its "until" time) is allowed; a time from the headline
  may move to the line under it or back, since both are on screen together;
- no dashes (CLAUDE.md hard rule);
- no scary or banned words (death, accident, loss, fight, disaster and the like), no personality
  labels (lucky, confident), no "you will" or "people will" predictions, no medical, legal or money
  terms;
- no astrology words (signs, planets, houses, stars) unless the draft line already used them;
- banned phrases, matched as whole phrases and never as single words (so "asking for what you
  need" passes): "kinder hour", "say yes", "putting off", "been meaning to", "landing at",
  "starting at", "a better hour", "sitting with you", "harder conversation", "ask, settle or plan",
  "lands at", "lands between" and similar, "keep it open", "worth going", "yours to spend", and "clearing the air" unless an "if" follows;
- in the headline, the line under it and the push only: no streak words (another, again, still,
  finally) and no order as the first word (Use, Spend, Keep, Let, Make, Save, Try and others);
- every ban allows a word or phrase the engine's own template line for that field already uses, so
  a line the engine chose is never rejected; the bans catch only what the AI adds;
- length limits (push at most 90 characters, headline at most 90);
- same parts and areas in the same order, and no sentence repeated on the screen.

**Retry and fallback.** If the rewrite breaks any rule, the model gets one retry with the list of
problems. If that also fails, or the API is down, rate-limited, declines, or no key is set, the
person gets the template reading. Nobody ever sees an unchecked line or an empty screen. Each
reading records what happened in a `writer` field (model, prompt version, attempts, fallback,
problems, tokens) so quality can be monitored.

**Tests** (`test/writer.test.ts`, no network): all 35 template drafts pass the validator; the
validator catches dashes, invented and dropped times, jargon, banned words and predictions, and
the round 2 phrase, streak and order checks (and lets single words like "ask" through); a good
rewrite is used, a broken one is retried, and two broken ones fall back to the template.

**Blind test** (`scripts/blindtest.ts`): writes the 35 mock days with both Claude Haiku 5.5 and
Claude Sonnet 5.5, then makes a page showing each day's two versions as A and B in random order, a
separate key, and a stats file (retries, fallbacks, rules broken, tokens, cost per reading). Hitesh
picks the better version per day without knowing the model, then opens the key. The rule agreed
beforehand: keep Haiku unless Sonnet clearly wins. It needs a Claude API key stored as an environment variable in
the project's cloud environment settings (readable by everyone who uses the environment and by
commands in its sessions; use a test key with a short expiry and a small prepaid balance, never the
production key). Claude Code cloud sessions reserve the name `ANTHROPIC_API_KEY` and hide it from
commands, so the key is stored as `SITARA_ANTHROPIC_KEY` and mapped at run time, from `engine/`:

    ANTHROPIC_API_KEY="$SITARA_ANTHROPIC_KEY" ANTHROPIC_BASE_URL=https://api.anthropic.com node scripts/blindtest.ts

On a normal machine or server, plain `ANTHROPIC_API_KEY` works. Without a key the script stops with a
message; the writer itself simply falls back to the template. The A/B order per day comes from
`pickIndex(2, "blind", user, date)`, so it is the same for a day on every run.

**First blind test result (4 Dec 2026, pre-Grok prompt):** Hitesh preferred Sonnet 5.5 on 24 of 35
days and Haiku 5.5 on 11 (sign test p about 0.04; Sonnet won whether shown as A or B). Retries: Haiku
4, Sonnet 12; fallbacks 0 for both. Measured cost per reading: Haiku US$0.00064, Sonnet US$0.0107.
Full write-up: `/mnt/project-files/engine/blindtest/RESULTS.md`.

**Second blind test (4 Dec 2026, round 2 lines, prompt writer-v2, A/B order reshuffled):** Hitesh
preferred Sonnet on 27 of 35 days and Haiku on 8 (p about 0.002; Sonnet won from both sides). Grok,
judging the same blind page, independently picked the writer that "sticks to the template", which
was Sonnet once unblinded; Haiku added "so..." clauses, invented facts and coaching. Final stats
after the validator fixes (commit f408af0): Sonnet 1 retry, 0 fallbacks, US$0.00865 per reading;
Haiku 10 retries, 0 fallbacks, US$0.00068 per reading.

**Decision (D82, Hitesh, 4 Dec 2026): Claude Sonnet 5.5 is the writer**, revisited if the cost grows.
Review trigger: when the writer bill passes about ₹10,000 a month (roughly 600 daily users on the
Batch API, 300 without), compare a fresh blind test against the cheaper model first. Cost levers
before switching model: the Message Batches API for the nightly run (halves the price) and prompt
caching of the fixed system prompt.

**Cost per reading** (prices and measurements 4 Dec 2026): Sonnet 5.5 about US$0.009 (measured
US$0.00865), Haiku 5.5 about US$0.0007. Readings per month = users x 30 x about 1.5 (today plus
tomorrow and friends). At 500 daily users that is about 22,500 readings: Sonnet about US$195 (about
₹16,500) a month, or about ₹8,300 through the Message Batches API; Haiku about ₹1,300. At 100 users,
Sonnet is about ₹3,300 a month (₹1,700 batched).

### Step 5, server (live since 4 Dec 2026; write on open from 5 Dec 2026; D83)

**Decision D83 (4 Dec 2026, changes D12):** birth details and the computed chart are stored on the
server, in the person's own Supabase row, so readings are ready the moment the app opens and the
nightly run can use the Message Batches API at half price. Conditions: a plain consent line, a
"Delete my data" row in Settings and an updated privacy policy on sitara.today must all be live
before any real user's details are stored. People a user adds by hand are stored only on the phone (D62);
since 5 Dec 2026 the `person` function works out their day from details sent without a name, and stores nothing.
Plan with the options compared: https://claude.ai/artifact/X5YkGZkjfHSt8nZnH7LMyG .

**What is stored** (`supabase/0004_engine.sql`, row-level security on every table):

| Table | One row per | Holds | Who can read or write |
| --- | --- | --- | --- |
| `profiles` | person | first name, birth details (BirthInput), current city, consent time, chart (NatalChart); `notes_on` and `last_open_at` (`0008_on_open.sql`) | the person reads it and sets their details and `notes_on`; only the server writes the chart and `last_open_at` (column grants); changing birth details clears the chart so it is recomputed |
| `readings` | person and date | the reading JSON the app shows; status `template` or `written`; writer record | the person reads; only the server writes |
| `reading_memory` | person and date | good hour line and rotating lines shown that day (for the 7-day no-repeat rules) | server only |
| `engine_runs` | nightly batch | batch id, readings requested, written, kept as template, tokens, cost in US dollars | server only (monitoring) |
| `engine_events` | usage event | open, note tap, Tomorrow tab tap, edit or wait; days since the last open; wait in ms (`0008_on_open.sql`) | server only |
| `pending_readings` | batch request | the template a batch request was built from and its memory row, until `collect` checks the answer (`0008_on_open.sql`) | server only |

"Delete my data" in the app calls `delete_my_account()` (`supabase/0003_delete_account.sql`, from the
app thread), which deletes the auth user; every table above references `auth.users(id) on delete
cascade`, so the profile, readings and memory go with it, as do invites and friend links. The prompt sent to the AI writer contains only the day's facts and draft lines: no name,
birth details, chart or account id (see Step 4, "What the model never gets").

**How a day is made: write on open, never rewrite (Hitesh, 5 Dec 2026).** A reading is written
once and never changes after that, because a person who read tomorrow tonight must see the same
words tomorrow. Nothing is written for people who do not open the app.
1. The app saves the `profiles` row, then calls `refresh` (signed in) on every open. If today has no
   reading, `refresh` writes it with a live call. If it exists, nothing is written (no AI call). The
   Tomorrow tab calls `refresh` with `day: "tomorrow"` the same way. Writes use an insert that keeps
   the first row (`saveIfAbsent`: upsert with ignore duplicates), so two calls racing each other, or a
   live call racing the batch, can never replace a reading someone may have seen.
2. The one exception: after the person edits their birth details or city, `refresh` (with
   `source: "edit"`, or when it finds the chart cleared) deletes today's and later readings and their
   memory rows (`clearFrom`), then writes today again. Yesterday is kept.
3. Facts first: the engine's part (tone, good hour, day parts with their labels and bands, night)
   is ready before the AI call starts and is never touched by the writer. With `stream: true`,
   `refresh` sends it at once as the first NDJSON line (`factsOf`), and the written reading follows.
4. pg_cron calls `nightly` at 5 minutes past every hour. For each person whose city has just reached
   6pm, it writes tomorrow ahead, but only if they opened the app in the last 3 days, or the last 7
   with the daily note on (`batchEligible`, columns `last_open_at` and `notes_on`), and tomorrow has
   no reading yet. It builds the template (`makeReading`), stores it in `pending_readings` (keyed by
   the random request id) and sends all of them as one Message Batch at half price. No template is
   saved as a reading at this point, so the app never shows a draft that later changes.
5. pg_cron calls `collect` every 15 minutes. For each finished batch answer: if the person already
   got that day live (they tapped Tomorrow first), the answer is dropped; otherwise it is checked
   against its stored template (`checkOutput`) and saved. A failing, errored or expired answer gets a
   live retry (at most 10 per run), otherwise the template is saved as the final reading.
6. The app reads its own rows from `readings` (yesterday, today, tomorrow) and caches them.

**Usage events** (`engine_events`, server only, deleted with the account): every open and note tap
with whole days since the previous open, Tomorrow tab taps, edits, and how long a waited open took
(`wait_ms`, sent by the app on its next call). They exist to tune the 3 and 7 day windows and to see
how often people wait for a live write.

**Prompt caching (measured 5 Dec 2026).** The writer's system prompt (about 2,000 tokens, identical
for everyone) is sent as a cached block (`cache_control: ephemeral`, 5 minutes). A cache hit costs
about US$0.0038 per reading against US$0.0077 without caching (about 50 percent less); a miss costs
about US$0.0087 (13 percent more, the cache write). It pays whenever more than about 1 in 5 calls
hit. Batches hit almost always; live calls hit when opens cluster (for example after the daily
note). Every writer record stores `cache_read_tokens` and `cache_write_tokens`, and `engine_runs`
counts them, so the hit rate can be checked.

**Cost of write on open** (estimate, Sonnet 5.5): for 100 installs over 30 days with normal drop-off,
about ₹550 a month against about ₹1,350 when every person got today and tomorrow written each
night whether they opened or not. Inactive people cost nothing.

**The 10-second limit** (error plan decision 4, Hitesh 6 Dec 2026). On a live open, `writeLive` in
`supabase/functions/_shared/common.ts` races the writer against `WRITE_LIMIT_MS` (10 s), counted from
the moment the facts are sent to the phone. If the writer has not answered, the template version is
saved and sent, the late answer is dropped, and that day stays in template wording, because a
reading never changes once seen. Measured 6 Dec 2026: 20 Sonnet calls took 1.9 to 2.6 s (median 2.3);
a retry adds about 2.5 s, so the limit trips only in an outage or a hang. The writer returns the
whole reading after validation (it is not token-streamed), so "first text" and "reading ready" are
the same moment. Recorded as `slow_write` in `ops_events`. The nightly batch and `collect` retries
have no limit (nobody is waiting).

**Alerts** (approved by Hitesh 4 Dec 2026). The writer falls back to the template silently, so a
revoked key, an empty balance or an Anthropic outage would otherwise go unnoticed. `collect` runs
these checks every 15 minutes (`engine/src/server/alerts.ts`) and emails hello@sitara.today (which
forwards to the project Gmail) through Resend, at most once per problem per day (table
`alerts_sent`):
- `batch_failed`: a nightly batch could not be sent (also sent at once by `nightly` itself);
- `batch_slow`: a batch sent over 6 hours ago has not finished;
- `fallback_rate`: more than 10 percent of the last 24 hours' readings kept the template;
- `nothing_written`: no AI-written reading saved in 26 hours while people have charts (the
  schedules or functions have stopped);
- `api_error`: a live writer call failed on the API itself (401 or 403 key, billing, 5xx or 529).
Added in v0.9.6 (error plan, `opsProblems` and `noteProblem` in `alerts.ts`, counts from the
`ops_events` table of `supabase/0010_errors.sql`):
- `server_errors`: 5 or more server failures in 15 minutes;
- `app_error_<code>`: 20 or more of one app error code in an hour (from phones, unlinked);
- `slow_write`: 5 or more readings in an hour hit the 10-second template fallback;
- `usage_database`, `usage_storage`: 80% of the limits in `app_config`;
- `push_failed` (notify): more than 10% of a run's daily notes failed (at least 2).
Cost: ₹0 (Resend's free tier is 3,000 emails a month; alerts are a handful at most).

Every time zone reaches 6pm at one whole UTC hour (India's +5:30 at 12:30 UTC, picked up by the
13:05 run as 6:35pm), so one hourly job covers the world. Times always come from the person's
current city, never the phone.

**Secrets** (Supabase dashboard: Edge Functions, Secrets): `ANTHROPIC_API_KEY`, a new production key
named `sitara-production`, no expiry (an expired key would only show as silent template readings),
used only here (never the 30-day test key from the cloud environment); `CRON_SECRET`, a long random
string that pg_cron sends and the scheduled functions check; `RESEND_API_KEY` (sending access only)
and `ALERT_EMAIL` (hello@sitara.today) for alerts. The same two values go in the
database vault for `0005_schedules.sql` (`project_url`, `cron_secret`). The app only ever has the
publishable key.

**Checked so far (4 Dec 2026):** `npm test` covers the helpers under Node (`test/server.test.ts`: the
6pm and 9pm slots per time zone, 21 days of stored memory with no repeat, batch ids, batch answers
validated like live ones). `deno check` passes for all three functions with the import map, and the
engine runs under Deno 2.1 (a reading made end to end). Not yet run against the live project.

**Deploying** (needs the Supabase CLI and a login, so it runs on Hitesh's Mac, through a Remote
Control session when he says go). From the repo root:
1. In the SQL Editor run, in order: `0003_delete_account.sql` (app thread, if not run yet), then
   `supabase/0004_engine.sql`.
2. Resend, once: sign up at resend.com with the project Gmail, add the domain sitara.today, add
   the DNS records Resend shows (they sit on a `send` subdomain plus a DKIM record, so the existing
   Cloudflare email forwarding is untouched) in Cloudflare, DNS, wait for "Verified", then create an
   API key with sending access.
3. Set the secrets `ANTHROPIC_API_KEY`, `CRON_SECRET`, `RESEND_API_KEY` and `ALERT_EMAIL`
   (dashboard, Edge Functions, Secrets).
4. `sh engine/scripts/sync_supabase.sh`, then
   `supabase functions deploy refresh --import-map supabase/functions/import_map.json --project-ref kjnpvzagetqrtottsiql`
   and the same for `person` (JWT on, like refresh), and for `nightly` and `collect` with `--no-verify-jwt` added (they check the cron secret).
5. Run `supabase/0006_server_grants.sql` (gives the server role, service_role, access to the five
   engine tables; this project grants nothing by default, so without it every function fails with
   "permission denied"). Then add the two vault secrets with `select vault.create_secret(...)`
   (`project_url` and `cron_secret`, the second exactly equal to CRON_SECRET) and run
   `supabase/0005_schedules.sql`.
6. Test with a test account: save a profile, call `refresh`, read the `readings` row; then watch the
   next `engine_runs` row after the 6pm slot.
8. Only after the consent line, Delete my data and the privacy policy are live: the app starts
   syncing real users' details (app thread).

On the first `refresh` for a person (no readings yet), yesterday is also written with a live call in
the background after the answer (about US$0.009, once per person), so the Yesterday tab works from
the first open.

How the app calls the server (tables, `refresh`, readings, deletion): `docs/server-api.md`.

**People added by hand: `person` (5 Dec 2026, D100).** The app sends an added person's birth details
(no name) and current city. `person` builds their chart in memory, makes yesterday, today and
tomorrow with the template writer only (`personDays` in `engine/src/server/day.ts`: third person via
`thirdPerson`, `{name}` placeholders, no small thing) and the shared day with the caller (`pairDay`, using
`engine/src/pair.ts`), returns them and stores nothing. Cost: no AI call, so nothing per call.

How the shared day works (`sharedDay` in `pair.ts`, reusable for any two people):
- Parts: each of morning, afternoon and evening with both people's bands; `easy` when both are steady
  or better and neither part holds only a slow patch.
- Hour: the caller's horas from 07:30 to 20:00 are the slots. A slot is skipped if it touches either
  person's rahu kaal, yamaganda or gulika, or either person's Moon stretch is below steady. Each slot is
  scored for each person exactly as their own good hour is (`horaScore` in `rules.ts`: Moon valence,
  hora lord's friendship with their reference lord, headline-area karaka, a good choghadiya), using
  that person's own hora at that time. The slot with the best lower score of the two wins (ties go to
  the higher total); a slot where either score is below 0 never wins, so some days have no shared
  hour. Today's hour is only chosen from slots still ahead.
- The exact hour needs the other person's birth time (D62); with an unknown time only the parts come
  back. On a 30-day test with two exact charts a shared hour exists on most days.

- Words (1.0.3, `engine/src/paircontent.ts`, `docs/pair-view.md`): `pairDay` also returns `near` (same
  city now), `words` (what the hour suits from the hour's planet, the day together worked for both,
  good for you two from areas both score well on, easier another day from areas both score low on;
  any pair, never per person, never a topic, a call when apart) and `hour_theirs` (the hour on the
  other person's clock). `person` adds `hour_day` (the whole day's hour, for "Was 6 to 7pm") and
  drops each person's own band per part.

Planned later: push at the good hour
(FCM).

---

## 12. Running, testing and changing the engine

Requirements: Node.js 22 or later.

```
cd engine
npm install
npm test
```

You should see all tests pass and a line listing the worst time differences in seconds.

Try it by hand:

```
cd engine
node -e '
import("./src/natal.ts").then(async ({ buildNatal }) => {
  const { buildDaily } = await import("./src/daily.ts");
  const n = buildNatal({ user_id: "demo", date: "1993-04-17", time: "07:42", time_precision: "exact",
    place: { name: "Pune", lat: 18.52, lon: 73.857, tz: "Asia/Kolkata" } });
  console.log(n.moon, n.lagna);
  const d = buildDaily(n, "2026-12-04", { name: "Pune", lat: 18.52, lon: 73.857, tz: "Asia/Kolkata" });
  console.log(d.sun, d.personal);
});'
```

**Before changing anything:**
- Run the tests before and after. If a test fails, the change has altered a calculation that
  matched the reference.
- To add a test chart: add a row to `tools/api-eval/charts.csv`, rerun
  `tools/api-eval/vedic_baseline.py` (needs Python with `pyswisseph`), copy the new
  `baseline.json` into `engine/test/fixtures/`.
- **Rules and copy now live in `engine/src/rules.ts`, `content.ts` and `reading.ts`.** The Python
  `tools/make_readings.py` is superseded and kept only as history. After an intentional change to
  rules or copy, `test/reading.test.ts` will fail on purpose. Run `node scripts/make_readings.ts`,
  review the changed readings (git diff on `test/fixtures/readings/`), and commit them with the code.
  Copy changes need Hitesh's OK first (CLAUDE.md), and every line must pass the misread test
  (`docs/voice-guide.md`). After any copy or rules change run `node scripts/coherence_stats.ts`: the
  chain numbers must stay at 100% and the misread counts at 0.
- Rules v2 tools (7 Dec 2026): `RULES=v1 node scripts/backtest.ts` (or `v2`, the default) prints how
  often days read as slower; override cut-offs with `CAREFUL_BELOW`, `ROUGH_AT`, `SPLIT_JUMP`,
  `STRONG_FROM`, `BEGIN_FROM`. `node scripts/same_hour.ts` measures how often same-city people share
  the good hour. `node scripts/compare_engines.ts` reads 24 people with v1 and v2 for 3 to 9 Dec 2026
  and writes `/tmp/compare.json` (the source of the comparison doc).
- Update this document in the same commit as any change to behaviour, data shapes or conventions.
- No em dashes in code strings or docs (house rule).

---

## 13. Costs

| Item | Cost |
| --- | --- |
| Calculation library | Free (MIT licence) |
| Calculation compute | Effectively zero: a chart takes milliseconds |
| Astrology API | None (D61 removed the planned $19 a month) |
| Writer, Sonnet 5.5 (chosen, D82) | About $0.009 per reading: about ₹16,500 a month at 500 daily users, about ₹8,300 with the Batch API |
| Writer, Haiku 5.5 (fallback option if cost grows) | About $0.0007 per reading, about ₹1,300 a month at 500 daily users |
| Supabase | Free tier while building; Pro $25 a month at launch |

---

## 14. Known limits and open items

- The Bombay and Calcutta override values need a second source (D8). Other Indian cities with
  their own pre-1950s local time (for example Madras Time) are not in the table yet.
- Births before 1900 or far in the future are untested. astronomy-engine is accurate across
  centuries, but the IANA database is unreliable before about 1970 in many countries.
- Rules scores are the design doc's starting guesses. The backtest (section 11) shows the spread they
  produce; real use will tune them.
- The app is not wired to the engine yet; it reads mocks.
- Births at sea or with no IANA zone are not supported.
- Same-city people still share the identical good hour about 21 percent of the time (rules v2); a
  city has only about 6 candidate hours, so store and review copy must not promise unique hours.
- The rules v2 shadow score is stored but not yet compared with anything: it needs a Yesterday
  check-in analytics event (app change plus privacy line).

---

## 15. Where decisions are recorded

- Product decisions log (source of truth): https://claude.ai/artifact/2RwUaSZw56HJjbosanY6w1.
  Relevant entries: D80 (how often a day reads as slower), D6 (original plan to buy an API, replaced), D7 (Swiss Ephemeris licence), D8
  (validate conventions against a second reference), D9 and D31 (unknown birth time path), D11
  (bundled place list and IANA zones), D25 (free remedies only), D27 and D28 (lead with the Moon
  sign), D43 (morning or night question), D61 (own engine, no API), D62 (friend loop and shared
  hour).
- Engine plan: https://claude.ai/artifact/HaC6XWy2AeoHgM3zSozwsy
- Rules layer design: https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb
- Chart contract v1: `docs/chart-contract-v1.md`; reading shape: `docs/reading-contract-v0.md`
- Accuracy kit: `tools/api-eval/README.md`

---

## 16. Reusing the engine in another app

Hitesh wants the engine usable by other apps later (4 Dec 2026). It is built for that:

- **No Sitara code inside.** `engine/` imports nothing from `app/`, `tools/` or `supabase/`. The
  calculation files depend only on astronomy-engine; the Claude SDK and zod are used only by
  `writer/`. Steps 1 and 2 know nothing about Sitara's copy, screens or users;
  `user_id` is just a label passed through.
- **A small public surface.** Another app needs only these functions:
  `buildNatal(birth)`, `buildDaily(natal, date, city)`, `currentDasha(dasha, date)`,
  `localToUtc(...)`, and the lower level `siderealLon`, `siderealLagna`, `isRetro`, `describe`.
  Inputs and outputs are plain JSON (chart contract v1), so any language can consume them over HTTP.
- **Classical layers ready to reuse:** `gunaMilan` / `gunaMilanBothWays` (`guna.ts`) and
  `ashtakavargaOf` (`ashtakavarga.ts`) need only chart data and carry no Sitara copy.
- **Sitara-specific judgement stays in its own layer.** The rules (step 3) and writer (step 4) carry
  Sitara's voice and product choices. They live in separate files (`rules.ts`, `content.ts`, `reading.ts`, and later `writer/`) that
  depend on the calculation files, never the other way round, so another app can take steps 1 and 2
  alone and write its own rules.

**To extract it into its own package or repo:**

1. Copy `engine/src`, `engine/test`, `package.json` and `deno.json` into a new repository.
2. Rename the package (for example `@yourorg/vedic-engine`) and add an `index.ts` that exports the
   public functions above.
3. Keep the test fixtures; `npm test` proves the copy still matches Swiss Ephemeris.
4. Publish privately to npm or GitHub Packages, or import it straight from the repo in Deno.
5. Make Sitara depend on that package instead of the folder.

Licence note: astronomy-engine is MIT, which allows commercial use in any app as long as its
copyright notice is kept. Our own code is not open source unless Hitesh decides otherwise.
