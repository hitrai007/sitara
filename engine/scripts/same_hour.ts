// How personal is the good hour's clock time? N exact-time people per city x D days: the share of
// same-city pairs who get the identical hour, and distinct hours per city per day. Compares rules
// v1 and v2 (7 Dec 2026 upgrade; the red-team review measured about 30% on v1).
// Run: node scripts/same_hour.ts [people per city=50] [days=30] [start=2027-01-04]

import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { scoreDay } from "../src/rules.ts";

const N = Number(process.argv[2] ?? 50), D = Number(process.argv[3] ?? 30), START = process.argv[4] ?? "2027-01-04";
const CITIES = [
  { name: "Mumbai", lat: 18.975, lon: 72.8258, tz: "Asia/Kolkata" },
  { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" },
  { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" },
  { name: "New York", lat: 40.7128, lon: -74.006, tz: "America/New_York" },
];
let seed = 7;
const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pad = (n: number) => String(n).padStart(2, "0");
const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);
const res: Record<string, { pairs: number; same: number; distinct: number; cityDays: number; friendly: number; n: number }> = {};
for (const rules of ["v1", "v2"] as const) res[rules] = { pairs: 0, same: 0, distinct: 0, cityDays: 0, friendly: 0, n: 0 };
for (const city of CITIES) {
  const people = Array.from({ length: N }, (_, i) => buildNatal({
    user_id: `${city.name}-${i}`, place: city, time_precision: "exact",
    date: `${1960 + Math.floor(rnd() * 45)}-${pad(1 + Math.floor(rnd() * 12))}-${pad(1 + Math.floor(rnd() * 28))}`,
    time: `${pad(Math.floor(rnd() * 24))}:${pad(Math.floor(rnd() * 60))}`,
  }));
  for (let k = 0; k < D; k++) {
    const day = addDays(START, k);
    const dailies = people.map((p) => buildDaily(p, day, city));
    for (const rules of ["v1", "v2"] as const) {
      const hours = people.map((p, i) => { const b = scoreDay(p, dailies[i], null, { rules }); if (b.friendly) res[rules].friendly++; res[rules].n++; return b.hour_start; });
      const r = res[rules];
      for (let i = 0; i < hours.length; i++) for (let j = i + 1; j < hours.length; j++) { r.pairs++; if (hours[i] && hours[i] === hours[j]) r.same++; }
      r.distinct += new Set(hours.filter(Boolean)).size; r.cityDays++;
    }
  }
}
for (const [rules, r] of Object.entries(res)) {
  console.log(`${rules}: same-city pairs with the identical hour ${(100 * r.same / r.pairs).toFixed(1)}% | distinct hours per city per day ${(r.distinct / r.cityDays).toFixed(1)} | hour gets a 'suits' line ${(100 * r.friendly / r.n).toFixed(1)}%`);
}
