// The good wish (6 Dec 2026): the line bank's copy rules, Jupiter's hours, the no-repeat windows,
// and the events whitelist that feeds wish_seen.

import { test } from "node:test";
import assert from "node:assert/strict";
import { WISH_OPEN, WISH_PERSON, WISH_STARTERS, WISH_STORY, WISH_STORY_THURSDAY } from "../src/wishlines.ts";
import { addSeen, jupiterHours, WISH_IDS, WISH_WINDOWS, wishBlock } from "../src/wish.ts";
import { cleanEvents } from "../src/server/events.ts";
import { buildDaily } from "../src/daily.ts";
import { addDays, factsOf, makeNatal, makeReading } from "../src/server/day.ts";

const birth = {
  user_id: "8c1f9d2e-0000-4000-8000-000000000001", date: "1991-03-14", time: "06:40", time_precision: "exact" as const,
  place: { name: "Jaipur", lat: 26.9124, lon: 75.7873, tz: "Asia/Kolkata" },
};
const pune = { name: "Pune", lat: 18.5204, lon: 73.8567, tz: "Asia/Kolkata" };
const tromso = { name: "Tromso", lat: 69.6492, lon: 18.9553, tz: "Europe/Oslo" };

test("the bank follows the copy rules", () => {
  const all = [...WISH_STORY, ...WISH_STORY_THURSDAY, ...WISH_PERSON, ...WISH_OPEN, ...WISH_STARTERS];
  assert.equal(new Set(all.map((l) => l.id)).size, all.length, "unique ids");
  const banned = /[—–]|\b(bless|blessed|pray\w*|manifest\w*|energy|universe|vibes?|luck\w*|brighten\w*|travel\w*|drift\w*|hold\w* .*gently|soft light|old vedic sky)\b|\d/i;
  for (const l of all) assert.ok(!banned.test(l.text), `${l.id}: ${l.text}`);
  // The hour's noun "blessings" is fine; the user's action never is.
  for (const l of WISH_STARTERS) assert.ok(!/\bblessing/i.test(l.text) && !/jupiter|sitara|astro/i.test(l.text), `${l.id} stays in the user's voice`);
  for (const l of WISH_PERSON) {
    assert.ok(l.text.startsWith("{name} "), `${l.id} starts with the name`);
    assert.ok(!/slow|quiet|heavy|hard|rough|difficult|stress|sad|struggl/i.test(l.text), `${l.id} never says why`);
  }
  for (const l of [...WISH_STORY, ...WISH_STORY_THURSDAY]) assert.ok(/Jupiter/.test(l.text) && l.text.split(" ").length <= 17, l.id);
  for (const l of WISH_STORY_THURSDAY) assert.ok(/Thursday/.test(l.text), l.id);
  for (const l of WISH_STARTERS) if (/\bnight|tonight|sleep\b/i.test(l.text)) assert.equal(l.tag, "night", `${l.id} only after 8pm`);
  assert.ok(WISH_STORY.length >= 18 && WISH_PERSON.length >= 20 && WISH_OPEN.length >= 12 && WISH_STARTERS.length >= 50);
});

test("Jupiter's hours: waking hours only, outside the slow windows, on this date", () => {
  const natal = makeNatal(birth);
  let days = 0, total = 0;
  for (let k = 0; k < 60; k++) {
    const date = addDays("2026-12-01", k);
    const d = buildDaily(natal, date, pune);
    const hours = jupiterHours(d);
    for (const h of hours) {
      const hr = Number(h.start.slice(11, 13));
      assert.ok(hr >= 9 && hr < 21, `${date} ${h.start}`);
      assert.ok(h.start.startsWith(date));
      for (const k2 of ["rahu_kaal", "yamaganda", "gulika"]) {
        const w = d.windows[k2] as { start: string; end: string };
        assert.ok(!(Date.parse(h.start) < Date.parse(w.end) && Date.parse(w.start) < Date.parse(h.end)), `${date} overlaps ${k2}`);
      }
    }
    if (hours.length) days++;
    total += hours.length;
  }
  // A Jupiter hora comes round every 7 hours, so most days have one or two in waking hours.
  assert.ok(days >= 50, `days with an hour: ${days} of 60`);
  assert.ok(total / 60 <= 2.2);
});

test("no sunrise (polar night): no hours, no card", () => {
  const natal = makeNatal(birth);
  const d = buildDaily(natal, "2026-12-20", tromso);
  assert.deepEqual(jupiterHours(d), []);
  assert.equal(wishBlock(birth.user_id, d, []), null);
});

test("Thursday leads with a Thursday line; other days never use one", () => {
  const natal = makeNatal(birth);
  const thu = new Set(WISH_STORY_THURSDAY.map((l) => l.id));
  for (let k = 0; k < 28; k++) {
    const date = addDays("2026-12-01", k);
    const b = wishBlock(birth.user_id, buildDaily(natal, date, pune), []);
    if (!b) continue;
    const isThu = new Date(date + "T12:00:00Z").getUTCDay() === 4;
    assert.equal(b.thursday, isThu, date);
    assert.equal(thu.has(b.story.id), isThu, `${date} ${b.story.id}`);
  }
});

test("no-repeat: shown lines stay away for their window", () => {
  const natal = makeNatal(birth);
  let seen: string[] = [];
  const stories: string[] = [], persons: string[] = [];
  for (let k = 0; k < 70 * 7; k += 7) {
    // One card a week, on a non-Thursday where possible.
    let b = null;
    for (let j = 0; j < 7 && !b; j++) {
      const d = buildDaily(natal, addDays("2026-12-01", k + j), pune);
      if (d.panchang.vara === "Jupiter") continue;
      b = wishBlock(birth.user_id, d, seen);
    }
    assert.ok(b);
    assert.equal(b!.persons.length, 3);
    assert.ok(b!.starters.filter((s) => s.tag === "any").length >= 3);
    stories.push(b!.story.id); persons.push(b!.persons[0].id);
    seen = addSeen(seen, [b!.story.id, b!.persons[0].id, ...b!.starters.slice(0, 3).map((s) => s.id)]);
  }
  for (let i = 0; i < stories.length; i++) {
    assert.ok(!stories.slice(Math.max(0, i - WISH_WINDOWS.story), i).includes(stories[i]), `story ${stories[i]} repeated at card ${i}`);
    assert.ok(!persons.slice(Math.max(0, i - WISH_WINDOWS.person), i).includes(persons[i]), `person ${persons[i]} repeated at card ${i}`);
  }
});

test("Today's reading carries the wish block, also in the instant facts", () => {
  const natal = makeNatal(birth);
  const { reading } = makeReading(natal, pune, "2026-12-09", "Hitesh", [], null, { consent_at: "2026-11-01T00:00:00Z", wish_seen: [] });
  const w = reading.home.wish;
  assert.ok(w && w.hours.length >= 1);
  assert.equal(factsOf(reading).wish, w);
  assert.ok(!JSON.stringify(w).includes("Hitesh"), "no name in the block");
});

test("events whitelist: only known kinds, fields and values", () => {
  const out = cleanEvents([
    { kind: "people_count", props: { count: 3, with_time: 2, on_today: 2, names: ["Riya"] } },
    { kind: "wish_shown", props: { mode: "person", ids: ["S2", "P1", "Riya", "W1"] } },
    { kind: "ask_sent", props: { text: "Is tonight good to talk to Riya?" } },
    { kind: "drop_table", props: {} },
    { kind: "fake_door", props: { door: "muhurat", answer: "A wedding" } },
    { kind: "onboard_step", props: { step: "dob", dob: "1991-03-14" } },
  ]);
  assert.deepEqual(out, [
    { kind: "people_count", props: { count: 3, with_time: 2, on_today: 2 } },
    { kind: "wish_shown", props: { mode: "person", ids: ["S2", "P1", "W1"] } },
    { kind: "ask_sent", props: {} },
    { kind: "fake_door", props: { door: "muhurat" } },
    { kind: "onboard_step", props: { step: "dob" } },
  ]);
  assert.equal(cleanEvents(Array(80).fill({ kind: "share_menu" })).length, 50);
  assert.ok(WISH_IDS.has("S2"));
});
