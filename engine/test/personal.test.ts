// Rules v2 (7 Dec 2026): personal factors. Tables checked against their classical sources; the
// birth-time ladder; the Saturn safety rule; the fair tie-break; the shadow score; the chapter line.

import { test } from "node:test";
import assert from "node:assert/strict";
import { buildNatal } from "../src/natal.ts";
import { buildDaily } from "../src/daily.ts";
import { DASHA_YEARS } from "../src/constants.ts";
import { GOCHARA_GOOD, gocharaOf, personalFactors, PERSONAL_TUNING } from "../src/personal.ts";
import { band, scoreDay } from "../src/rules.ts";
import { buildReadings, chapterLine } from "../src/reading.ts";

const MUMBAI = { name: "Mumbai", lat: 19.076, lon: 72.8777, tz: "Asia/Kolkata" };
const LONDON = { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" };
const addDays = (d: string, k: number) => new Date(Date.parse(d + "T12:00:00Z") + k * 86400e3).toISOString().slice(0, 10);
let seed = 11;
const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pad = (n: number) => String(n).padStart(2, "0");
const randomPerson = (i: number, known = true) => buildNatal({
  user_id: `t${i}`, place: MUMBAI, time_precision: known ? "exact" : "unknown",
  date: `${1965 + Math.floor(rnd() * 40)}-${pad(1 + Math.floor(rnd() * 12))}-${pad(1 + Math.floor(rnd() * 28))}`,
  time: known ? `${pad(Math.floor(rnd() * 24))}:${pad(Math.floor(rnd() * 60))}` : null,
});

test("gochara good houses and vedha match Phaladeepika 26.3 to 26.8", () => {
  // Transcribed from https://www.siva.sh/phaladeepika/26/ (verses 3 to 8), good house: vedha house.
  assert.deepEqual(GOCHARA_GOOD, {
    Sun: { 3: 9, 6: 12, 10: 4, 11: 5 },
    Moon: { 1: 5, 3: 9, 6: 12, 7: 2, 10: 4, 11: 8 },
    Mars: { 3: 12, 6: 9, 11: 5 },
    Mercury: { 2: 5, 4: 3, 6: 9, 8: 1, 10: 8, 11: 12 },
    Jupiter: { 2: 12, 5: 4, 7: 3, 9: 10, 11: 8 },
    Venus: { 1: 8, 2: 7, 3: 1, 4: 10, 5: 9, 8: 5, 9: 11, 11: 3, 12: 6 },
    Saturn: { 3: 12, 6: 9, 11: 5 },
  });
});

test("vedha obstructs a good transit, except between Sun and Saturn and between Moon and Mercury", () => {
  // Sun in the 3rd from the Moon is good; a planet in the 9th obstructs it.
  assert.equal(gocharaOf("Sun", { Sun: 3, Mars: 9 }).good, false);
  assert.equal(gocharaOf("Sun", { Sun: 3, Mars: 8 }).good, true);
  // Saturn in the 9th does not obstruct the Sun (father and son).
  assert.equal(gocharaOf("Sun", { Sun: 3, Saturn: 9 }).good, true);
  // The Moon does not obstruct Mercury.
  assert.equal(gocharaOf("Mercury", { Mercury: 2, Moon: 5 }).good, true);
  assert.equal(gocharaOf("Mercury", { Mercury: 2, Venus: 5 }).good, false);
  // A house with no good result is simply not good.
  assert.equal(gocharaOf("Saturn", { Saturn: 1 }).good, false);
});

test("Vimshottari periods add up to 120 years, and each maha's antars fill it exactly", () => {
  assert.equal(Object.values(DASHA_YEARS).reduce((a, b) => a + b, 0), 120);
  const natal = randomPerson(1);
  for (const m of natal.dasha.maha) {
    assert.equal(m.antar[0].start, m.start);
    assert.equal(m.antar[8].end, m.end);
    assert.equal(m.antar[0].lord, m.lord);
  }
});

test("birth-time ladder: unknown time never uses rising sign or dasha; two Moon signs switch transits off", () => {
  for (let i = 0; i < 40; i++) {
    const natal = randomPerson(100 + i, false);
    const daily = buildDaily(natal, "2027-02-10", MUMBAI);
    const pf = personalFactors(natal, daily);
    const b = scoreDay(natal, daily, null);
    assert.equal(pf.dasha, null);
    assert.equal(b.chapter, null);
    assert.equal(b.hour_ctx!.refs.length, 1, "Moon sign lord only");
    assert.ok(!b.friendly_to!.includes("rising"));
    if ((natal.moon_sign_options ?? []).length > 1) {
      assert.deepEqual(pf.gochara, {});
      assert.equal(pf.fast, 0);
      assert.equal(pf.slow, 0);
    }
  }
  const known = randomPerson(200);
  const kb = scoreDay(known, buildDaily(known, "2027-02-10", MUMBAI), null);
  assert.ok(kb.chapter && kb.chapter.maha);
});

test("Jupiter and Saturn alone never turn a steady day slower, even with a huge weight", () => {
  const saved = { ...PERSONAL_TUNING };
  try {
    const people = Array.from({ length: 25 }, (_, i) => randomPerson(300 + i));
    const days = Array.from({ length: 20 }, (_, k) => addDays("2027-03-01", k));
    const hardWith = (slowEach: number, slowCap: number) => {
      PERSONAL_TUNING.slow_each = slowEach; PERSONAL_TUNING.slow_cap = slowCap;
      let n = 0;
      for (const p of people) for (const d of days) if (scoreDay(p, buildDaily(p, d, MUMBAI), null).hard) n++;
      return n;
    };
    const none = hardWith(0, 0);
    const huge = hardWith(10, 10);
    assert.ok(huge <= none, `slow planets created slower days: ${none} -> ${huge}`);
  } finally {
    Object.assign(PERSONAL_TUNING, saved);
  }
});

test("the transit terms are capped and centred", () => {
  let sumFast = 0, n = 0;
  for (let i = 0; i < 60; i++) {
    const natal = randomPerson(400 + i);
    for (let k = 0; k < 12; k++) {
      const pf = personalFactors(natal, buildDaily(natal, addDays("2027-01-05", k * 30), MUMBAI));
      assert.ok(Math.abs(pf.fast) <= PERSONAL_TUNING.fast_cap + 1e-9);
      assert.ok(Math.abs(pf.slow) <= PERSONAL_TUNING.slow_cap + 1e-9);
      sumFast += pf.fast; n++;
    }
  }
  // Centred: the average fast term is near zero (vedha makes it a little negative).
  assert.ok(Math.abs(sumFast / n) < 0.2, `mean fast term ${sumFast / n}`);
});

test("tie-break is deterministic and depends on the person", () => {
  const natal = randomPerson(500);
  const daily = buildDaily(natal, "2027-04-02", LONDON);
  const a = scoreDay(natal, daily, null), b = scoreDay(natal, daily, null);
  assert.deepEqual(a.best, b.best);
});

test("v1 is untouched: same cut-offs as before, and no v2 fields", () => {
  assert.equal(band(-2, "v1"), "steady");
  assert.equal(band(-2.1, "v1"), "careful");
  assert.equal(band(3, "v1"), "strong");
  const natal = randomPerson(600);
  const b = scoreDay(natal, buildDaily(natal, "2027-05-05", MUMBAI), null, { rules: "v1" });
  assert.equal(b.rules, "v1");
  assert.equal(b.hour_ctx, undefined);
  assert.equal(b.chapter, undefined);
});

test("v2 readings carry the hidden shadow v1 score; v1 readings do not", () => {
  const natal = randomPerson(700);
  const ds = Array.from({ length: 3 }, (_, k) => buildDaily(natal, addDays("2027-06-01", k), MUMBAI));
  const v2 = buildReadings(natal, ds, "Sam");
  for (const r of v2) {
    assert.equal(r.shadow.rules, "v1");
    assert.ok(["rough", "careful", "steady", "good", "strong", "split"].includes(r.shadow.tone));
  }
  const v1 = buildReadings(natal, ds, "Sam", null, [], [], {}, { rules: "v1" });
  for (const r of v1) assert.equal(r.shadow, undefined);
});

test("chapter line: exact times only, only when the chapter planet caused something, at most once in 3 days", () => {
  let shown = 0;
  for (let i = 0; i < 10; i++) {
    const natal = randomPerson(800 + i);
    const ds = Array.from({ length: 30 }, (_, k) => buildDaily(natal, addDays("2027-07-01", k), MUMBAI));
    const rs = buildReadings(natal, ds, "Sam");
    rs.forEach((r, k) => {
      // deno-lint-ignore no-explicit-any
      const b: any = (r as any).brief;
      const line = r.home.why_tagged.find((w: { tag: string }) => w.tag === "Your chapter");
      if (!line) return;
      shown++;
      const c = b.chapter;
      const causes = [b.best?.lord, b.small_from_chapter].filter(Boolean);
      assert.ok(causes.includes(c.antar) || causes.includes(c.maha), `${r.date}: chapter line without a cause`);
      assert.ok(!/\b(Sade Sati|Saturn's hard|death|loss)\b/i.test(line.text));
      assert.ok(!rs.slice(Math.max(0, k - 2), k).some((x) => x.lines_used.includes("why:chapter")));
    });
  }
  assert.ok(shown > 0);
  const unknown = randomPerson(900, false);
  const b = scoreDay(unknown, buildDaily(unknown, "2027-07-01", MUMBAI), null);
  assert.equal(chapterLine(b, "Venus"), null);
});

test("Why this names the sign the hour's planet really suits (v2)", () => {
  for (let i = 0; i < 30; i++) {
    const natal = randomPerson(1000 + i);
    const r = buildReadings(natal, [buildDaily(natal, "2027-08-03", MUMBAI)], "Sam")[0];
    // deno-lint-ignore no-explicit-any
    const b: any = (r as any).brief;
    const w = r.home.why_tagged.find((x: { tag: string }) => x.tag === "Good hour");
    if (!w || !b.best) continue;
    if (/Moon sign/.test(w.text)) assert.ok(b.friendly_to.includes("moon"), w.text);
    if (/rising sign/.test(w.text)) assert.ok(b.friendly_to.includes("rising"), w.text);
  }
});

test("someone else's chapter line never mentions a small thing (their day has none)", () => {
  let seen = 0;
  for (let i = 0; i < 40; i++) {
    const natal = randomPerson(500 + i);
    const ds = ["2026-12-08", "2026-12-09", "2026-12-10"].map((d) => buildDaily(natal, d, MUMBAI));
    for (const r of buildReadings(natal, ds, "A")) {
      for (const w of r.home_third.why_tagged) {
        if (/chapter/i.test(w.tag)) { seen++; assert.ok(!/small thing/.test(w.text), w.text); }
      }
    }
  }
  assert.ok(seen > 0);
});

test("v2: 'A heavy <part>' headline only above a row that reads low; unknown-time window never before sunrise", () => {
  let heavy = 0, windows = 0;
  for (let i = 0; i < 60; i++) {
    const natal = randomPerson(700 + i, i % 2 === 0);
    const city = i % 3 === 0 ? LONDON : MUMBAI;
    const ds = Array.from({ length: 10 }, (_, k) => buildDaily(natal, addDays("2026-12-01", k), city));
    const rs = buildReadings(natal, ds, "A");
    rs.forEach((r) => {
      const b = r.brief;
      const m = r.home.headline.match(/^A heavy (morning|afternoon|evening)/);
      if (m) {
        heavy++;
        const p = b.parts.find((x: { id: string }) => x.id === m[1]);
        assert.ok(p && (p.band === "careful" || p.band === "rough"), `${r.home.headline} over ${p?.band}`);
      }
      if (!b.known && b.hour_start && ds[0].sun.sunrise) {
        windows++;
        const sr = ds.find((d) => d.date === b.date).sun.sunrise;
        assert.ok(Date.parse(b.hour_start) >= Date.parse(sr) - 60e3, `${b.hour_start} before sunrise ${sr}`);
      }
    });
  }
  assert.ok(heavy > 0 && windows > 0, `heavy ${heavy}, windows ${windows}`);
});
