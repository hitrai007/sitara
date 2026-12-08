// AI writer plumbing without network: a fake client stands in for the Claude API.

import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { scoreDay } from "../src/rules.ts";
import { renderReading } from "../src/reading.ts";
import { draftFrom } from "../src/writer/brief.ts";
import { validate } from "../src/writer/validate.ts";
import { writeReading } from "../src/writer/writer.ts";

const dir = new URL("./fixtures/mocks/", import.meta.url);
const read = (f: string) => JSON.parse(readFileSync(new URL(f, dir), "utf8"));
const natal = read("natal_u_asha.json");
const daily = read(readdirSync(dir).filter((f) => f.startsWith("daily_u_asha_")).sort()[3]);
const brief = scoreDay(natal, daily, null);
const template = renderReading(brief, "Asha", null);
const draft = draftFrom(template);

// deno-lint-ignore no-explicit-any
const fake = (outputs: any[]) => {
  let i = 0;
  return { messages: { parse: async () => ({ stop_reason: "end_turn", usage: { input_tokens: 900, output_tokens: 300 }, parsed_output: outputs[i++] }) } } as any;
};

test("every template draft passes the validator (35 fixtures)", () => {
  const rd = new URL("./fixtures/readings/", import.meta.url);
  for (const f of readdirSync(rd)) {
    const d = draftFrom(JSON.parse(readFileSync(new URL(f, rd), "utf8")));
    assert.deepEqual(validate(d, d), [], f);
  }
});

test("validator catches dashes, invented times, dropped times, jargon and banned words", () => {
  const bad = structuredClone(draft);
  bad.headline = draft.headline.replace(/\d{1,2}(:\d\d)?(am|pm)/, "11:11pm") + " \u2014 lucky you";
  bad.under = "Saturn says you will win.";
  const e = validate(bad, draft).join(" | ");
  for (const s of ["dash", "11:11pm", "must keep the time", "lucky", "Saturn", "you will"]) assert.ok(e.includes(s), `missing: ${s} in ${e}`);
});

test("a valid rewrite is used; a broken one is retried, then the template is used", async () => {
  const good = { ...structuredClone(draft), under: "No rush today. " + draft.under };
  const ok = await writeReading(fake([good]), brief, template);
  assert.equal(ok.meta.fallback, false);
  assert.equal(ok.reading.home.summary, good.under);
  assert.equal(ok.meta.input_tokens, 900);

  const broken = { ...structuredClone(draft), headline: "A day \u2014 nice." };
  const fixed = await writeReading(fake([broken, good]), brief, template);
  assert.equal(fixed.meta.attempts, 2);
  assert.equal(fixed.meta.fallback, false);

  const fb = await writeReading(fake([broken, broken]), brief, template);
  assert.equal(fb.meta.fallback, true);
  assert.equal(fb.reading.home.headline, template.home.headline);
});

test("round 2 bans: whole phrases only, streak words and orders only in headline, line under and push", () => {
  const e = (field: "headline" | "under" | "notification" | "after", text: string) => {
    const out = structuredClone(draft);
    out[field] = text;
    return validate(out, draft).filter((x) => x.startsWith(field + ":")).join(" | ");
  };
  // Single words from the phrase list are fine.
  assert.equal(e("under", "A good hour for asking for what you need."), "");
  assert.ok(e("under", "A good day to ask, settle or plan.").includes("ask, settle or plan"));
  assert.ok(e("under", "A good hour for clearing the air.").includes("clearing the air"));
  assert.equal(e("under", "A good hour for clearing the air, if anything needs it."), "");
  assert.ok(e("under", "Your kinder hour comes later.").includes("kinder hour"));
  // Streak words: only checked in the headline, the line under and the push.
  assert.ok(e("headline", "Another slow day, " + draft.headline).includes("another"));
  assert.equal(e("after", draft.after.replace(/\.$/, ", a still evening.")), "");
  // Orders may not open the line under or the push.
  assert.ok(e("under", "Use that hour for calls.").includes("order"));
  assert.ok(e("notification", "Keep it light today.").includes("order"));
  // Push max 90 characters.
  assert.ok(e("notification", "A steady day. " + "x".repeat(80)).includes("max 90"));
});

test("a time window counts as one time however it is spelled", () => {
  const d = structuredClone(draft);
  d.under = "Your good window is around 7 to 9am.";
  const out = structuredClone(d);
  for (const s of ["Late morning, 7am to 9am, is your good window.", "Between 7am and 9am is the easy part.", "Around 7 to 9am suits it."]) {
    out.under = s;
    assert.deepEqual(validate(out, d).filter((e) => e.startsWith("under")), [], s);
  }
  out.under = "Around 9am suits it.";
  assert.ok(validate(out, d).some((e) => e.includes("must keep the time 7am-9am")));
  out.under = "The good window lands between 7 and 9am.";
  assert.ok(validate(out, d).some((e) => e.includes("lands")));
});

test("windows: joined from given times pass; a window may move between headline and line under", () => {
  const d = structuredClone(draft);
  d.headline = "A good day, at its best in the morning.";
  d.under = "Your good window is around 7 to 9am.";
  d.during = "Your good window is now, until 9am.";
  const out = structuredClone(d);
  out.headline = "A good day, at its best in the morning, around 7 to 9am.";
  out.under = "That stretch suits steady work.";
  assert.deepEqual(validate(out, d).filter((e) => /^(headline|under)/.test(e)), []);
  out.headline = "A good day, at its best in the morning.";
  assert.ok(validate(out, d).some((e) => e.includes("must keep the time 7am-9am")));
  // 7am and 9am are both given (window start and the "until" time), so 7am to 9am in another form passes.
  out.under = "From 7am until 9am is your good window.";
  assert.deepEqual(validate(out, d).filter((e) => /^(headline|under)/.test(e)), []);
  out.under = "From 6am until 9am is your good window.";
  assert.ok(validate(out, d).some((e) => e.includes("6am-9am")));
});

test("validator catches 'a' before a vowel ('A even-paced day'), not 'a one-off' or 'a useful'", () => {
  const bad = structuredClone(draft);
  bad.headline = "A even-paced day. " + draft.headline;
  assert.ok(validate(bad, draft).join(" | ").includes('"a even-paced" should be "an even-paced"'));
  const ok = structuredClone(draft);
  ok.under = "A useful hour for a one-off chat.";
  assert.ok(!validate(ok, draft).some((x) => x.includes("should be")));
});
