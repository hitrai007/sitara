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
      // Fable's audit (17 Dec 2026), approved by Hitesh: nothing later on the screen pulls against it.
      const screen = JSON.stringify(h) + r.notification;
      assert.ok(!/New starts|suit the time after|fresh day|Tonight is the best part|clearest|easiest stretch|This time,|could use/.test(screen), `${where}: ${screen.match(/New starts|suit the time after|fresh day|Tonight is the best part|clearest|easiest stretch|This time,|could use/)?.[0]}`);
      const RANKS: Record<string, number> = { rough: 0, careful: 1, steady: 2, good: 3, strong: 4 };
      const ORDER = ["morning", "afternoon", "evening"];
      const hp = h.parts.findIndex((x: { line: string }) => /a good time for /.test(x.line));
      const fromHour = hp >= 0 ? h.parts.slice(hp).filter((x: { id: string }) => ORDER.includes(x.id)) : [];
      if (/(lighter|easier) from/.test(h.headlines.before)) assert.ok(fromHour.every((x: { band: string }) => RANKS[x.band] >= 2), `${where}: lighter from, but slow after`);
      if (/easier from/.test(r.notification)) assert.ok(/(lighter|easier) from/.test(h.headlines.before), `${where}: push promises more than the headline`);
      if (/^A strong start/.test(h.headlines.before)) assert.ok(h.parts[0].band === "strong" && hp === 0, `${where}: strong start`);
      if ((r.brief.shown.feel ?? 0) <= 0) {
        assert.ok(!h.areas_now.some((a: { area: string; lean: boolean }) => a.area === "work" && a.lean && a.area !== h.areas_now[0].area), `${where}: keep going on a low day`);
      }
      assert.ok(h.areas_now.filter((a: { lean: boolean }) => !a.lean).length <= 2, `${where}: three go-easy rows`);
      const dayWhy = h.why_tagged.find((w: { tag: string }) => w.tag === "The day")?.text ?? "";
      assert.match(dayWhy, /That's why today is about /, where);
      assert.ok(!/(Tomorrow's hour|good hour)[^"]*"[^"]*Good for (a short rest|putting your feet)/.test(JSON.stringify(h.tomorrow ?? {})), where);
      const ny = (h.headlines.before + " " + h.theme).match(/not you|isn't you/g) ?? [];
      assert.ok(ny.length <= 1, `${where}: "not you" twice`);
      if (h.parts.some((x: { line: string }) => /slow patch/.test(x.line))) assert.ok(h.window_lines.avoid, `${where}: slow patch row missing`);
      assert.ok(!/(Short breaks|keep going|carry on)/.test(JSON.stringify(h.areas_evening)) || !/careful|rough/.test(h.parts.find((x: { id: string }) => x.id === "evening")?.band ?? ""), `${where}: daytime row on a slow evening`);
      assert.ok(!/(lighter|easier) from/.test(r.notification) || /(lighter|easier) from/.test(h.headlines.before), where);
      assert.ok(!/until tomorrow/.test(h.areas_now.map((a: { text: string }) => a.text).join(" ")), where);
      n++;
    }
  }
  assert.equal(n, 120);
});
