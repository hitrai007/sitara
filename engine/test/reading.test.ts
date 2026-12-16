// Rules v1 + template writer against the approved reading mocks (mocks/readings, made by
// tools/make_readings.py from the same chart mocks). Identical output proves the TypeScript port.

import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { buildReadings } from "../src/reading.ts";

const dir = (d: string) => new URL(`./fixtures/${d}/`, import.meta.url);
const read = (d: string, f: string) => JSON.parse(readFileSync(new URL(f, dir(d)), "utf8"));
const NAMES: Record<string, string> = { u_asha: "Asha", u_rohan: "Rohan", u_meera: "Meera", u_james: "James", u_priya: "Priya" };

test("readings match the approved mocks for 5 people x 7 days", () => {
  let n = 0;
  for (const uid of Object.keys(NAMES)) {
    const natal = read("mocks", `natal_${uid}.json`);
    const files = readdirSync(dir("mocks")).filter((f) => f.startsWith(`daily_${uid}_`)).sort();
    // The approved mocks freeze rules v1 (the v2 changes are checked in test/personal.test.ts).
    const ours = buildReadings(natal, files.map((f) => read("mocks", f)), NAMES[uid], null, [], [], {}, { rules: "v1" });
    ours.forEach((r) => {
      const want = read("readings", `reading_${uid}_${r.date}.json`);
      delete want.generator; delete r.generator;
      assert.deepEqual(JSON.parse(JSON.stringify(r)), want, `${uid} ${r.date}`);
      n++;
    });
  }
  assert.equal(n, 35);
});

test("rotating lines never repeat within 7 days when the pool allows, and never twice in one reading", async () => {
  const { buildNatal } = await import("../src/natal.ts");
  const { buildDaily } = await import("../src/daily.ts");
  const { POOLS } = await import("../src/reading.ts");
  const natal = buildNatal({
    user_id: "t", date: "1990-06-11", time: "14:20", time_precision: "exact",
    place: { name: "Mumbai", lat: 19.076, lon: 72.8777, tz: "Asia/Kolkata" },
  });
  const city = { name: "Pune", lat: 18.5204, lon: 73.8567, tz: "Asia/Kolkata" };
  const dailies = Array.from({ length: 60 }, (_, k) =>
    buildDaily(natal, new Date(Date.parse("2027-01-01T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10), city));
  const rs = buildReadings(natal, dailies, "Sam");
  const poolOf = new Map<string, string>();
  for (const [name, lines] of Object.entries(POOLS)) for (const l of lines) poolOf.set(l, name);
  rs.forEach((r, i) => {
    assert.equal(new Set(r.lines_used).size, r.lines_used.length, `${r.date} same line twice`);
    const before = rs.slice(Math.max(0, i - 7), i).flatMap((x) => x.lines_used);
    for (const l of r.lines_used) {
      // The chapter line (rules v2) is a marker, not a pool line: at most once in 3 days.
      if (l === "why:chapter") {
        assert.ok(!rs.slice(Math.max(0, i - 2), i).some((x) => x.lines_used.includes(l)), `${r.date} chapter line twice in 3 days`);
        continue;
      }
      const pool = poolOf.get(l)!;
      const usedOfPool = new Set(before.filter((x) => poolOf.get(x) === pool));
      // A repeat is allowed only when every line in that pool was shown in the last 7 days.
      if (before.includes(l)) assert.ok(usedOfPool.size >= POOLS[pool].length - 1, `${r.date} repeats "${l}" too early`);
    }
    assert.ok(r.notification.length <= 90, `${r.date} push ${r.notification.length}`);
  });
});

test("no contradictions inside a reading (Grok round 2 review)", () => {
  const rd = new URL("./fixtures/readings/", import.meta.url);
  const toMin = (c: string) => { const m = c.match(/(\d+)(?::(\d\d))?(am|pm)/)!; return (Number(m[1]) % 12 + (m[3] === "pm" ? 12 : 0)) * 60 + Number(m[2] ?? 0); };
  for (const f of readdirSync(rd)) {
    const r = JSON.parse(readFileSync(new URL(f, rd), "utf8"));
    for (const p of r.home.parts) {
      const stuck = p.line.match(/slow patch from (\S+) to (\S+?)[.,]/);
      const clear = p.line.match(/clearest part of the day from (\S+?)\./);
      if (stuck && clear) assert.ok(!(toMin(clear[1]) >= toMin(stuck[1]) && toMin(clear[1]) < toMin(stuck[2])), `${f}: clearest inside stuck`);
      if (clear) assert.ok(!/slow start/i.test(p.line), `${f}: clearest part next to slow start`);
    }
    if (/slow start|heavy start/i.test(r.home.headline)) assert.ok(!["Easy", "Clear and bright"].includes(r.home.parts[0].feel), `${f}: slow headline over easy morning`);
    assert.ok(!/clearing the air/.test(JSON.stringify(r)), `${f}: clearing the air`);
    // Dumb-proof review, 9 Dec 2026: one name for Rahu kaal ("slow patch"), no "Otherwise" with nothing to point at.
    assert.ok(!/stuck stretch|Otherwise,|Leave empty|in the tank|pays off|loose ends/i.test(JSON.stringify(r.home)), `${f}: retired wording`);
  }
});

test("evening and afternoon headlines agree with the rows shown (v0.9.7)", async () => {
  // Hitesh, 6 Dec 2026: "An even evening." above an Evening row reading "A slow patch". The headlines
  // must take their mood from the shown part, and name the stuck stretch when that part holds it.
  const { buildNatal } = await import("../src/natal.ts");
  const { buildDaily } = await import("../src/daily.ts");
  const people = [
    { date: "1990-06-11", time: "14:20", place: { name: "Mumbai", lat: 19.076, lon: 72.8777, tz: "Asia/Kolkata" } },
    { date: "1985-02-03", time: "06:05", place: { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" } },
    { date: "1994-10-27", time: "21:40", place: { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" } },
  ];
  const cities = [
    { name: "Pune", lat: 18.5204, lon: 73.8567, tz: "Asia/Kolkata" },
    { name: "New York", lat: 40.7128, lon: -74.006, tz: "America/New_York" },
  ];
  const easy = /bright|easy|warm|relaxed|comfortable|lively|energy left|keeps its pace|good evening|strong|momentum/i;
  let checked = 0, patches = 0;
  for (const [i, p] of people.entries()) {
    const natal = buildNatal({ user_id: `a${i}`, time_precision: "exact", ...p });
    for (const city of cities) {
      const dailies = Array.from({ length: 45 }, (_, k) =>
        buildDaily(natal, new Date(Date.parse("2026-12-01T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10), city));
      for (const r of buildReadings(natal, dailies, "Sam")) {
        const h = r.home.headlines;
        for (const [id, text] of [["evening", h.after], ["afternoon", h.after_day]] as const) {
          const part = r.home.parts.find((x: { id: string }) => x.id === id)!;
          const slowRow = /slow patch|patchy|then slow|slow, then/i.test(part.feel);
          const where = `${r.date} ${city.name} ${id}: "${text}" vs row "${part.feel}"`;
          if (/slow patch/i.test(part.feel)) assert.match(text, /slow patch|slow|low/i, where);
          if (easy.test(text) && !/slow patch/.test(text)) assert.ok(["good", "strong"].includes(part.band), where);
          if (/slow patch/.test(text)) { assert.ok(slowRow, where); patches++; }
          checked++;
        }
        if (/best of it/.test(r.home.unders.after)) {
          const eve = r.home.parts.find((x: { id: string }) => x.id === "evening")!;
          assert.ok(["good", "strong"].includes(eve.band) && !/slow patch/i.test(eve.feel), `${r.date} under`);
        }
      }
    }
  }
  assert.ok(checked >= 500 && patches > 0, `checked ${checked}, patches ${patches}`);
});
