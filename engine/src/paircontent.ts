// Words for "You and Riya" (11 Dec 2026, docs/pair-view.md). pair.ts works out the shared day as
// numbers; this file turns it into the lines both people read: what the hour together suits, the day
// together in three parts, what suits the two of you, what is easier another day, and the share card.
//
// Rules every line here keeps (Hitesh + Fable + Grok review, 10-11 Dec 2026):
// - It fits ANY pair: partner, parent, flatmate, friend, colleague. Never assumes you live together.
// - Nothing is ever split per person ("easy for you, slow for them" reads as blame and lets you
//   work out the friend's own day, which their consent does not cover).
// - "Easier another day" talks only about pace and plans, never a topic (money, family, the
//   future, "the talk"), so no line can be quoted in an argument.
// - Says what a time SUITS, never what WILL happen. No money, health or legal advice. Nothing risky.
// - No em dashes. "{name}" is filled in by the app with the friend's first name.
// Template only: no AI call, no cost per view, the same words every time for the same day.

import type { Band, ShownArea } from "./rules.ts";
import type { SharedDay } from "./pair.ts";

const RANK: Record<Band, number> = { rough: 0, careful: 1, steady: 2, good: 3, strong: 4 };

/** One way to say what the hour suits. `ask` is the card's invitation; `day`: only before sunset. */
interface HourIdea { suits: string; ask: string; day?: boolean }

/** By the hour's planet. `near`: both in the same city. `far`: different cities, so a call. */
export const PAIR_HOUR: Record<string, { near: HourIdea[]; far: HourIdea[] }> = {
  Sun: {
    near: [
      { suits: "time outdoors in daylight, together", ask: "A walk in the sun?", day: true },
      { suits: "talking through a plan you both care about", ask: "Shall we talk it through?" },
      { suits: "cheering each other on", ask: "Coffee and a catch-up?" },
    ],
    far: [{ suits: "a call to cheer each other on", ask: "Call then?" }],
  },
  Moon: {
    near: [
      { suits: "a slow meal, or a long talk with phones away", ask: "Dinner, or chai?" },
      { suits: "looking after each other a little", ask: "Tea together?" },
      { suits: "time with family, together", ask: "Shall we see family?" },
    ],
    far: [{ suits: "a long call, or a voice note that says more than hello", ask: "Call me?" }],
  },
  Mars: {
    near: [
      { suits: "a walk, or something active together", ask: "A walk?" },
      { suits: "finishing one shared job in one go", ask: "Shall we get it done?" },
      { suits: "making a start on something you have both talked about", ask: "Shall we start?" },
    ],
    far: [{ suits: "a quick call to get one shared plan moving", ask: "Quick call?" }],
  },
  Mercury: {
    near: [
      { suits: "making plans together", ask: "Shall we sort our plans?" },
      { suits: "a long chat and a good laugh", ask: "Catch up?" },
      { suits: "settling the small things, like dates and lists", ask: "Quick plan?" },
    ],
    far: [{ suits: "a proper catch-up call, not a quick one", ask: "Call then?" }],
  },
  Jupiter: {
    near: [
      { suits: "planning something to look forward to", ask: "Shall we plan something?" },
      { suits: "saying thanks, and meaning it", ask: "Tea, my treat?" },
      { suits: "time with people you both like", ask: "See everyone?" },
    ],
    far: [{ suits: "a call to plan something to look forward to", ask: "Call and plan?" }],
  },
  Venus: {
    near: [
      { suits: "a slow meal or a small treat, together", ask: "Dinner?" },
      { suits: "music, a film, or something lovely together", ask: "Film then?" },
      { suits: "a kind word you have both been meaning to say", ask: "Coffee?" },
    ],
    far: [{ suits: "a warm call, or sending something kind", ask: "Call then?" }],
  },
  Saturn: {
    near: [
      { suits: "a quiet hour together, no plans needed", ask: "A quiet hour?" },
      { suits: "steady, unhurried time together", ask: "Chai?" },
      { suits: "sorting one plan you both keep putting off", ask: "Shall we sort it?" },
    ],
    far: [{ suits: "a calm, unhurried call", ask: "Call later?" }],
  },
};

/** "Good for you two": by a life area both people score well on today. */
export const PAIR_GOOD: Record<ShownArea | "any", string[]> = {
  love: ["Saying thank you for something small.", "Making time for a proper catch-up."],
  work: ["Sharing what is on your plate this week.", "Helping each other with one task."],
  money: ["Planning something simple to look forward to.", "Settling a plan you have both been discussing."],
  feel: ["A walk together, or a call if you are apart.", "Slowing down together for an hour."],
  any: ["Making plans for the weekend.", "Settling one plan you both keep putting off.", "Sharing one good thing from your day."],
};

/** "Easier another day": pace and plans only, never a topic. */
export const PAIR_EASIER: Record<string, string> = {
  slowpart: "Big plans and big decisions suit a clearer day.",
  work: "Packed schedules. Leave some room in the day.",
  love: "Rushing anything. Give each other a little room.",
  feel: "A late, busy evening. Ending the day early suits you both.",
  money: "Big plans and big decisions suit a clearer day.",
  any: "Cramming too much in. One plan is plenty.",
};

export type LaneWord = "Easy for you both" | "Even" | "Slow for you both";

export interface PairWords {
  /** What the hour together suits, after "Good for ". Null when there is no hour. */
  suits: string | null;
  /** The share card's invitation ("Dinner, or chai?"). */
  ask: string | null;
  /** Morning, afternoon, evening, worded for both at once. */
  lane: { id: string; start: string; end: string; word: LaneWord }[];
  good: string[];
  easier: string[];
}

/** A small stable hash, so the same day always picks the same line (both phones, every open). */
function pick<T>(xs: T[], seed: string): T {
  let h = 2166136261;
  for (const c of seed) h = Math.imul(h ^ c.charCodeAt(0), 16777619);
  return xs[(h >>> 0) % xs.length];
}

const T = (s: string) => Date.parse(s);

/** Words for one shared day. `near`: both people are in the same city now. `sunset`: the first
 *  person's sunset (ISO), so a daylight idea is never offered for an evening hour.
 *  `shown`: each person's area scores, from their DayBrief. */
export function pairWords(day: SharedDay, opts: {
  near: boolean; sunset?: string | null;
  shown: [Record<ShownArea, number>, Record<ShownArea, number>];
}): PairWords {
  const lane = day.parts.map((p) => ({
    id: p.id, start: p.start, end: p.end,
    word: (p.easy ? "Easy for you both" : RANK[p.mine] <= RANK.careful && RANK[p.theirs] <= RANK.careful ? "Slow for you both" : "Even") as LaneWord,
  }));

  let suits: string | null = null, ask: string | null = null;
  if (day.hour) {
    const set = PAIR_HOUR[day.hour.lord ?? ""] ?? PAIR_HOUR.Moon;
    const afterSunset = opts.sunset ? T(day.hour.start) >= T(opts.sunset) : false;
    const ideas = (opts.near ? set.near : set.far).filter((x) => !(x.day && afterSunset));
    const idea = pick(ideas.length ? ideas : set.far, `${day.date}|hour`);
    suits = idea.suits;
    ask = idea.ask;
  }

  const [a, b] = opts.shown;
  const areas: ShownArea[] = ["love", "feel", "work", "money"];
  const both = (f: (x: number) => boolean) => areas.filter((k) => f(a[k]) && f(b[k]));
  const good: string[] = [];
  for (const k of both((x) => x > 0.5)) {
    const line = pick(PAIR_GOOD[k], `${day.date}|good|${k}`);
    if (!good.includes(line)) good.push(line);
  }
  for (const line of [pick(PAIR_GOOD.any, `${day.date}|any`), ...PAIR_GOOD.any]) {
    if (good.length >= 2) break;
    if (!good.includes(line)) good.push(line);
  }

  const easier: string[] = [];
  if (lane.some((p) => p.word === "Slow for you both")) easier.push(PAIR_EASIER.slowpart);
  for (const k of both((x) => x < -0.5)) {
    const line = PAIR_EASIER[k];
    if (!easier.includes(line)) easier.push(line);
  }
  if (!easier.length) easier.push(PAIR_EASIER.any);

  return { suits, ask, lane, good: good.slice(0, 3), easier: easier.slice(0, 2) };
}
