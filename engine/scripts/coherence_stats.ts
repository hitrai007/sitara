// How often the day's theme ("Today leans towards money ...") is echoed anywhere below it, and how
// often the theme contradicts the area row for the same area. Run: node scripts/coherence_stats.ts [people] [days]
import { buildNatal } from "../src/natal.ts";
import { makeReading } from "../src/server/day.ts";
const N = Number(process.argv[2] ?? 200), D = Number(process.argv[3] ?? 60);
const C = [{ name: "Mumbai", lat: 18.975, lon: 72.8258, tz: "Asia/Kolkata" }, { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" }, { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" }, { name: "New York", lat: 40.7128, lon: -74.006, tz: "America/New_York" }];
let seed = 7; const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pad = (n: number) => String(n).padStart(2, "0");
const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);
const KW: Record<string, RegExp> = {
  money: /money|bill|spend|budget|accounts|paperwork|numbers|forms|sums|month|home|cost|purchase/i,
  work: /work|task|job|finish|email|paperwork|lead|routine|progress/i,
  love: /people|someone|family|friend|talk|conversation|relatives|close to you|together|love/i,
  health: /body|energy|walk|exercise|rest|routine|outside|pace|active/i,
  mind: /thought|plan|writ|decision|reflect|read|quiet|learning|music/i,
};
const t = { days: 0, inHour: 0, inParts: 0, inAreas: 0, anywhere: 0, conflict: 0 } as Record<string, number>;
const byArea: Record<string, { days: number; anywhere: number }> = {};
const examples: unknown[] = [];
for (let i = 0; i < N; i++) {
  const unknown = rnd() < 0.3, city = C[Math.floor(rnd() * C.length)];
  const natal = buildNatal({ user_id: `p${i}`, date: `${1960 + Math.floor(rnd() * 45)}-${pad(1 + Math.floor(rnd() * 12))}-${pad(1 + Math.floor(rnd() * 28))}`, place: city, time: unknown ? null : `${pad(Math.floor(rnd() * 24))}:${pad(Math.floor(rnd() * 60))}`, time_precision: unknown ? "unknown" : "exact" } as any);
  for (let k = 0; k < D; k++) {
    const day = addDays("2027-01-01", k);
    const r: any = (makeReading(natal, city, day, "A") as any).reading;
    const a = r.topic_area, h = r.home, re = KW[a];
    t.days++; byArea[a] ??= { days: 0, anywhere: 0 }; byArea[a].days++;
    const hour = re.test(h.window_lines?.best?.text ?? "") || re.test(h.summary ?? "");
    const parts = h.parts.some((p: any) => re.test(p.line));
    const areas = h.areas_now.some((x: any) => x.area === a || (a === "health" && x.area === "feel"));
    if (hour) t.inHour++; if (parts) t.inParts++; if (areas) t.inAreas++;
    if (hour || parts || areas) { t.anywhere++; byArea[a].anywhere++; }
    else if (examples.length < 4 && !unknown) examples.push({ day, theme: h.theme, summary: h.summary, parts: h.parts.map((p: any) => `${p.name} ${p.feel}: ${p.line}`), areas: h.areas_now.map((x: any) => `${x.name} ${x.word}: ${x.text}`) });
    if (h.areas_now.some((x: any) => x.area === a && !x.lean) && /good day|leans towards/i.test(h.theme)) t.conflict++;
  }
}
const pct = (x: number) => (100 * x / t.days).toFixed(1) + "%";
console.log(`days ${t.days}; theme echoed in hour/summary ${pct(t.inHour)}, in a day part ${pct(t.inParts)}, as an area row ${pct(t.inAreas)}, ANYWHERE ${pct(t.anywhere)}; theme vs its own area row pointing opposite ways ${pct(t.conflict)}`);
for (const [a, v] of Object.entries(byArea)) console.log(`  ${a}: ${v.days} days, echoed ${(100 * v.anywhere / v.days).toFixed(0)}%`);
console.log(JSON.stringify(examples, null, 1));
