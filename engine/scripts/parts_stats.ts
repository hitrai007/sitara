// How often the three day parts share one label, and how often a part's label contradicts its
// stuck stretch (has_rk) or good hour (has_best). Run: node scripts/parts_stats.ts [people] [days]
import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { scoreDay } from "../src/rules.ts";
import { makeReading } from "../src/server/day.ts";
const N = Number(process.argv[2] ?? 300), D = Number(process.argv[3] ?? 120);
const C = [{ name: "Mumbai", lat: 18.975, lon: 72.8258, tz: "Asia/Kolkata" }, { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" }, { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" }, { name: "New York", lat: 40.7128, lon: -74.006, tz: "America/New_York" }];
let seed = 7; const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pad = (n: number) => String(n).padStart(2, "0");
const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);
const s = { known: { days: 0, same: 0, sameSteady: 0 }, unknown: { days: 0, same: 0, sameSteady: 0 } } as any;
let rkUpbeat = 0, rkParts = 0, bestPlain = 0, bestParts = 0;
for (let i = 0; i < N; i++) {
  const unknown = rnd() < 0.3, city = C[Math.floor(rnd() * C.length)];
  const natal = buildNatal({ user_id: `p${i}`, date: `${1960 + Math.floor(rnd() * 45)}-${pad(1 + Math.floor(rnd() * 12))}-${pad(1 + Math.floor(rnd() * 28))}`, place: city, time: unknown ? null : `${pad(Math.floor(rnd() * 24))}:${pad(Math.floor(rnd() * 60))}`, time_precision: unknown ? "unknown" : "exact" } as any);
  for (let k = 0; k < D; k++) {
    const day = addDays("2027-01-01", k);
    const b: any = scoreDay(natal, buildDaily(natal, day, city));
    const g = s[unknown ? "unknown" : "known"]; g.days++;
    const feels = (makeReading(natal, city, day, "A") as any).reading.home.parts.filter((p: any) => p.id !== "night").map((p: any) => p.feel);
    if (new Set(feels).size === 1) { g.same++; if (feels[0] === "Even") g.sameSteady++; }
    for (const p of b.parts) {
      if (p.has_rk) { rkParts++; if (p.band === "good" || p.band === "strong") rkUpbeat++; }
      if (p.has_best) { bestParts++; if (p.band === "steady" || p.band === "careful" || p.band === "rough") bestPlain++; }
    }
  }
}
const pct = (a: number, b: number) => (100 * a / b).toFixed(1) + "%";
for (const k of ["known", "unknown"]) console.log(k, "all three same:", pct(s[k].same, s[k].days), " all three Even:", pct(s[k].sameSteady, s[k].days));
console.log("stuck stretch inside a Clear/Easy part:", pct(rkUpbeat, rkParts));
console.log("good hour inside an Even/Slow part:", pct(bestPlain, bestParts));
