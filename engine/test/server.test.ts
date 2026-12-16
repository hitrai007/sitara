// Step 5 server helpers, without Supabase or network.

import { test } from "node:test";
import assert from "node:assert/strict";
import { addDays, batchEligible, chartSummary, customId, factsOf, localNow, makeNatal, makeReading, newRequestId, nightlyDue, pairDay, parseCustomId, personDays, type DayMemory } from "../src/server/day.ts";
import { checkOutput, writerParams } from "../src/writer/writer.ts";
import { draftFrom } from "../src/writer/brief.ts";

const birth = {
  user_id: "8c1f9d2e-0000-4000-8000-000000000001", date: "1991-03-14", time: "06:40", time_precision: "exact" as const,
  place: { name: "Jaipur", lat: 26.9124, lon: 75.7873, tz: "Asia/Kolkata" },
};
const city = { name: "Pune", lat: 18.5204, lon: 73.8567, tz: "Asia/Kolkata" };

test("local time and the 6pm / 9pm nightly slots follow the city's zone", () => {
  const t = new Date("2026-12-04T12:30:00Z"); // 6pm in India, 12:30pm in London
  assert.deepEqual(localNow("Asia/Kolkata", t), { date: "2026-12-04", hour: 18 });
  assert.equal(nightlyDue("Asia/Kolkata", t), "2026-12-05");
  assert.equal(nightlyDue("Europe/London", t), null);
  const nine = new Date("2026-12-04T15:30:00Z");
  assert.equal(nightlyDue("Asia/Kolkata", nine, false), "2026-12-05");
  assert.equal(nightlyDue("Asia/Kolkata", nine, true), null);
});

test("a stored week of memory carries into the next day: no line repeats within 7 days", () => {
  const natal = makeNatal(birth);
  const memory: DayMemory[] = [];
  let prev = null;
  for (let k = 0; k < 21; k++) {
    const date = addDays("2027-03-01", k);
    const { reading, brief, memory: m } = makeReading(natal, city, date, "Asha", memory, prev);
    assert.equal(reading.date, date);
    assert.ok(brief && brief.date === date);
    const week = memory.filter((x) => x.date >= addDays(date, -7));
    if (m.good_for) assert.ok(!week.some((x) => x.good_for === m.good_for), `${date} repeats ${m.good_for}`);
    memory.push(m);
    prev = reading;
  }
});

test("batch ids round-trip, and a batch answer is validated like a live one", () => {
  const id = customId(birth.user_id, "2027-03-01");
  assert.ok(id.length <= 64 && /^[a-zA-Z0-9_-]+$/.test(id));
  assert.deepEqual(parseCustomId(id), { user_id: birth.user_id, date: "2027-03-01" });

  const natal = makeNatal(birth);
  const { reading, brief } = makeReading(natal, city, "2027-03-01", "Asha");
  const params = writerParams(brief, reading);
  assert.equal(params.model, "claude-sonnet-5-5");
  assert.ok(JSON.stringify(params).includes("DRAFT"));
  const draft = draftFrom(reading);
  assert.ok(checkOutput(JSON.stringify(draft), reading).reading);
  assert.deepEqual(checkOutput("not json", reading).problems, ["unparseable output"]);
  const bad = { ...draft, headline: "A lucky day." };
  assert.ok(checkOutput(JSON.stringify(bad), reading).problems.length > 0);
});

test("privacy: the writer request carries no name, birth details or account id (5 Dec 2026)", () => {
  const natal = makeNatal(birth);
  const { reading, brief } = makeReading(natal, city, "2027-03-01", "Zephyrine");
  const body = JSON.stringify(writerParams(brief, reading));
  assert.ok(!body.includes("Zephyrine"), "first name sent");
  assert.ok(!/first_name|birth_date|place|latitude|"lat"|"lon"/.test(body), "a personal field name was sent");
  assert.ok(!body.includes(birth.date), "birth date sent");
  if (birth.time) assert.ok(!body.includes(birth.time), "birth time sent");
  assert.ok(!body.includes(birth.place.name), "birth place sent");
  assert.ok(!body.includes(birth.user_id), "account id sent");
  const id = newRequestId();
  assert.ok(/^[a-f0-9]{32}$/.test(id) && !id.includes(birth.user_id));
  // The validator rejects output that names the person, but not ordinary words.
  const draft = draftFrom(reading);
  const named = { ...draft, under: draft.under.replace(/\.$/, ", Zephyrine.") };
  assert.ok(checkOutput(JSON.stringify(named), reading).problems.includes("output contains the person's name"));
  const { reading: r2 } = makeReading(natal, city, "2027-03-01", "Will");
  assert.ok(checkOutput(JSON.stringify(draftFrom(r2)), r2).reading, "a name that is also a word must not trip the guard");
});

test("alerts: failed or slow batches, high fallback rate, nothing written, API errors", async () => {
  const { findProblems, apiProblem } = await import("../src/server/alerts.ts");
  const now = new Date("2026-12-10T12:00:00Z");
  const ago = (h: number) => new Date(now.getTime() - h * 3600e3).toISOString();
  const ok = [{ status: "collected" as const, requested: 50, kept_template: 2, started_at: ago(10) }];
  assert.deepEqual(findProblems(ok, now, 50, ago(9)), []);
  const keys = (rs: Parameters<typeof findProblems>[0], lw: string | null) => findProblems(rs, now, 50, lw).map((p) => p.key);
  assert.deepEqual(keys([{ status: "failed", requested: 0, kept_template: 0, started_at: ago(2) }], ago(9)), ["batch_failed"]);
  assert.deepEqual(keys([{ status: "submitted", requested: 50, kept_template: 0, started_at: ago(7) }], ago(9)), ["batch_slow"]);
  assert.deepEqual(keys([{ status: "collected", requested: 50, kept_template: 9, started_at: ago(10) }], ago(9)), ["fallback_rate"]);
  assert.deepEqual(keys(ok, ago(30)), ["nothing_written"]);
  assert.deepEqual(findProblems([], now, 0, null), []);
  assert.equal(apiProblem([["API error 401"]])?.key, "api_error");
  assert.equal(apiProblem([["headline: too long"]]), null);
});

test("write on open: batch only for recent openers; facts carry nothing the writer writes (5 Dec 2026)", () => {
  const now = new Date("2026-12-10T12:00:00Z");
  const ago = (d: number) => new Date(now.getTime() - d * 86400e3).toISOString();
  assert.equal(batchEligible({ last_open_at: null }, now), false);
  assert.equal(batchEligible({ last_open_at: ago(2.9) }, now), true);
  assert.equal(batchEligible({ last_open_at: ago(5) }, now), false);
  assert.equal(batchEligible({ last_open_at: ago(5), notes_on: true }, now), true);
  assert.equal(batchEligible({ last_open_at: ago(8), notes_on: true }, now), false);

  const natal = makeNatal(birth);
  const { reading } = makeReading(natal, city, "2027-03-01", "Asha");
  const f = factsOf(reading);
  const draft = draftFrom(reading);
  const body = JSON.stringify(f);
  for (const line of [draft.headline, draft.under, draft.notification, ...draft.parts.map((p) => p.line), ...draft.areas.map((a) => a.text)]) {
    assert.ok(!body.includes(line), `facts leak a written line: ${line}`);
  }
  assert.ok(f.parts.length === 3 && f.parts.every((p: { band: string }) => !!p.band));
});

test("neighbouring parts never repeat a label: the second says Still", () => {
  const natal = makeNatal(birth);
  for (let k = 0; k < 60; k++) {
    const { reading } = makeReading(natal, city, addDays("2027-03-01", k), "Asha");
    const parts = reading.home.parts.filter((p: { id: string }) => p.id !== "night");
    if (reading.home.parts_summary) continue;
    for (let i = 1; i < parts.length; i++) assert.notEqual(parts[i].feel, parts[i - 1].feel, `${reading.date}`);
  }
});

const friend = { user_id: "friend", date: "1992-08-21", time: "18:40", time_precision: "exact" as const,
  place: { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" } };

test("an added person's days: three days, third person, no name, no remedies, no you", () => {
  for (const b of [friend, { ...friend, time: null, time_precision: "unknown" as const }]) {
    const natal = makeNatal(b);
    for (let k = 0; k < 30; k += 5) {
      const days = personDays(natal, city, addDays("2027-03-01", k));
      assert.deepEqual(days.map((d) => d.date), [0, 1, 2].map((i) => addDays("2027-03-01", k + i)));
      for (const d of days) {
        const body = JSON.stringify(d.reading);
        assert.ok(!/\b(you|your|you're|yourself)\b/i.test(body), `second person left: ${body.match(/.{30}\byou.{30}/i)?.[0]}`);
        assert.ok(!("remedies" in d.reading.home) && !("user_id" in d.reading) && !("first_name" in d.reading));
        assert.equal(d.facts.date, d.date);
        if (b.time_precision === "unknown") assert.equal(d.reading.confidence, "low");
      }
    }
  }
  assert.deepEqual(chartSummary(makeNatal(friend)).time_precision, "exact");
  const unsure = chartSummary(makeNatal({ ...friend, date: "1985-11-02", time: null, time_precision: "unknown" }));
  if ((unsure.moon_sign_options?.length ?? 0) > 1) assert.equal(unsure.moon_sign, null);
});

test("the shared hour suits both, is never in a blocked window, and needs their birth time", () => {
  const me = makeNatal(birth), them = makeNatal(friend);
  let found = 0;
  for (let k = 0; k < 30; k++) {
    const date = addDays("2027-03-01", k);
    const s = pairDay(me, city, them, city, date);
    assert.equal(s.parts.length, 3);
    if (s.hour) {
      found++;
      const h = Number(s.hour.start.slice(11, 13));
      assert.ok(h >= 7 && h < 20, s.hour.start);
    }
    const after = `${date}T23:00:00+05:30`;
    assert.equal(pairDay(me, city, them, city, date, after).hour, null, "nothing offered once the day is over");
    assert.equal(pairDay(me, city, makeNatal({ ...friend, time: null, time_precision: "unknown" }), city, date).hour, null);
  }
  assert.ok(found >= 15, `a shared hour on most days (${found} of 30)`);
});

test("pair words (11 Dec 2026): any pair, never per person, never a topic, a call when apart", () => {
  const me = makeNatal(birth), them = makeNatal(friend);
  const london = { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" };
  const banned = /\b(money|finance|family|future|marriage|wedding|divorce|argue|fight|home|house|live together|husband|wife|partner|you|your) (talk|talks|topic)|\b(he|she|him|her|they|them)\b|for one of you|for you,|\u2014/i;
  const topics = /money|spend|purchase|family|future|the talk|relationship/i;
  let seenFar = 0;
  for (let k = 0; k < 40; k++) {
    const date = addDays("2027-03-01", k);
    for (const [where, c2] of [["near", city], ["far", london]] as const) {
      const s = pairDay(me, city, them, c2, date);
      const w = s.words;
      assert.equal(s.near, where === "near");
      assert.equal(w.lane.length, 3);
      for (const [i, p] of w.lane.entries()) {
        const again = i > 0 && w.lane[i - 1].tone === p.tone;
        const want = again ? { easy: "Still easy", even: "Still even", slow: "Still slow" }[p.tone] : { easy: "Easy for you both", even: "Even", slow: "Slow for you both" }[p.tone];
        assert.equal(p.word, want, "a repeated part says Still (1.0.4)");
      }
      // G1 to G3 (1.0.4): never contradict on one screen.
      const all = [w.suits ?? "", w.ask ?? "", ...w.good, ...w.easier];
      if (w.easier.some((l) => /^Big decisions/.test(l))) for (const l of [w.suits ?? "", ...w.good]) assert.ok(!/^decid/i.test(l), `deciding line beside big decisions: ${l}`);
      if (s.hour && Number(s.hour.start.slice(11, 13)) >= 18) assert.ok(!w.easier.some((l) => /late, busy evening/.test(l)), "late evening hold beside an evening hour");
      assert.ok(all.filter((l) => /\bplans?\b/i.test(l)).length <= 1, `"plan" twice: ${all.join(" | ")}`);
      const ws = (x: string) => new Set(x.toLowerCase().match(/[a-z']{4,}/g) ?? []);
      for (const g of w.good) assert.ok([...ws(g)].filter((x) => ws(w.suits ?? "").has(x)).length < 2, `echoes the hour: ${g} / ${w.suits}`);
      if (w.ask && /Breakfast|Lunch|Tea or coffee|Dinner/.test(w.ask)) {
        const m = Number(s.hour!.start.slice(11, 13));
        assert.equal(w.ask, m < 11 ? "Breakfast?" : m < 14 ? "Lunch?" : m < 18 ? "Tea or coffee?" : "Dinner?");
      }
      assert.ok(w.good.length >= 2 && w.good.length <= 3, `good ${w.good.length}`);
      assert.ok(w.easier.length >= 1 && w.easier.length <= 2);
      for (const line of [...w.good, ...w.easier, w.suits ?? "", w.ask ?? ""]) assert.ok(!banned.test(line), line);
      for (const line of w.easier) assert.ok(!topics.test(line), `easier names a topic: ${line}`);
      if (s.hour) {
        assert.ok(w.suits && w.ask, "an hour always says what it suits");
        if (where === "far") {
          seenFar++;
          assert.ok(/call/i.test(w.suits!), `apart means a call: ${w.suits}`);
          assert.ok(s.hour_theirs, "their clock time when apart");
          assert.equal(Date.parse(s.hour_theirs!.start), Date.parse(s.hour.start), "same moment, their clock");
        } else assert.equal(s.hour_theirs, null);
      } else assert.equal(w.suits, null);
      // The same day always gives the same words (both phones, every open).
      assert.deepEqual(pairDay(me, city, them, c2, date).words, w);
    }
  }
  assert.ok(seenFar > 0, "some far hours found");
});

test("Today's \"Tomorrow's good hour\" is the hour the next day's own reading has (8 Dec 2026)", () => {
  const place = { name: "Mumbai", lat: 19.076, lon: 72.8777, tz: "Asia/Kolkata" };
  for (let u = 0; u < 6; u++) {
    const natal = makeNatal({ user_id: `hour${u}`, date: `${1970 + u * 6}-0${1 + u}-1${u}`, time: `1${u}:20`, time_precision: "exact", place } as Parameters<typeof makeNatal>[0]);
    let prev: ReturnType<typeof makeReading>["reading"] | null = null;
    const memory: DayMemory[] = [];
    for (let k = 0; k < 25; k++) {
      const date = addDays("2026-12-08", k);
      const { reading, memory: m } = makeReading(natal, place, date, "Asha", memory, prev);
      if (prev) {
        const said = prev.home.tomorrow, is = reading.home.window_lines.best;
        // A go-easy tomorrow shows the time only ("Your good hour tomorrow.", 17 Dec 2026).
        const text = reading.theme_good === false ? "Your good hour today." : is?.text;
        assert.deepEqual([said?.start, said?.end, said?.text.replace("hour tomorrow", "hour today")], [is?.start, is?.end, text], `${u} ${date}`);
      }
      prev = reading;
      memory.push(m);
    }
  }
});
