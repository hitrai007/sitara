// End to end on our own engine: birth details to natal chart to day facts to readings.

import { test } from "node:test";
import assert from "node:assert/strict";
import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { buildReadings, clock } from "../src/reading.ts";

const days = (from: string, n: number) =>
  Array.from({ length: n }, (_, k) => new Date(Date.parse(from + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10));

const cases = [
  { label: "exact time, Pune", time: "07:42", precision: "exact", city: { name: "Pune", lat: 18.52, lon: 73.857, tz: "Asia/Kolkata" } },
  { label: "unknown time, London", time: null, precision: "unknown", city: { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" } },
  { label: "polar night, Tromso", time: "10:00", precision: "exact", city: { name: "Tromso", lat: 69.6492, lon: 18.9553, tz: "Europe/Oslo" } },
] as const;

for (const c of cases) {
  test(`pipeline runs for a week: ${c.label}`, () => {
    const natal = buildNatal({
      user_id: "t", date: "1990-06-15", time: c.time, time_precision: c.precision,
      place: { name: "Pune", lat: 18.52, lon: 73.857, tz: "Asia/Kolkata" },
    });
    const dailies = days("2027-12-18", 7).map((d) => buildDaily(natal, d, c.city));
    const rs = buildReadings(natal, dailies, "Sam");
    assert.equal(rs.length, 7);
    for (const r of rs) {
      const text = JSON.stringify(r);
      assert.ok(!text.includes("\u2014"), "no em dashes");
      assert.ok(!/undefined|NaN|null\./.test(text), `${r.date} has a broken string`);
      assert.ok(r.notification.length <= 110);
      assert.ok(r.home.areas_now.length <= 3);
      if (c.precision === "unknown") assert.equal(r.confidence, "low");
      // The push and the headline share the same hour.
      const best = r.home.window_lines.best;
      if (best && c.precision === "exact") {
        const t = clock(best.start);
        assert.ok(r.home.headline.includes(t) && r.notification.includes(t), `${r.date} headline and push share ${t}`);
      }
    }
    if (c.label.startsWith("polar")) assert.equal(rs[0].home.window_lines.best, null);
  });
}
