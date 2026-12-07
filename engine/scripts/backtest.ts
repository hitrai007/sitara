// Backtest of rules v1: N synthetic people x D days, real engine end to end (natal, daily, rules).
// Reports how often each kind of day happens, so the starting scores can be tuned.
// Run: node scripts/backtest.ts [people=1000] [days=365] [start=2027-01-01]

import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { type RulesVersion, scoreDay, TUNING, tuningFor, type PrevDay } from "../src/rules.ts";

// Optional overrides to try new cut-offs, e.g. CAREFUL_BELOW=-2 SPLIT_JUMP=5 node scripts/backtest.ts
if (process.env.CAREFUL_BELOW) TUNING.careful_below = Number(process.env.CAREFUL_BELOW);
if (process.env.ROUGH_AT) TUNING.rough_at_or_below = Number(process.env.ROUGH_AT);
if (process.env.SPLIT_JUMP) TUNING.split_jump = Number(process.env.SPLIT_JUMP);
if (process.env.STRONG_FROM) TUNING.strong_from = Number(process.env.STRONG_FROM);
if (process.env.BEGIN_FROM) TUNING.begin_from = Number(process.env.BEGIN_FROM);
// RULES=v1 runs the old rules (7 Dec 2026 upgrade), to compare against the default v2.
const RULES = (process.env.RULES ?? "v2") as RulesVersion;

const N = Number(process.argv[2] ?? 1000), D = Number(process.argv[3] ?? 365);
const START = process.argv[4] ?? "2027-01-01";
const CITIES = [
  { name: "Mumbai", lat: 18.975, lon: 72.8258, tz: "Asia/Kolkata" },
  { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" },
  { name: "Bengaluru", lat: 12.9716, lon: 77.5946, tz: "Asia/Kolkata" },
  { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" },
  { name: "New York", lat: 40.7128, lon: -74.006, tz: "America/New_York" },
  { name: "San Francisco", lat: 37.7749, lon: -122.4194, tz: "America/Los_Angeles" },
];
// Seeded random so runs are repeatable.
let seed = 42;
const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pad = (n: number) => String(n).padStart(2, "0");
const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);

const count: Record<string, Record<string, number>> = { tone: {}, headline_area: {}, start_flag: {}, best_lord: {}, part_of_day: {} };
const inc = (k: string, v: string) => (count[k][v] = (count[k][v] ?? 0) + 1);
const suitsCount: Record<string, number> = {};
let suitsRepeat7 = 0, suitsDays = 0;
let days = 0, hard = 0, noBest = 0, friendly = 0, avoid = 0, night = 0, sameArea = 0, sameSmallPlanets = 0;
const hardRuns: number[] = [];
const t0 = Date.now();
for (let i = 0; i < N; i++) {
  const year = 1960 + Math.floor(rnd() * 45);
  const date = `${year}-${pad(1 + Math.floor(rnd() * 12))}-${pad(1 + Math.floor(rnd() * 28))}`;
  const unknown = rnd() < 0.3;
  const birthCity = CITIES[Math.floor(rnd() * CITIES.length)];
  const city = CITIES[Math.floor(rnd() * CITIES.length)];
  const natal = buildNatal({
    user_id: `p${i}`, date, place: birthCity,
    time: unknown ? null : `${pad(Math.floor(rnd() * 24))}:${pad(Math.floor(rnd() * 60))}`,
    time_precision: unknown ? "unknown" : "exact",
  });
  let prev: PrevDay | null = null, run = 0, prevRem = "";
  const recent: string[] = [];
  for (let k = 0; k < D; k++) {
    const day = addDays(START, k);
    const b = scoreDay(natal, buildDaily(natal, day, city), prev, { rules: RULES });
    days++;
    inc("tone", b.tone); inc("headline_area", b.headline_area); inc("start_flag", b.start_flag);
    if (b.best) { inc("best_lord", b.best.lord); inc("part_of_day", b.part_of_day); } else noBest++;
    if (b.friendly) friendly++;
    if (b.avoid) avoid++;
    if (b.night_event) night++;
    if (prev && prev.headline_area === b.headline_area) sameArea++;
    const sp = b.small_planets.join();
    if (sp === prevRem) sameSmallPlanets++;
    prevRem = sp;
    if (b.hard) { hard++; run++; } else if (run) { hardRuns.push(run); run = 0; }
    if (b.suits) {
      suitsDays++;
      suitsCount[b.suits] = (suitsCount[b.suits] ?? 0) + 1;
      if (recent.slice(-7).includes(b.suits)) suitsRepeat7++;
      recent.push(b.suits);
    }
    prev = { headline_area: b.headline_area, hard: b.hard, tone: b.tone, recent_suits: recent.slice(-7) };
  }
  if (run) hardRuns.push(run);
}
const pct = (x: number) => `${((100 * x) / days).toFixed(1)}%`;
const dist = (o: Record<string, number>) => Object.entries(o).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${pct(v)}`).join(", ");
const runHist: Record<number, number> = {};
for (const r of hardRuns) runHist[Math.min(r, 5)] = (runHist[Math.min(r, 5)] ?? 0) + 1;
console.log(JSON.stringify({ rules: RULES, tuning: tuningFor(RULES), people: N, days_each: D, start: START, person_days: days, seconds: (Date.now() - t0) / 1000 }));
console.log("tone:", dist(count.tone));
console.log("hard days:", pct(hard), "| hard runs (length: count, 5 = 5+):", JSON.stringify(runHist), "| longest:", Math.max(...hardRuns));
console.log("headline area:", dist(count.headline_area));
console.log("same headline area as yesterday:", pct(sameArea), "| same small-thing planets as yesterday:", pct(sameSmallPlanets));
console.log("start flag:", dist(count.start_flag));
console.log("best hour found:", pct(days - noBest), "| hour lord friendly (gets a 'suits' line):", pct(friendly));
console.log("best hour part of day:", dist(count.part_of_day));
console.log("best hour lord:", dist(count.best_lord));
console.log("Rahu Kaal shown as leave-empty:", pct(avoid), "| night event shown:", pct(night));
const topSuits = Object.entries(suitsCount).sort((a, b) => b[1] - a[1]);
console.log("good-hour lines used:", topSuits.length, "| repeated within 7 days:", `${((100 * suitsRepeat7) / suitsDays).toFixed(1)}%`,
  "| most common:", topSuits.slice(0, 3).map(([k, v]) => `"${k}" ${((100 * v) / suitsDays).toFixed(1)}%`).join(", "));
