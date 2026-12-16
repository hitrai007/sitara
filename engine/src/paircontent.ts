// Words for "You and Riya" (11 Dec 2026, docs/pair-view.md). pair.ts works out the shared day as
// numbers; this file turns it into the lines both people read: what the hour together suits, the day
// together in three parts, what suits the two of you, what is easier another day, and the share card.
//
// Rules every line here keeps (Hitesh + Fable + Grok review, 10-11 Dec 2026):
// - It fits ANY pair: partner, parent, flatmate, friend, colleague. Never assumes you live together.
// - Nothing is ever split per person ("easy for you, slow for them" reads as blame and lets you
//   work out the friend's own day, which their consent does not cover).
// - "Go easy on" (was "Easier another day") talks only about pace and plans, never a topic (money,
//   family, the future, "the talk"), so no line can be quoted in an argument.
// - Dumb proof (1.0.4 plain-words pass, Fable review, Hitesh 11 Dec 2026): no idioms ("my treat",
//   "proper", "putting off", "on your plate", "room"), no vague "it", nothing romantic by accident
//   ("dates", "something new together"), nothing that hints a problem ("how you really are").
// - Never contradicts itself on one screen (rules G1 to G3 in pairWords) and meal asks follow the clock.
// - Says what a time SUITS, never what WILL happen. No money, health or legal advice. Nothing risky.
// - No em dashes. "{name}" is filled in by the app with the friend's first name.
// Template only: no AI call, no cost per view, the same words every time for the same day.

import type { Band, ShownArea } from "./rules.ts";
import type { SharedDay } from "./pair.ts";

const RANK: Record<Band, number> = { rough: 0, careful: 1, steady: 2, good: 3, strong: 4 };

/** One way to say what the hour suits. `ask` is the card's invitation, or "meal" for one that follows
 *  the clock (breakfast, lunch, tea or coffee, dinner); `day`: only before sunset; `decide`: a deciding
 *  idea, never shown on a day that says "Big decisions. Save those for another day." */
interface HourIdea { suits: string; ask: string; day?: boolean; decide?: boolean }

/** By the hour's planet. `near`: both in the same city. `far`: different cities, so a call. */
export const PAIR_HOUR: Record<string, { near: HourIdea[]; far: HourIdea[] }> = {
  Sun: {
    near: [
      { suits: "time outside together", ask: "A walk outside?", day: true },
      { suits: "talking through a plan you both care about", ask: "Talk things through?" },
      { suits: "telling each other what's going well", ask: "Coffee and a catch-up?" },
    ],
    far: [{ suits: "a call to share what's going well", ask: "Call then?" }],
  },
  Moon: {
    near: [
      { suits: "a slow meal, or a long talk with phones away", ask: "meal" },
      { suits: "asking each other how you are, and really listening", ask: "Tea together?" },
      { suits: "remembering good times you've shared", ask: "Tea and old photos?" },
    ],
    far: [{ suits: "a long call, or a long voice note", ask: "Call me?" }],
  },
  Mars: {
    near: [
      { suits: "a walk, or something active together", ask: "A walk?" },
      { suits: "finishing one small job together", ask: "Finish one small job together?" },
      { suits: "starting one small thing together", ask: "Start something small together?" },
    ],
    far: [{ suits: "a quick call to move one plan forward", ask: "Quick call?" }],
  },
  Mercury: {
    near: [
      { suits: "making plans together", ask: "Look at the week together?" },
      { suits: "a long chat and a good laugh", ask: "Catch up?" },
      { suits: "agreeing small things, like days and times", ask: "Pick a day and time?" },
    ],
    far: [{ suits: "a long, relaxed call", ask: "Long call then?" }],
  },
  Jupiter: {
    near: [
      { suits: "planning something to look forward to", ask: "Plan something fun?" },
      { suits: "saying thank you, and saying why", ask: "Tea, to say thank you?" },
      { suits: "doing something you both enjoy", ask: "Do something we both enjoy?" },
    ],
    far: [{ suits: "a call to plan something to look forward to", ask: "Call then?" }],
  },
  Venus: {
    near: [
      { suits: "a slow meal or a small treat, together", ask: "meal" },
      { suits: "music or a film together", ask: "Watch something?" },
      { suits: "saying one kind thing to each other", ask: "Coffee?" },
    ],
    far: [{ suits: "a warm call, or a kind message", ask: "Call then?" }],
  },
  Saturn: {
    near: [
      { suits: "a quiet hour together, no plans needed", ask: "A quiet hour together?" },
      { suits: "time together at a gentle pace", ask: "Tea?" },
      { suits: "choosing a day for something you both want to do", ask: "Pick a day together?", decide: true },
    ],
    far: [{ suits: "a calm, slow call", ask: "Call then?" }],
  },
};

/** The meal ask by the hour's start on the clock (11 Dec 2026): a 10am hour never says "Dinner?". */
export function mealAsk(startIso: string): string {
  const m = Number(startIso.slice(11, 13)) * 60 + Number(startIso.slice(14, 16));
  return m < 11 * 60 ? "Breakfast?" : m < 14 * 60 ? "Lunch?" : m < 18 * 60 ? "Tea or coffee?" : "Dinner?";
}

/** "Good for you two": by a life area both people score well on today. `decide` as above. */
interface GoodLine { text: string; decide?: boolean }
export const PAIR_GOOD: Record<ShownArea | "any", GoodLine[]> = {
  love: [{ text: "Saying thank you for something small." }, { text: "Making time for a long talk." }],
  work: [{ text: "Telling each other how your week looks." }, { text: "Helping each other with one task." }],
  money: [{ text: "Planning something simple to look forward to." }, { text: "Agreeing on one simple plan.", decide: true }],
  feel: [{ text: "A walk together, or a call if you are apart." }, { text: "A slow hour together, with no hurry." }],
  any: [{ text: "Making plans for next week." }, { text: "Choosing one thing to do together.", decide: true }, { text: "Sharing one good thing from your day." }],
};

/** "Go easy on": pace and plans only, never a topic. Each reads after the heading "Go easy on". */
export const PAIR_EASIER = {
  slowpart: "Big decisions. Save those for another day.",
  work: "A busy schedule. Leave free time in the day.",
  love: "Rushing each other. Give each other more time.",
  feel: "A late, busy evening. A quiet evening suits you both.",
  money: "Big decisions. Save those for another day.",
  any: "Extra plans. One plan together is enough.",
  /** "any" when a line above already says "plan" (rule G3). */
  any2: "Doing too much in one day. One thing together is enough.",
} as const;

export type LaneWord = "Easy for you both" | "Even" | "Slow for you both" | "Still easy" | "Still even" | "Still slow";
export type LaneTone = "easy" | "even" | "slow";

export interface PairWords {
  /** What the hour together suits, after "Good for ". Null when there is no hour. */
  suits: string | null;
  /** The share card's invitation ("Dinner?"). */
  ask: string | null;
  /** Morning, afternoon, evening, worded for both at once. A part that repeats the one before says
   *  "Still easy" (1.0.4, like your own reading). `tone` is for the colour. */
  lane: { id: string; start: string; end: string; word: LaneWord; tone: LaneTone }[];
  good: string[];
  /** Shown under "Go easy on". (Field name kept from 1.0.3 so older apps still read it.) */
  easier: string[];
}

/** A small stable hash, so the same day always picks the same line (both phones, every open). */
function pick<T>(xs: T[], seed: string): T {
  let h = 2166136261;
  for (const c of seed) h = Math.imul(h ^ c.charCodeAt(0), 16777619);
  return xs[(h >>> 0) % xs.length];
}

const T = (s: string) => Date.parse(s);
const PLAN = /\bplans?\b/i;
const FIRST: Record<LaneTone, LaneWord> = { easy: "Easy for you both", even: "Even", slow: "Slow for you both" };
const AGAIN: Record<LaneTone, LaneWord> = { easy: "Still easy", even: "Still even", slow: "Still slow" };

/** Words for one shared day. `near`: both people are in the same city now. `sunset`: the first
 *  person's sunset (ISO), so a daylight idea is never offered for an evening hour.
 *  `shown`: each person's area scores, from their DayBrief.
 *  Rules so lines never contradict on one screen (Fable review, 11 Dec 2026):
 *  G1 a day that says "Big decisions. Save those for another day." shows no deciding idea;
 *  G2 when the hour starts at 6pm or later, "A late, busy evening" gives way to the plain line;
 *  G3 no two lines on one screen both say "plan". */
export function pairWords(day: SharedDay, opts: {
  near: boolean; sunset?: string | null;
  shown: [Record<ShownArea, number>, Record<ShownArea, number>];
}): PairWords {
  const tones: LaneTone[] = day.parts.map((p) =>
    p.easy ? "easy" : RANK[p.mine] <= RANK.careful && RANK[p.theirs] <= RANK.careful ? "slow" : "even");
  const lane = day.parts.map((p, i) => ({
    id: p.id, start: p.start, end: p.end, tone: tones[i],
    word: i > 0 && tones[i] === tones[i - 1] ? AGAIN[tones[i]] : FIRST[tones[i]],
  }));

  const [a, b] = opts.shown;
  const areas: ShownArea[] = ["love", "feel", "work", "money"];
  const both = (f: (x: number) => boolean) => areas.filter((k) => f(a[k]) && f(b[k]));

  // "Go easy on" first: it decides which ideas may show (G1, G2).
  const lateHour = day.hour ? Number(day.hour.start.slice(11, 13)) >= 18 : false;
  const easierKeys: (keyof typeof PAIR_EASIER)[] = [];
  if (tones.includes("slow")) easierKeys.push("slowpart");
  for (const k of both((x) => x < -0.5)) easierKeys.push(k === "feel" && lateHour ? "any" : k);
  if (!easierKeys.length) easierKeys.push("any");
  const noDeciding = easierKeys.some((k) => PAIR_EASIER[k] === PAIR_EASIER.slowpart);

  let suits: string | null = null, ask: string | null = null;
  if (day.hour) {
    const set = PAIR_HOUR[day.hour.lord ?? ""] ?? PAIR_HOUR.Moon;
    const afterSunset = opts.sunset ? T(day.hour.start) >= T(opts.sunset) : false;
    // Never against either person's own day (17 Dec 2026, Fable): no long talk when either People row
    // is go-easy, nothing active when either is low on energy, no "starting" when either Work row says
    // finish things.
    const lowFor = (k: ShownArea) => a[k] <= 0 || b[k] <= 0;
    const against = (x: { suits: string }) => (lowFor("love") && /\blong (talk|chat|call)\b/.test(x.suits))
      || (lowFor("feel") && /\b(walk|active)\b/.test(x.suits)) || (lowFor("work") && /\bstarting\b/.test(x.suits));
    const ideas = (opts.near ? set.near : set.far).filter((x) => !(x.day && afterSunset) && !(x.decide && noDeciding) && !against(x));
    const idea = pick(ideas.length ? ideas : set.far, `${day.date}|hour`);
    suits = idea.suits;
    ask = idea.ask === "meal" ? mealAsk(day.hour.start) : idea.ask;
  }

  const shown: string[] = [suits ?? "", ask ?? ""];
  // Never two lines that say nearly the same thing (two or more shared longer words with the hour's).
  const words = (x: string) => new Set(x.toLowerCase().match(/[a-z']{4,}/g) ?? []);
  const hourWords = words(suits ?? "");
  const echoes = (x: string) => [...words(x)].filter((w) => hourWords.has(w)).length >= 2;
  const ok = (l: GoodLine) => !(l.decide && noDeciding) && !(PLAN.test(l.text) && shown.some((x) => PLAN.test(x))) && !echoes(l.text);
  const good: string[] = [];
  for (const k of both((x) => x > 0.5)) {
    const pool = PAIR_GOOD[k].filter(ok);
    if (!pool.length) continue;
    const line = pick(pool, `${day.date}|good|${k}`).text;
    if (!good.includes(line)) { good.push(line); shown.push(line); }
  }
  const any = PAIR_GOOD.any;
  for (const l of [pick(any, `${day.date}|any`), ...any]) {
    if (good.length >= 2) break;
    if (!good.includes(l.text) && ok(l)) { good.push(l.text); shown.push(l.text); }
  }
  // If the rules left too few, fill with lines that never clash.
  for (const l of [any[2], PAIR_GOOD.love[0], PAIR_GOOD.work[1]]) if (good.length < 2 && !good.includes(l.text) && !echoes(l.text)) good.push(l.text);

  const easier: string[] = [];
  for (const k of easierKeys) {
    let line: string = PAIR_EASIER[k];
    if (PLAN.test(line) && shown.some((x) => PLAN.test(x))) line = k === "any" ? PAIR_EASIER.any2 : line;
    if (!easier.includes(line)) { easier.push(line); shown.push(line); }
  }

  return { suits, ask, lane, good: good.slice(0, 3), easier: easier.slice(0, 2) };
}
