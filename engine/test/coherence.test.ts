// The chain and the misread test (17 Dec 2026, docs/review/reading-lines-2026-12-17.md). A smaller
// run of scripts/coherence_stats.ts, kept as a test so no later change can break it quietly.
import { test } from "node:test";
import assert from "node:assert/strict";
import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { buildReadings } from "../src/reading.ts";
import { HOLD_BACK_SKIP, THEME_OFF } from "../src/content.ts";
import { AREA_USE } from "../src/reading.ts";

const BANNED = /\bleans? (inward, )?towards\b|\bpractical (side|things)\b|\bmoney day\b|\bgains?\b|\bluck\b|\bturning point\b/i;
const rowOf = (a: string) => (a === "health" || a === "mind" ? "feel" : a);
const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);

test("every reading tells one story: area row first, same direction, named in the good hour, no misread words", () => {
  const people = [
    { date: "1990-06-11", time: "14:20", place: { name: "Mumbai", lat: 19.076, lon: 72.8777, tz: "Asia/Kolkata" } },
    { date: "1985-02-03", time: "06:05", place: { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" } },
    { date: "1994-10-27", time: null, place: { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" } },
  ];
  let n = 0;
  for (const [i, p] of people.entries()) {
    // deno-lint-ignore no-explicit-any
    const natal = buildNatal({ user_id: `c${i}`, time_precision: p.time ? "exact" : "unknown", ...p } as any);
    const dailies = Array.from({ length: 40 }, (_, k) => buildDaily(natal, addDays("2027-02-01", k), p.place));
    // deno-lint-ignore no-explicit-any
    for (const r of buildReadings(natal, dailies, "Sam") as any[]) {
      const h = r.home, where = `${p.place.name} ${r.date}`;
      assert.equal(h.areas_now[0].area, rowOf(r.topic_area), where);
      assert.equal(h.areas_now[0].lean, r.theme_good, where);
      if (h.window_lines.best) assert.ok(h.parts.some((x: { line: string }) => / a good time for /.test(x.line)), where);
      assert.ok(!BANNED.test(JSON.stringify(h)), `${where}: ${JSON.stringify(h).match(BANNED)?.[0]}`);
      for (const a of [...h.areas_now, ...h.areas_evening]) assert.ok(a.lean || !/\bgood (day|time|evening)\b/i.test(a.text), `${where}: ${a.text}`);
      const hourText = [h.window_lines.best?.text ?? "", ...h.parts.map((x: { line: string }) => x.line)].join(" ");
      for (const k of Object.keys(HOLD_BACK_SKIP)) {
        if ((r.brief.shown[k] ?? 1) > 0) continue;
        for (const line of HOLD_BACK_SKIP[k]) assert.ok(!hourText.includes(line), `${where}: "${line}" on a ${k} hold-back day`);
      }
      for (const line of THEME_OFF[r.topic_area]?.[r.theme_good ? "good" : "hold"] ?? []) {
        assert.ok(!hourText.includes(line), `${where}: "${line}" points away from the day's ${r.topic_area} line`);
      }
      // Hold-back day: the hour's use is written for that direction (Hitesh, 17 Dec 2026: "household bills"
      // under "spend only on what you need" read as a clash).
      if (r.theme_good === false && h.window_lines.best) {
        assert.ok(AREA_USE[r.topic_area].hold.some((u: string) => hourText.includes(u)), `${where}: hold-back hour use ${h.window_lines.best.text}`);
      }
      assert.ok(!/until tomorrow/.test(h.areas_now.map((a: { text: string }) => a.text).join(" ")), where);
      n++;
    }
  }
  assert.equal(n, 120);
});
