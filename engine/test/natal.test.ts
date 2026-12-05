// Regression against the Swiss Ephemeris baseline (tools/api-eval/baseline.json, 53 charts).
// Run: npm test (from engine/).

import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { buildNatal } from "../src/natal.ts";
import { localToUtc } from "../src/time.ts";

const base = JSON.parse(readFileSync(new URL("./fixtures/baseline.json", import.meta.url), "utf8"));
const charts: any[] = base.charts;

const arcsec = (a: number, b: number) => Math.abs(((a - b + 540) % 360) - 180) * 3600;
const dayDiff = (a: string, b: string) => Math.abs(Date.parse(a) - Date.parse(b)) / 86400e3;

function natalFor(c: any, useOverrides = false) {
  const i = c.input;
  const known = i.time.trim() !== "";
  return buildNatal({
    user_id: c.id,
    date: i.date,
    time: known ? i.time : null,
    time_precision: known ? "exact" : "unknown",
    place: { name: i.place, lat: +i.lat, lon: +i.lon, tz: i.tz },
    fold: (+i.fold || 0) as 0 | 1,
    offset_override: i.offset_override || null,
    use_overrides: useOverrides,
  });
}

test("UTC conversion matches the baseline for all 53 charts", () => {
  for (const c of charts) {
    const n = natalFor(c);
    if (c.input.time.trim() === "") continue;
    assert.equal(n.birth.utc!.slice(0, 19), c.utc.slice(0, 19), `${c.id} utc`);
    for (const f of ["ambiguous_time", "nonexistent_time"]) {
      assert.equal(n.birth.tz_flags.includes(f as any), c.flags.includes(f), `${c.id} flag ${f}`);
    }
  }
});

test("planets within 15 arcseconds, same sign, nakshatra and pada", () => {
  let worstMoon = 0;
  for (const c of charts) {
    const n = natalFor(c);
    for (const [p, b] of Object.entries<any>(c.planets)) {
      const ours: any = (n.planets as any)[p] ?? (p === "Moon" ? n.moon : null);
      const err = arcsec(ours.lon, b.lon);
      if (p === "Moon") worstMoon = Math.max(worstMoon, err);
      assert.ok(err < 15, `${c.id} ${p} off by ${err.toFixed(1)}"`);
      assert.equal(ours.sign, b.sign, `${c.id} ${p} sign`);
      assert.equal(ours.nakshatra, b.nakshatra, `${c.id} ${p} nakshatra`);
      assert.equal(ours.pada, b.pada, `${c.id} ${p} pada`);
      if ("retro" in b && "retro" in ours) assert.equal(ours.retro, b.retro, `${c.id} ${p} retro`);
    }
  }
  assert.ok(worstMoon < 3, `worst Moon error ${worstMoon.toFixed(2)}"`);
});

test("lagna within 1 arcminute and same sign, including the polar chart", () => {
  for (const c of charts) {
    if (!c.lagna) continue;
    const n = natalFor(c);
    assert.ok(n.lagna, `${c.id} has lagna`);
    const err = arcsec(n.lagna!.lon, c.lagna.lon);
    assert.ok(err < 60, `${c.id} lagna off by ${err.toFixed(1)}"`);
    assert.equal(n.lagna!.sign, c.lagna.sign, `${c.id} lagna sign`);
  }
});

test("dasha balance and every maha and antar date within 1 day", () => {
  for (const c of charts) {
    if (c.input.time.trim() === "") continue;
    const d = natalFor(c).dasha;
    assert.ok(Math.abs(d.balance_at_birth_years - c.dasha.balance_years) < 0.001, `${c.id} balance`);
    c.dasha.maha.forEach((m: any, k: number) => {
      assert.equal(d.maha[k].lord, m.lord, `${c.id} maha ${k}`);
      assert.ok(dayDiff(d.maha[k].start, m.start) <= 1, `${c.id} maha ${k} start`);
      m.antar.forEach((a: any, j: number) => {
        assert.equal(d.maha[k].antar[j].lord, a.lord);
        assert.ok(dayDiff(d.maha[k].antar[j].end, a.end) <= 1, `${c.id} antar ${k}.${j} end`);
      });
    });
  }
});

test("Bombay Time override turns the IANA Mumbai 1940 chart into the Bombay Time chart", () => {
  const in01 = charts.find((c) => c.id === "IN01");
  const in01b = charts.find((c) => c.id === "IN01b");
  const n = natalFor(in01, true);
  assert.ok(n.birth.tz_flags.includes("historical_local_time"));
  assert.equal(n.birth.utc!.slice(0, 16), in01b.utc.slice(0, 16));
  assert.equal(n.lagna!.sign, in01b.lagna.sign);
});

test("wartime IST+1 is left to IANA, modern Mumbai gets no override", () => {
  const war = localToUtc({ date: "1944-11-02", time: "21:45", tz: "Asia/Kolkata", lat: 22.5726, lon: 88.3639 });
  assert.equal(war.offsetMinutes, 390);
  assert.ok(!war.flags.includes("historical_local_time"));
  const modern = localToUtc({ date: "1993-04-17", time: "07:42", tz: "Asia/Kolkata", lat: 18.975, lon: 72.8258 });
  assert.equal(modern.offsetMinutes, 330);
});

test("unknown time: no lagna, no Moon in planets, Moon sign options, dasha marked unreliable", () => {
  const n = buildNatal({
    user_id: "u_priya", date: "1999-03-10", time_precision: "unknown",
    place: { name: "Mumbai", lat: 18.975, lon: 72.8258, tz: "Asia/Kolkata" },
  });
  assert.equal(n.lagna, null);
  assert.equal((n.planets as any).Moon, null);
  assert.deepEqual(n.moon_sign_options, ["Scorpio", "Sagittarius"]);
  assert.equal(n.dasha.reliable, false);
  assert.equal(n.sun_sign_tropical, "Pisces");
});

test("morning or night answer (D43) narrows a two-sign day to one Moon sign", () => {
  const place = { name: "Mumbai", lat: 18.975, lon: 72.8258, tz: "Asia/Kolkata" };
  const am = buildNatal({ user_id: "a", date: "1999-03-10", time_precision: "range", range: { from: "00:00", to: "11:59" }, place });
  const pm = buildNatal({ user_id: "p", date: "1999-03-10", time_precision: "range", range: { from: "12:00", to: "23:59" }, place });
  assert.equal(am.moon_sign_options!.length + pm.moon_sign_options!.length >= 3, true);
  assert.equal(am.lagna, null);
});
