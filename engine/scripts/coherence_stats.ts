// Coherence and misread checks across many template readings (15 Dec 2026, rewritten 17 Dec 2026 for
// the approved v2 lines, docs/review/reading-lines-2026-12-17.md).
//
// Before the 17 Dec change: the day's area had its own row in What moved today on 50.1% of days, and
// the line under the headline pointed the opposite way to that row on 14.9% (9,000 readings).
// The target now: every count below the first line is 100% or 0 as marked.
//
// Uses buildReadings (consecutive days, so carry-over "Today is still ..." days are included), the
// template writer only (no AI, no API key). Run: node scripts/coherence_stats.ts [people] [days]
import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { buildReadings } from "../src/reading.ts";
import { HOLD_BACK_SKIP, SMALL_HOLD_BACK_SKIP } from "../src/content.ts";

const N = Number(process.argv[2] ?? 150), D = Number(process.argv[3] ?? 60);
const C = [
  { name: "Mumbai", lat: 18.975, lon: 72.8258, tz: "Asia/Kolkata" }, { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" },
  { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" }, { name: "New York", lat: 40.7128, lon: -74.006, tz: "America/New_York" },
];
let seed = 7;
const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pad = (n: number) => String(n).padStart(2, "0");
const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);
const rowOf = (a: string) => (a === "health" || a === "mind" ? "feel" : a);
/** Words people read as something that will happen to them (misread test, question 1). */
const BANNED = /\bleans? (inward, )?towards\b|\bpractical (side|things)\b|\bmoney day\b|\bgains?\b|\bluck\b|\bturning point\b/i;

const t: Record<string, number> = {
  days: 0, carry: 0, rowFirst: 0, sameWay: 0, areaInGoodHourPart: 0, bestDays: 0,
  banned: 0, holdCalledGood: 0, skipHour: 0, skipSmall: 0, longPart: 0,
};
const examples: Record<string, unknown[]> = {};
const note = (k: string, x: unknown) => { (examples[k] ??= []).length < 3 && examples[k].push(x); };
let worstRepeat = 0, worstLine = "";
for (let i = 0; i < N; i++) {
  const unknown = rnd() < 0.3, city = C[Math.floor(rnd() * C.length)];
  // deno-lint-ignore no-explicit-any
  const natal = buildNatal({
    user_id: `p${i}`, date: `${1960 + Math.floor(rnd() * 45)}-${pad(1 + Math.floor(rnd() * 12))}-${pad(1 + Math.floor(rnd() * 28))}`,
    place: city, time: unknown ? null : `${pad(Math.floor(rnd() * 24))}:${pad(Math.floor(rnd() * 60))}`,
    time_precision: unknown ? "unknown" : "exact",
  } as any);
  const dailies = Array.from({ length: D }, (_, k) => buildDaily(natal, addDays("2027-01-01", k), city));
  const seen = new Map<string, number>();
  // deno-lint-ignore no-explicit-any
  for (const r of buildReadings(natal, dailies, "A") as any[]) {
    const h = r.home, area = r.topic_area, row = rowOf(area);
    t.days++;
    if (String(h.theme).startsWith("Today is still")) t.carry++;
    if (h.areas_now[0]?.area === row) t.rowFirst++; else note("rowFirst", { day: r.date, area, rows: h.areas_now.map((x: any) => x.area) });
    if (h.areas_now[0]?.lean === r.theme_good) t.sameWay++; else note("sameWay", { day: r.date, theme: h.theme, row: h.areas_now[0] });
    if (h.window_lines.best) {
      t.bestDays++;
      if (h.parts.some((p: any) => / a good time for /.test(p.line))) t.areaInGoodHourPart++;
      else note("areaInGoodHourPart", h.parts.map((p: any) => p.line));
    }
    const shown = JSON.stringify(h);
    if (BANNED.test(shown)) { t.banned++; note("banned", shown.match(new RegExp(".{40}" + BANNED.source + ".{20}", "i"))?.[0]); }
    for (const a of [...h.areas_now, ...h.areas_evening]) {
      if (!a.lean && /\bgood (day|time|evening)\b/i.test(a.text)) { t.holdCalledGood++; note("holdCalledGood", a); }
    }
    // A hold-back row's skipped hour uses never appear in the good hour or the part lines.
    const holdRows = Object.keys(HOLD_BACK_SKIP).filter((k) => {
      const v = r.brief?.shown?.[k];
      return typeof v === "number" && v <= 0;
    });
    const hourText = [h.window_lines.best?.text ?? "", ...h.parts.map((p: any) => p.line)].join(" ");
    for (const k of holdRows) for (const line of HOLD_BACK_SKIP[k]) if (hourText.includes(line)) { t.skipHour++; note("skipHour", { k, line }); }
    if (r.theme_good === false) for (const id of SMALL_HOLD_BACK_SKIP[area] ?? []) if (h.small_thing?.id === id) t.skipSmall++;
    for (const p of h.parts) if (p.line.length > 190) { t.longPart++; note("longPart", p.line); }
    for (const s of [h.theme, ...h.parts.map((p: any) => p.line), ...h.areas_now.map((a: any) => a.text)].join(" ").split(/(?<=\.)\s+/)) {
      const shape = s.replace(/\d{1,2}(:\d{2})?(am|pm)/g, "T");
      seen.set(shape, (seen.get(shape) ?? 0) + 1);
    }
  }
  for (const [k, v] of seen) if (v / D > worstRepeat) { worstRepeat = v / D; worstLine = k; }
}
const pct = (x: number, of = t.days) => (100 * x / of).toFixed(1) + "%";
console.log(`readings ${t.days} (${N} people x ${D} days), carry-over days ${pct(t.carry)}`);
console.log(`  day's area is the first What moved row: ${pct(t.rowFirst)}   (target 100%; was 50.1% as any row)`);
console.log(`  first row points the same way as the line under the headline: ${pct(t.sameWay)}   (target 100%; was 85.1%)`);
console.log(`  part holding the good hour names the day's area: ${pct(t.areaInGoodHourPart, t.bestDays)}   (target 100%)`);
console.log(`  banned misread words on the main screen: ${t.banned}   (target 0)`);
console.log(`  hold-back row called good: ${t.holdCalledGood}   (target 0)`);
console.log(`  skipped hour use shown on its hold-back day: ${t.skipHour}; skipped small thing: ${t.skipSmall}   (target 0)`);
console.log(`  day-part lines over 190 characters: ${t.longPart}`);
console.log(`  most repeated sentence for one person: shown on ${(100 * worstRepeat).toFixed(0)}% of days: "${worstLine}"`);
if (Object.keys(examples).length) console.log(JSON.stringify(examples, null, 1));
