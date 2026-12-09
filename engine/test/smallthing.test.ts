// "One small thing" (5 Dec 2026): the bank's rules, and the pick over many days with the server's memory.

import { test } from "node:test";
import assert from "node:assert/strict";
import { SMALL_THINGS } from "../src/content.ts";
import { isMantraId, pickSmallThing, smallIdsOf } from "../src/smallthing.ts";
import { addDays, type DayMemory, makeNatal, makeReading } from "../src/server/day.ts";

const birth = {
  user_id: "8c1f9d2e-0000-4000-8000-000000000001", date: "1991-03-14", time: "06:40", time_precision: "exact" as const,
  place: { name: "Jaipur", lat: 26.9124, lon: 75.7873, tz: "Asia/Kolkata" },
};
const pune = { name: "Pune", lat: 18.5204, lon: 73.8567, tz: "Asia/Kolkata" };
const london = { name: "London", lat: 51.5072, lon: -0.1276, tz: "Europe/London" };

test("the bank: 10 per planet, unique ids, safe and plain wording", () => {
  const ids = new Set<string>();
  // "wherever", "don't know well": the 9 Dec 2026 dumb-proof review (docs/review/small-things-2026-12-09.md).
  const banned = /\b(remed\w*|daan|stranger\w*|brisk\w*|hard|run|jog|fast\w*|cure\w*|heal\w*|detox|diet|medicine|treat\w*|visit|go out to|outside your home|wherever|don't know well)\b|—/i;
  for (const [planet, list] of Object.entries(SMALL_THINGS)) {
    assert.equal(list.length, 10, planet);
    assert.equal(list.filter((t) => t.kind === "mantra").length, 1, `${planet}: one mantra`);
    for (const t of list) {
      assert.ok(!ids.has(t.id), t.id); ids.add(t.id);
      assert.ok(t.id.startsWith(planet.toLowerCase() + "-"), t.id);
      assert.ok(!banned.test(t.text) && !banned.test(t.why), `${t.id}: ${t.text} / ${t.why}`);
      if (t.kind === "kindness") assert.ok(!/\b(food|eat\w*|drink\w*|sweet\w*|snack\w*|tea|coffee|meal)\b/i.test(t.text), `${t.id}: no food or drink in a kindness (allergies)`);
      assert.ok(/[.!"]$/.test(t.text) && t.text.length <= 100, `${t.id} reads as one short sentence`);
      // "today" fails for someone reading at 11pm or 6am (9 Dec 2026 review); say "the next time" instead.
      if (!t.day) assert.ok(!/\btoday\b/i.test(t.text), `${t.id}: no "today" in a line shown at any hour`);
    }
  }
  assert.equal(ids.size, 90);
  assert.ok(SMALL_THINGS.Jupiter.find((t) => t.kind === "mantra")!.text.includes("Om Brihaspataye Namah"));
});

/** Runs the server's loop: each day made from the stored memory of the days before. */
function run(city: typeof pune, days: number, consentAt: string | null, start = "2027-01-01") {
  const natal = makeNatal(birth);
  const memory: DayMemory[] = [];
  const out = [];
  for (let k = 0; k < days; k++) {
    const date = addDays(start, k);
    const { reading, memory: m } = makeReading(natal, city, date, "Asha", memory, null, { consent_at: consentAt });
    memory.push(m);
    out.push({ date, st: reading.home.small_thing, dark: reading.home.small_thing_after_dark, ids: smallIdsOf(m.lines_used) });
  }
  return out;
}

test("nothing repeats within 14 days, across stored days", () => {
  const days = run(pune, 120, "2026-06-01T10:00:00Z");
  for (let i = 0; i < days.length; i++) {
    for (let j = Math.max(0, i - 14); j < i; j++) {
      for (const id of days[i].ids) assert.ok(!days[j].ids.includes(id), `${id} on ${days[j].date} and ${days[i].date}`);
    }
  }
});

test("mantras: India only, never in the first 14 days, at most once in 10 days", () => {
  const away = run(london, 90, "2026-06-01T10:00:00Z");
  assert.ok(away.every((d) => !isMantraId(d.st.id)), "no mantras outside India");
  const fresh = run(pune, 90, "2027-01-01T04:00:00Z");
  const mantraDays = fresh.map((d, i) => (d.ids.some(isMantraId) ? i : -1)).filter((i) => i >= 0);
  assert.ok(mantraDays.length > 0, "mantras do appear in India after 14 days");
  assert.ok(mantraDays[0] >= 14, `first mantra on day ${mantraDays[0]}`);
  for (let i = 1; i < mantraDays.length; i++) assert.ok(mantraDays[i] - mantraDays[i - 1] >= 10, `${mantraDays}`);
  assert.ok(run(pune, 30, null).every((d) => !isMantraId(d.st.id)), "no first day known, no mantras");
});

test("a daylight-only thing comes with an after-dark one; none on a day without sunset", () => {
  const r = pickSmallThing("u", "2027-01-05", ["Sun"], "2027-01-05T18:10:00+05:30", {});
  // Force the daylight path by trying ids until one is daylight-only.
  let found = r.small_thing.day ? r : null;
  for (let k = 0; !found && k < 60; k++) {
    const x = pickSmallThing(`u${k}`, "2027-01-05", ["Sun"], "2027-01-05T18:10:00+05:30", {});
    if (x.small_thing.day) found = x;
  }
  assert.ok(found, "some person gets a daylight thing");
  assert.equal(found!.small_thing.until, "2027-01-05T18:10:00+05:30");
  assert.ok(found!.after_dark && !found!.after_dark.day && found!.after_dark.planet === "Sun");
  for (let k = 0; k < 60; k++) assert.ok(!pickSmallThing(`u${k}`, "2027-01-05", ["Sun"], null, {}).small_thing.day);
});

test("someone else's day has no small thing", () => {
  const { reading } = makeReading(makeNatal(birth), pune, "2027-01-05", "Asha");
  assert.ok(reading.home.small_thing && !("small_thing" in reading.home_third) && !("remedies" in reading.home));
});
