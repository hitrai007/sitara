// Step 5 server helpers, without Supabase or network.

import { test } from "node:test";
import assert from "node:assert/strict";
import { addDays, customId, localNow, makeNatal, makeReading, nightlyDue, parseCustomId, type DayMemory } from "../src/server/day.ts";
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
  const params = writerParams(brief, reading, "Asha");
  assert.equal(params.model, "claude-sonnet-5-5");
  assert.ok(JSON.stringify(params).includes("DRAFT"));
  const draft = draftFrom(reading);
  assert.ok(checkOutput(JSON.stringify(draft), reading).reading);
  assert.deepEqual(checkOutput("not json", reading).problems, ["unparseable output"]);
  const bad = { ...draft, headline: "A lucky day." };
  assert.ok(checkOutput(JSON.stringify(bad), reading).problems.length > 0);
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
