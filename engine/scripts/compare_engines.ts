// Old vs new engine, side by side (7 Dec 2026 upgrade, rules v1 vs v2). 24 made-up but realistic
// people in 8 cities, 16 with exact birth times and 8 without, each read for a week so the
// anti-repetition memory behaves as in real use; the last day is compared. Both sides use the
// template writer, so every difference comes from the rules, not from the AI's wording.
// Writes compare.json (everything) for the comparison doc.
// Run: node scripts/compare_engines.ts [day=2026-12-09] [out=/tmp/compare.json]

import { writeFileSync } from "node:fs";
import { buildNatal, type TimePrecision } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { buildReadings } from "../src/reading.ts";

const DAY = process.argv[2] ?? "2026-12-09";
const OUT = process.argv[3] ?? "/tmp/compare.json";
const C = {
  Mumbai: { name: "Mumbai", lat: 19.076, lon: 72.8777, tz: "Asia/Kolkata" },
  Delhi: { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" },
  Bengaluru: { name: "Bengaluru", lat: 12.9716, lon: 77.5946, tz: "Asia/Kolkata" },
  Pune: { name: "Pune", lat: 18.5204, lon: 73.8567, tz: "Asia/Kolkata" },
  Jaipur: { name: "Jaipur", lat: 26.9124, lon: 75.7873, tz: "Asia/Kolkata" },
  London: { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" },
  "New York": { name: "New York", lat: 40.7128, lon: -74.006, tz: "America/New_York" },
  "San Francisco": { name: "San Francisco", lat: 37.7749, lon: -122.4194, tz: "America/Los_Angeles" },
  Kolkata: { name: "Kolkata", lat: 22.5726, lon: 88.3639, tz: "Asia/Kolkata" },
  Chennai: { name: "Chennai", lat: 13.0827, lon: 80.2707, tz: "Asia/Kolkata" },
  Manchester: { name: "Manchester", lat: 53.4808, lon: -2.2426, tz: "Europe/London" },
  Chicago: { name: "Chicago", lat: 41.8781, lon: -87.6298, tz: "America/Chicago" },
};
type CityName = keyof typeof C;
// name, birth date, birth time (null = unknown), birth city, current city
const PEOPLE: [string, string, string | null, CityName, CityName][] = [
  ["Aarav", "1991-03-14", "07:45", "Mumbai", "Mumbai"],
  ["Ishita", "1988-11-02", "22:10", "Pune", "Mumbai"],
  ["Kabir", "1996-06-21", null, "Mumbai", "Mumbai"],
  ["Neha", "1984-01-29", "05:30", "Delhi", "Delhi"],
  ["Rohit", "1979-08-17", "13:05", "Jaipur", "Delhi"],
  ["Simran", "2001-04-09", null, "Delhi", "Delhi"],
  ["Ananya", "1993-09-05", "11:20", "Chennai", "Bengaluru"],
  ["Vikram", "1986-12-24", "18:40", "Bengaluru", "Bengaluru"],
  ["Meghna", "1998-02-15", null, "Kolkata", "Bengaluru"],
  ["Siddharth", "1990-07-30", "03:15", "Pune", "Pune"],
  ["Pooja", "1975-05-11", "16:50", "Mumbai", "Pune"],
  ["Arjun", "1999-10-19", null, "Pune", "Pune"],
  ["Riya", "1994-12-01", "09:00", "Jaipur", "Jaipur"],
  ["Manish", "1969-03-03", "20:25", "Delhi", "Jaipur"],
  ["Tanvi", "1987-08-08", null, "Jaipur", "Jaipur"],
  ["Oliver", "1985-04-22", "14:35", "London", "London"],
  ["Priya", "1992-01-16", "06:55", "Delhi", "London"],
  ["Emma", "1997-09-27", null, "Manchester", "London"],
  ["Daniel", "1982-06-04", "23:50", "New York", "New York"],
  ["Sana", "1995-11-13", "10:15", "Mumbai", "New York"],
  ["Michael", "1971-02-08", null, "Chicago", "New York"],
  ["Rahul", "1989-05-26", "12:40", "Bengaluru", "San Francisco"],
  ["Jessica", "1993-03-31", "17:20", "San Francisco", "San Francisco"],
  ["Kevin", "1980-10-10", null, "San Francisco", "San Francisco"],
];

const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);
const days = Array.from({ length: 7 }, (_, k) => addDays(DAY, k - 6));

// deno-lint-ignore no-explicit-any
const side = (r: any) => {
  const h = r.home, b = r.brief;
  return {
    tone: r.tone, hard: r.hard, headline: h.headline, summary: h.summary,
    parts: h.parts.map((p: { name: string; feel: string; line: string }) => ({ name: p.name, feel: p.feel, line: p.line })),
    hour: h.window_lines.best ? { start: h.window_lines.best.start, end: h.window_lines.best.end, text: h.window_lines.best.text } : null,
    hour_lord: b.best?.lord ?? null,
    small: h.small_thing ? { text: h.small_thing.text, planet: h.small_thing.planet, why: h.small_thing.why } : null,
    why: h.why_tagged,
    brief: {
      v_day: Math.round(b.v_day * 100) / 100, topic_area: b.topic_area, headline_area: b.headline_area,
      friendly_to: b.friendly_to ?? null, chapter: b.chapter ?? null, small_planets: b.small_planets,
      gochara: b.personal?.gochara ?? null, fast: b.personal?.fast ?? null, slow: b.personal?.slow ?? null,
      dignity_hour: b.personal && b.best ? b.personal.dignity[b.best.lord] ?? null : null,
    },
    week_tones: [] as string[],
  };
};

const out = PEOPLE.map(([name, date, time, birthCity, city], i) => {
  const precision: TimePrecision = time ? "exact" : "unknown";
  const natal = buildNatal({ user_id: `cmp-${i + 1}`, date, time, time_precision: precision, place: C[birthCity] });
  const dailies = days.map((d) => buildDaily(natal, d, C[city]));
  const v1 = buildReadings(natal, dailies, name, null, [], [], { india: C[city].tz === "Asia/Kolkata", startedOn: "2026-11-01" }, { rules: "v1" });
  const v2 = buildReadings(natal, dailies, name, null, [], [], { india: C[city].tz === "Asia/Kolkata", startedOn: "2026-11-01" }, { rules: "v2" });
  const a = side(v1[6]), b = side(v2[6]);
  a.week_tones = v1.map((r) => r.tone); b.week_tones = v2.map((r) => r.tone);
  return {
    n: i + 1, name, born: `${date} ${time ?? "(time unknown)"}, ${birthCity}`, city, known: !!time,
    moon_sign: natal.moon.sign, moon_options: natal.moon_sign_options, lagna: natal.lagna?.sign ?? null,
    old: a, new: b,
  };
});
writeFileSync(OUT, JSON.stringify({ day: DAY, people: out }, null, 1));
console.log(`wrote ${out.length} people to ${OUT}`);
