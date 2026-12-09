// Good hour lines: time-of-day tags are respected and no line repeats within 7 days.

import { test } from "node:test";
import assert from "node:assert/strict";
import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { scoreDay, type PrevDay } from "../src/rules.ts";
import { HOUR_LINES, lineText, lineWhen } from "../src/content.ts";

const tag = new Map<string, string | null>();
for (const L of Object.values(HOUR_LINES)) {
  for (const l of [...Object.values(L.theme), ...L.general, ...L.situations]) tag.set(lineText(l), lineWhen(l));
}

test("good hour lines fit the time of day and never repeat within 7 days (London, 120 winter days)", () => {
  const natal = buildNatal({
    user_id: "t", date: "1988-02-20", time: "05:15", time_precision: "exact",
    place: { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" },
  });
  const city = { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" };
  const recent: string[] = [];
  let prev: PrevDay | null = null, checked = 0;
  for (let k = 0; k < 120; k++) {
    const date = new Date(Date.parse("2027-10-01T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);
    const daily = buildDaily(natal, date, city);
    const b = scoreDay(natal, daily, prev);
    if (b.suits && b.best) {
      const w = tag.get(b.suits);
      assert.ok(w !== undefined, `unknown line ${b.suits}`);
      if (w === "day") assert.ok(Date.parse(b.best.start) < Date.parse(daily.sun.sunset), `${date} day line after sunset`);
      if (w === "evening") assert.ok(Number(b.best.start.slice(11, 13)) >= 16, `${date} evening line before 4pm`);
      assert.ok(!recent.slice(-7).includes(b.suits), `${date} repeats ${b.suits}`);
      recent.push(b.suits);
      checked++;
    }
    prev = { headline_area: b.headline_area, hard: b.hard, tone: b.tone, recent_suits: recent.slice(-7) };
  }
  assert.ok(checked > 60);
});

test("good hour lines: errands, shopping and new people are daytime only; no hard exercise (9 Dec 2026 review)", () => {
  const all = Object.values(HOUR_LINES).flatMap((h) => [...Object.values(h.theme), ...h.general, ...h.situations]);
  for (const l of all) {
    const t = lineText(l);
    if (/\b(errands|groceries|shopping|new people|queues|outdoors)\b/i.test(t)) assert.equal(lineWhen(l), "day", t);
    assert.ok(!/\b(hard workout|brisk|strangers?)\b|—/i.test(t), t);
  }
});
