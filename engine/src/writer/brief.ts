// What the AI writer is given: the day's facts (from the DayBrief) and a draft of every field it
// may rewrite (from the template writer). The draft guarantees a correct, on-voice starting point;
// the writer's job is to make it read freshly, never to add facts.

import type { DayBrief } from "../rules.ts";
import { clock, hourUse } from "../reading.ts";

/** The fields the writer rewrites. Everything else in the reading (times, windows, why, small thing,
 *  chapters, structure) stays exactly as the engine made it. */
export interface WriterDraft {
  headline: string;
  under: string;
  notification: string;
  during: string;
  after: string;
  after_day: string;
  parts: { id: string; line: string }[];
  areas: { area: string; text: string }[];
}

// deno-lint-ignore no-explicit-any
export function draftFrom(reading: any): WriterDraft {
  const h = reading.home;
  return {
    headline: h.headlines.before,
    under: h.summary,
    notification: reading.notification,
    during: h.headlines.during,
    after: h.headlines.after,
    after_day: h.headlines.after_day,
    parts: h.parts.map((p: { id: string; line: string }) => ({ id: p.id, line: p.line })),
    areas: h.areas_now.map((a: { area: string; text: string }) => ({ area: a.area, text: a.text })),
  };
}

/** Put the writer's fields back into a copy of the template reading. */
// deno-lint-ignore no-explicit-any
export function applyDraft(reading: any, d: WriterDraft) {
  const r = structuredClone(reading);
  r.generator = String(r.generator ?? "sitara-engine rules v1").replace("template writer", "AI writer");
  r.home.headline = d.headline;
  r.home.headlines.before = d.headline;
  r.home.summary = d.under;
  r.notification = d.notification;
  r.home.headlines.during = d.during;
  r.home.headlines.after = d.after;
  r.home.headlines.after_day = d.after_day;
  // On a hold-back day the part holding the good hour and the first What moved row stay exactly as the
  // template wrote them (17 Dec 2026, Fable's audit): the safety net for the day's direction.
  const lock = r.theme_good === false;
  // deno-lint-ignore no-explicit-any
  r.home.parts.forEach((p: any, i: number) => { if (!(lock && /a good time for /.test(p.line))) p.line = d.parts[i].line; });
  // deno-lint-ignore no-explicit-any
  r.home.areas_now.forEach((a: any, i: number) => { if (!(lock && i === 0)) a.text = d.areas[i].text; });
  return r;
}

/** Plain facts for the writer, in words it can use directly. No scores, no astrology terms.
 *  Privacy (policy on sitara.today, 5 Dec 2026): nothing personal goes to the model. No name, no
 *  birth date, time or place, no chart. Only today's sky times in the person's current city. */
export function factsFrom(b: DayBrief) {
  return {
    birth_time_known: b.known,
    day: b.tone === "split" ? (b.after.v > b.before.v ? "starts slow, gets better" : "starts strong, eases off") : b.tone,
    hard_day: b.hard,
    // The day's area in plain words, with its direction (17 Dec 2026): never "money and practical
    // things", which read as money coming in.
    theme: { work: "work tasks", money: "money: bills and spending", love: "time with people", health: "energy", mind: "thoughts and plans" }[b.topic_area],
    theme_direction: b.theme_good === false ? "hold back" : "good",
    best_hour: b.best ? { from: clock(b.hour_start!), to: clock(b.hour_end!), part_of_day: b.part_of_day, good_for: hourUse(b) } : null,
    leave_empty: b.avoid ? { from: clock(b.avoid.start), to: clock(b.avoid.end) } : null,
    night_shift_at: b.night_event ? clock(b.night_event) : null,
    parts: Object.fromEntries(b.parts.map((p) => [p.id, p.band])),
    // Yesterday's headline, so today's never reads the same (6 Dec 2026). Times may repeat.
    ...(b.prev_headline ? { yesterday_headline: b.prev_headline } : {}),
  };
}

/** What the AI writer must not change about the day's direction (17 Dec 2026, misread test). Read from
 *  the template reading on our side; never sent to the model as such.
 *  - must_keep: the day's area as the template names it in the part that holds the good hour
 *    ("a good time for paying a bill, if one is due"); the writer's day parts must keep those words.
 *  - hold: areas of What moved today that point the hold-back way; their rewrite may not call the day
 *    good for them. */
// deno-lint-ignore no-explicit-any
export function guardFrom(reading: any): { must_keep: string[]; hold: string[] } {
  const h = reading?.home ?? {};
  const must_keep: string[] = [];
  for (const p of h.parts ?? []) {
    const m = String(p.line ?? "").match(/a good time for ([^.]+)\./);
    if (m) must_keep.push(m[1]);
  }
  const hold = (h.areas_now ?? []).filter((a: { lean: boolean }) => a.lean === false).map((a: { area: string }) => a.area);
  return { must_keep, hold };
}
