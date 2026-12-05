# Sitara engine

The real chart engine (D61: no astrology API). TypeScript on [astronomy-engine](https://github.com/cosinekitty/astronomy)
2.1.19 (MIT). Runs unchanged in Node 22+ (type stripping) and in Supabase Edge Functions (Deno, via `deno.json`).
**Full guide (start here): `docs/ENGINE.md`**, written for a new developer with no astrology background.
Plan and design: https://claude.ai/artifact/HaC6XWy2AeoHgM3zSozwsy

## Status

| Step | What | State |
| --- | --- | --- |
| 1 | Natal chart (contract v1), Vimshottari dasha, birth time to UTC with overrides | built, 8 tests pass |
| 2 | Day facts (DailyContext): sunrise, horas, kaals, choghadiya, panchang, Moon change times | built, matches the 35 Swiss mocks |
| 3 | Rules v1 (`rules.ts`) and template writer (`reading.ts`), backtest (`scripts/backtest.ts`) | built, identical to all 35 approved readings |
| 4 | Writer (LLM), validator, blind test | |
| 5 | Supabase tables and edge functions | after Hitesh's go |

## Conventions (match tools/api-eval/vedic_baseline.py)

Lahiri ayanamsa (23.857092° at J2000 plus IAU 2006 precession), positions from the mean equinox
(nutation removed), mean node, whole-sign houses, 365.25-day dasha years. Polar lagna uses the
eastern-intersection rule, like Swiss Ephemeris.

## Accuracy (test/natal.test.ts against test/fixtures/baseline.json, Swiss Ephemeris 2.10.03)

- Moon under 3 arcseconds, other planets under 15, lagna under 60, on all 53 charts (Tromso included)
- 0 differences in sign, nakshatra, pada or retrograde flag
- Dasha balance within 0.001 years, every maha and antar date within 1 day
- UTC and DST flags identical

## Day facts (test/daily.test.ts against the 35 Swiss-generated mocks)

Sunrise and sunset use the disc centre with refraction (Sun centre at -34 arcminutes), within 23
seconds of Swiss. Moon nakshatra and sign change times within 6 seconds. Rahu Kaal, Yamaganda,
Gulika, Abhijit, all 24 horas and 16 choghadiyas, panchang names, transits, current dasha and tara
all match. No sunrise (polar) gives empty windows.

## Birth time handling

`time.ts` uses IANA history through `Intl` (same tzdata as Python zoneinfo), then an override table:
Bombay Time (+04:51) within 80 km of Mumbai before 1955, Calcutta Time (+05:53:20) within 80 km of
Kolkata before 1948, never during wartime IST+1 (+06:30, which IANA models). Overrides are flagged
`override_unconfirmed` until checked against a second reference (D8).

Unknown time: Moon at local noon, `planets.Moon` null, `lagna` null, `moon_sign_options` from the
whole local day, `dasha.reliable` false. A range (including the D43 morning or night answer) uses the
midpoint and keeps the lagna or Moon only when the whole range agrees.

## Rules and readings (test/reading.test.ts, test/pipeline.test.ts)

`scoreDay(natal, daily, yesterday)` gives a DayBrief (every decision, no English). `renderReading`
turns it into reading/v0 with the voice-guide templates; `buildReadings(natal, dailies, name)` does a
run of days with look-ahead and look-back. The output equals `mocks/readings/` for all 35 days.
Backtest: `node scripts/backtest.ts 1000 365` (about 15 minutes). Details in docs/ENGINE.md section 11.

## Run

```
cd engine && npm install && npm test
```
