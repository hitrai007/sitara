// Template writer: turns a DayBrief (rules.ts) into the reading/v0 JSON the app reads
// (docs/reading-contract-v0.md). This is the deterministic fallback for the AI writer (step 4) and,
// until that lands, the writer itself. Every string follows docs/voice-guide.md. No em dashes.
//
// Port of the templates in tools/make_readings.py; test/reading.test.ts checks the output is
// identical to the approved mocks in mocks/readings/.

import { band, type Band, type DayBrief, pickIndex, type PrevDay, type RulesVersion, scoreDay, type ShownArea } from "./rules.ts";
import { SMALL_GET_MOVING_SKIP, SMALL_HOLD_BACK_SKIP, SMALL_LOW_ENERGY_SKIP, TOPIC_FLAVOUR } from "./content.ts";
import { pickSmallThing, SMALL_PREFIX, type SmallContext } from "./smallthing.ts";

/** "2026-12-01T16:05:00+05:30" to "4:05pm", read from the string's own local time. */
export function clock(s: string): string {
  const hh = Number(s.slice(11, 13)), mm = Number(s.slice(14, 16));
  const suffix = hh < 12 ? "am" : "pm";
  const h12 = hh % 12 || 12;
  return mm === 0 ? `${h12}${suffix}` : `${h12}:${String(mm).padStart(2, "0")}${suffix}`;
}
export function span(a: string, b: string): string {
  let ca = clock(a);
  const cb = clock(b);
  if (ca.slice(-2) === cb.slice(-2)) ca = ca.slice(0, -2);
  return `${ca} to ${cb}`;
}
const cap = (s: string) => s[0].toUpperCase() + s.slice(1);
const lowerFirst = (s: string) => s[0].toLowerCase() + s.slice(1);

/** The line under the headline, by the day's area and its direction (17 Dec 2026, approved by Hitesh
 *  after the misread test and Fable's audit; docs/review/reading-lines-2026-12-17.md). Before, every
 *  area read "Today leans towards <area>", which people took as a prediction ("money will come in")
 *  and which ignored whether the area's own row said good or hold back. Now the line says what the day
 *  suits, and it points the same way as the area's row in What moved today. "health" reads as energy,
 *  "mind" as thoughts and plans; both show as the How you feel row. */
type Dir = "good" | "hold";
const THEME_LINE: Record<string, Record<Dir, string>> = {
  love: {
    good: "A good day to spend time with someone close to you, or to call them.",
    hold: "A day to listen more than you talk. If a serious talk can wait, another day suits it better.",
  },
  work: {
    good: "A good day to get through the tasks on your list.",
    hold: "A day to finish tasks you've started, and leave new ones for another day.",
  },
  money: {
    good: "A good day to sort out money, like paying a bill or planning this month's spending.",
    hold: "A day to spend only on what you need. If a big purchase can wait, another day suits it better.",
  },
  health: {
    good: "A good day for a walk or something active you enjoy.",
    hold: "Energy is lower than usual, and that's the day, not you. A short to-do list and an earlier night help.",
  },
  mind: {
    good: "A good day to sit down and plan the week ahead.",
    hold: "A day for thinking more than deciding. If a thought keeps coming back, writing it down helps.",
  },
};
/** The line under the headline on someone else's day ({name} is filled by the app). Every go-easy day
 *  reads the same, about pace only (17 Dec 2026). */
const THEME_THIRD: Record<string, Record<Dir, string>> = {
  love: { good: "A good day for {name} to spend time with someone close.", hold: "A day that suits {name} going at an easy pace." },
  work: { good: "A good day for {name} to get through tasks.", hold: "A day that suits {name} going at an easy pace." },
  money: { good: "A good day for {name} to sort out bills.", hold: "A day that suits {name} going at an easy pace." },
  health: { good: "A good day for {name} to get moving, like a walk.", hold: "A day that suits {name} going at an easy pace." },
  mind: { good: "A good day for {name} to plan ahead.", hold: "A day that suits {name} going at an easy pace." },
};
/** The same line once the day's parts are behind you, written whole: the old evening line cut the day
 *  line to its first sentence, which dropped the direction ("The day still leans towards money and the
 *  practical side of life" above "Money · hold back", Hitesh, 16 Dec 2026). */
const THEME_EVENING: Record<string, Record<Dir, string>> = {
  love: { good: "This evening still suits time with someone close to you.", hold: "This evening still suits listening more than talking." },
  work: { good: "This evening still suits finishing a task, if you want to.", hold: "This evening suits finishing what you started, not starting something new." },
  money: { good: "This evening still suits paying a bill or planning your spending.", hold: "This evening suits spending only on what you need." },
  health: { good: "This evening still suits something active at home, or a short walk.", hold: "An earlier night suits this evening." },
  mind: { good: "This evening still suits sitting down to plan.", hold: "This evening suits writing thoughts down more than deciding." },
};
/** When the same area and direction carry over from the day before (6 Dec 2026, Hitesh: three days
 *  running read the same line). The Moon spends about two and a quarter days in a sign, so the same
 *  area often leads two or three days in a row: true, but it must not read like a copy. The line says
 *  it carries on, then a different angle on the same area. Also the Yesterday line: "We read it as
 *  <phrase>." Used only when yesterday's direction matches today's; if it flipped, the normal line shows. */
const THEME_STILL: Record<string, Record<Dir, string>> = {
  love: { good: "a good day for time with people", hold: "a day to listen more than you talk" },
  work: { good: "a good day for getting tasks done", hold: "a day for finishing, not starting" },
  money: { good: "a good day to sort out money", hold: "a day to spend only on what you need" },
  health: { good: "a good day to get moving", hold: "a day for a slower pace" },
  mind: { good: "a good day for planning", hold: "a day for thinking more than deciding" },
};
export const THEME_ANGLES: Record<string, Record<Dir, string[]>> = {
  love: {
    good: [
      "A message to someone you haven't spoken to in a while suits the day.",
      "A small favour for someone suits the day.",
      "An unhurried talk with one person suits the day.",
    ],
    hold: [
      "A short, kind message is enough.",
      "A quiet talk with one person suits the day.",
      "Letting the other person finish before you reply helps.",
    ],
  },
  work: {
    good: [
      "Following up on a task you've started suits the day.",
      "Checking small details in your work suits the day.",
      "One task at a time suits the day.",
    ],
    hold: [
      "Small leftover tasks suit the day.",
      "Checking small details in your work suits the day.",
      "Clearing your inbox or desk suits the day.",
    ],
  },
  money: {
    good: [
      "Sorting bills, receipts and forms suits the day.",
      "Checking what's due this month suits the day.",
      "Working out what you need to spend this month suits the day.",
    ],
    hold: [
      "Writing down what you need to buy this month helps.",
      "A look at small daily costs, like food and travel, helps.",
      "If you're unsure about buying something, leaving it for another day helps.",
    ],
  },
  health: {
    good: [
      "A short walk suits the day.", "Your usual routine suits the day.",
      "Something active you enjoy suits the day.",
    ],
    hold: ["A short rest during the day helps.", "An earlier night helps.", "A short to-do list helps."],
  },
  mind: {
    good: [
      "A quiet hour on your own suits the day.", "Writing things down suits the day.",
      "Thinking one plan through suits the day.",
    ],
    hold: [
      "Thinking one thing through slowly helps.",
      "Tidying the plans you already have helps more than making new ones.",
      "Writing things down helps.",
    ],
  },
};
/** The day's area in the part that holds the good hour, when the hour's own line for that area does
 *  not fit (time of day or direction): "From 4:10pm, a good time for <use>." */
export const AREA_USE: Record<string, Record<Dir, string[]>> = {
  love: {
    good: ["being with someone close to you", "calling someone you care about", "making plans with someone"],
    hold: ["a short, kind message to someone", "listening to someone close to you", "a quiet catch-up with one person"],
  },
  work: {
    good: ["following up on a task you've started", "getting a task on your list done", "work that's already under way"],
    hold: ["finishing a task you've started", "small leftover tasks", "tidying your inbox or desk"],
  },
  money: {
    good: ["paying a bill or planning your spending", "sorting bills, receipts and forms", "checking what's due this month"],
    hold: ["writing down what you need to buy", "looking over this week's spending", "a list of what you really need"],
  },
  health: {
    good: ["a short walk", "something active you enjoy", "some light exercise"],
    hold: ["the one task you most want done today", "the first task on a short to-do list", "one task, done without rushing"],
  },
  mind: {
    good: ["planning the week ahead", "writing a to-do list", "thinking through a plan"],
    hold: ["writing down what's on your mind", "thinking one thing through slowly", "a quiet hour on your own"],
  },
};
/** Lines before 17 Dec 2026, kept only to read the area back from old stored readings. */
const LEGACY_THEME: Record<string, string> = {
  love: "Today leans towards the people around you. Conversations go further than tasks.",
  work: "Today leans towards work and getting things done. Steady effort counts more than talk.",
  money: "Today leans towards money and the practical side of life. A good day for small, everyday money tasks.",
  health: "Today leans towards your body and energy. How you pace yourself shapes the day.",
  mind: "Today leans inward, towards your thoughts and plans. Quiet time helps.",
};
/** How a day compares with the one before, by tone. */
const TONE_RANK: Record<string, number> = { rough: 0, careful: 1, steady: 2, split: 2, good: 3, strong: 4 };
/** The area the theme of a stored reading leaned to: its topic_area, or (readings before 6 Dec 2026)
 *  read back from its theme line. */
// deno-lint-ignore no-explicit-any
export function themeAreaOf(reading: any): string | null {
  if (!reading) return null;
  if (typeof reading.topic_area === "string") return reading.topic_area;
  const t = reading.home?.theme;
  return Object.entries(LEGACY_THEME).find(([, line]) => line === t)?.[0] ?? null;
}
/** Headlines with the times taken out, to tell whether two days read the same. */
export const headlineShape = (h: string | undefined | null) =>
  String(h ?? "").toLowerCase().replace(/\d{1,2}(:\d{2})?\s?(am|pm)/g, "T").replace(/[^a-z t]/g, "").replace(/\s+/g, " ").trim();
/** Other ways to say the common headlines, used when the template's headline would read the same as
 *  the day before (6 Dec 2026). {t} is the hour, {p} the part of day. */
const HEADLINE_ALT: [RegExp, string[]][] = [
  [/^An ordinary day, with its best hour at (.+)\.$/, ["An ordinary day. Its best hour is {1}.", "A plain day, with its best hour at {1}."]],
  [/^A good day, with your best hour at (.+)\.$/, ["An easy day, with your best hour at {1}.", "A good day. Your best hour is {1}."]],
  [/^A strong (\w+), with its best hour at (.+)\.$/, ["A bright {1}. Its best hour is {2}.", "A strong {1}. Your best hour is {2}."]],
  [/^A good day, at its best from (.+)\.$/, ["An easy day, at its best from {1}.", "A good day. Your best hour is {1}."]],
  [/^A slow start that should feel easier from (.+)\.$/, ["A slow start. It should ease from {1}.", "A gentle start, easier from {1}."]],
  [/^A quiet day that moves at its own pace\.$/, ["A quiet day, at its own pace.", "An unhurried day with no hour that stands out."]],
];

const FEEL: Record<Band, string> = {
  strong: "Clear and bright", good: "Easy", steady: "Ordinary", careful: "Slow to get going", rough: "Low and slow",
};
/** Rotating variants for stock phrases (round 2 lines, 4 Dec 2026). One is picked per day per
 *  person; a line shown in the last 7 days is skipped, and if every line in a pool was shown, the
 *  least recently used comes back. {t} is replaced with a clock time. */
export const POOLS: Record<string, string[]> = {
  /** A: ordinary morning. */
  morning_steady: [
    "An ordinary start, good for small jobs.", "Small tasks go quickly this morning.",
    "A plain start, fine for everyday tasks.", "A regular morning, good for small tasks.",
    "An unhurried start, which suits routine work.",
  ],
  /** B: quiet evening. */
  evening_steady: [
    "A quiet evening, with nothing pressing.", "A quiet evening, fine for resting.",
    "A calm evening, fine at your own pace.", "A calm evening, with no need to rush.",
    "A plain evening, good for winding down.",
  ],
  /** Evening lines on a People-good day (17 Dec 2026: "Good for unhurried time with people." was the
   *  most repeated sentence, on up to 37% of one person's days). */
  evening_good_people: [
    "Good for unhurried time with people.", "A good evening for time with friends or family.",
    "Good for an easy evening with people you like.",
  ],
  evening_strong_people: [
    "Good for plans with people, if you have any.", "A good evening to see people, if you have plans.",
  ],
  /** The rest of an ordinary part beside its slow patch (rotates, 17 Dec 2026). */
  rest_steady: ["is ordinary, with nothing pressing", "is ordinary, fine for anything on your list", "is plain, with no rush in it"],
  /** C: ordinary afternoon. */
  afternoon_steady: [
    "Fine for routine work and small jobs.", "An ordinary afternoon, good for routine tasks.", "An ordinary afternoon, easy to work through.",
    "A smooth afternoon, fine for routine work.", "A plain afternoon, fine for everyday tasks.",
  ],
  /** D: energy low. */
  feel_low: [
    "A slower pace suits the day, so plan fewer tasks.",
    "A slower pace suits the day, with small breaks.", "A gentler pace suits the day.",
  ],
  /** E: energy high. */
  feel_high: [
    "A good day for a walk or something active.", "Something active suits the day.",
    "A good day to get moving, like a walk.",
  ],
  /** F: work moving. */
  work_up: [
    "A good day to follow up on a task you've started.", "A good day to carry on with a task you've started.",
    "A good day for work that's already under way.",
  ],
  /** G: work slower. */
  work_down: [
    "A day to finish tasks you've started, not begin new ones.", "Small unfinished tasks suit the day better than new ones.",
    "Finishing suits the day more than starting.",
  ],
  /** H: money careful. */
  money_down: [
    "Big purchases can wait for another day.", "Buying things you don't need can wait for another day.",
    "Spend on what you need, and leave the rest for another day.",
  ],
  /** Money good (17 Dec 2026; was "A calm day for everyday money things, like bills and lists."). */
  money_up: [
    "A good day to check what's due this month.", "A good day to sort bills, receipts and forms.",
    "A good day to work out what you need to spend this month.",
  ],
  /** People good and hold-back (17 Dec 2026). */
  people_up: [
    "A good day to spend time with someone close to you.", "A good day to call or message someone you care about.",
    "A good day to make plans with someone.",
  ],
  people_down: [
    "A day to listen more than you talk.", "Short, kind messages suit the day more than a serious talk.",
    "Letting the other person finish before you reply helps.",
  ],
  /** How you feel on a thoughts-and-plans day (17 Dec 2026). */
  mind_up: ["A good day to make a to-do list for the week.", "A good day to plan something you want to do."],
  mind_down: ["Writing down what's on your mind helps more than deciding now.", "A day to think things over, and decide another day."],
  /** The slow patch, three ways it is built (17 Dec 2026: the same sentence showed 14 days out of
   *  14). {a} and {b} are its start and end. */
  patch_lead: [
    "A slow patch from {a} to {b}, better for routine tasks than for starting something new.",
    "From {a} to {b} is a slow patch, so keep that time for everyday tasks.",
    "{a} to {b} is a slow patch, better kept for routine tasks.",
    "A slow patch from {a} to {b}, good for chores and routine work.",
  ],
  patch_then: ["Then a slow patch from {a} to {b}, for routine tasks.", "Then a slow patch from {a} to {b}, for everyday tasks."],
  patch_carried: ["The slow patch runs on until {b}.", "The slow patch lasts until {b}, so keep to routine tasks until then."],
  /** Shorter forms for a part that also holds the good hour, so the line stays readable. */
  patch_short: ["A slow patch from {a} to {b}, for routine tasks.", "{a} to {b} is a slow patch, for everyday tasks."],
  /** I: opened inside the good hour. */
  during: ["You're in your good hour now, until {t}.", "Your good hour is now, until {t}."],
  /** J: "it's not you" on hard days, inside the headline. */
  not_you: ["and it isn't you", "and that's the day, not you"],
  /** K: line under the headline when there is no good hour. */
  no_hour: [
    "Nothing today needs rushing.", "No hour stands out, so any time works.",
    "Your own pace is fine today.", "Any time of day works today.",
  ],
  /** Evening headline after the good hour, by the evening's band (was "A bright evening." every time). */
  after_strong: [
    "A bright evening.", "The evening stays lively.", "An evening with energy left in it.", "A lively end to the day.",
  ],
  after_good: [
    "A warm, easy evening.", "An easy end to the day.", "A relaxed evening.", "A comfortable evening.", "An evening with an easy feel.",
  ],
  after_steady: ["A calm end to the day.", "A quiet evening.", "A settled evening.", "A plain, calm evening.", "An ordinary evening."],
  /** Openings for the line under the headline when the hour has a use. */
  suits_open: ["It's a good hour for {use}.", "That hour suits {use}.", "A good hour for {use}."],
};

const PART_LINE: Record<string, Record<Band, string>> = {
  morning: {
    strong: "If something hard is waiting, the morning is a good time for it.", good: "A good morning for a task you want to get done.",
    steady: "@morning_steady",
    careful: "A slower morning, good for tasks already on your list.",
    rough: "A slow start. Doing only what has to be done is enough.",
  },
  afternoon: {
    strong: "A strong stretch, good for your most important task.", good: "A good afternoon for getting tasks done.",
    steady: "@afternoon_steady", careful: "A slower afternoon, so plan fewer tasks for it.",
    rough: "A slower afternoon, so a light plan is enough.",
  },
  evening: {
    strong: "@evening_strong_people", good: "@evening_good_people",
    steady: "@evening_steady",
    careful: "A light evening is best. Decisions can wait.",
    rough: "An evening for rest and an earlier night.",
  },
};
/** How the rest of a part reads beside its slow patch, by the part's band (9 Dec 2026). */
const REST_OF_PART: Record<Band, string> = {
  strong: "moves easily", good: "moves easily", steady: "@rest_steady",
  careful: "is slower, so plan fewer tasks for it", rough: "is slower, so a light plan is enough",
};
const PART_FEEL_OVERRIDE: Record<string, Partial<Record<Band, string>>> = {
  afternoon: { careful: "Slower" }, evening: { careful: "Slow and quiet", rough: "Low-key" },
};
/** "Still ..." forms for a part that repeats the label before it. */
const STILL: Record<string, string> = {
  "Clear and bright": "Still clear and bright", Easy: "Still easy", Ordinary: "Still ordinary",
  "Slow to get going": "Still slow", "Low and slow": "Still low and slow", Slower: "Still slower",
};
const PART_META = {
  morning: ["Morning", "until 12pm"], afternoon: ["Afternoon", "12 to 5pm"], evening: ["Evening", "5 to 10pm"],
} as const;
const AREA_NAME: Record<ShownArea, string> = { love: "People", work: "Work", money: "Money", feel: "How you feel" };
const key = (a: string, pos: boolean) => `${a}:${pos}`;
/** What the good hour suits: the hour's own line for the day's area (good days only, rules.ts), else a
 *  plain use written for the area and its direction. Picked by person and date only, so "Tomorrow's good
 *  hour" shown today matches the next day's own reading, and the AI writer gets the same words. */
export function hourUse(b: DayBrief): string {
  const uses = AREA_USE[b.topic_area][b.theme_good === false ? "hold" : "good"];
  // Next line each day (by day number, offset per person), so two days running never share it.
  const day = Math.floor(Date.parse(b.date + "T12:00:00Z") / 86400e3);
  return b.theme_use ?? uses[(day + pickIndex(uses.length, b.user_id, "", "area_use")) % uses.length];
}
/** Row labels in What moved today (17 Dec 2026): short actions, never a bare mood word. "Money · good"
 *  read as money coming in, or as an order to spend (Hitesh). "mind" is the How you feel row on a day
 *  whose area is thoughts and plans. */
const WORD: Record<string, string> = {
  "love:true": "reach out", "love:false": "listen first", "work:true": "keep going", "work:false": "finish things",
  "money:true": "sort out bills", "money:false": "only what you need", "feel:true": "get moving", "feel:false": "slow down",
  "mind:true": "plan ahead", "mind:false": "write it down",
};
const TEXT: Record<string, string> = {
  "love:true": "@people_up", "love:false": "@people_down",
  "work:true": "@work_up", "work:false": "@work_down",
  "money:true": "@money_up", "money:false": "@money_down",
  "feel:true": "@feel_high", "feel:false": "@feel_low",
  "mind:true": "@mind_up", "mind:false": "@mind_down",
};
const EVENING_TEXT: Record<string, string> = {
  "love:true": "If someone has been on your mind, tonight is a good time to reach out.",
  "love:false": "Keep tonight's conversations light.",
  "work:true": "A good evening to finish a task you started, if you want to.",
  "work:false": "Leave new work for another day.",
  "money:true": "A good evening to plan this week's spending.",
  "money:false": "Big purchases can wait for another day.",
  "feel:true": "A short walk or a stretch suits tonight.",
  "feel:false": "Wind down a little earlier than usual.",
  "mind:true": "A good evening to write a to-do list for tomorrow.",
  "mind:false": "Write down what's on your mind, and decide another day.",
};

export interface Lookahead {
  /** "tomorrow", a weekday name ("Friday") for the next lighter day, or null if none is known. */
  lighter_next?: string | null;
  /** Tomorrow's best window line (window_lines.best of tomorrow's reading), if known. */
  next_hour?: { start: string; end: string; text?: string; hold?: boolean } | null;
  /** Rotating lines (POOLS) shown in the last 7 days, oldest first, so none repeats within a week. */
  recent?: string[];
}

// deno-lint-ignore no-explicit-any
export function renderReading(b: DayBrief, firstName: string, prev: any | null, look: Lookahead = {}) {
  const { known, best, hard, split, before, after } = b;
  const tone = b.tone;
  const prevHard = !!prev && !!prev.hard;
  // The hour's use is the day's area (17 Dec 2026): the hour's own line for that area (theme_use), else
  // a plain one for the area and direction (AREA_USE). The good hour row, the push and the day part all
  // name the same thing for the same hour, and it always points the day's way.
  const hs = b.hour_start, he = b.hour_end;
  const t = best ? clock(hs!) : null;

  // Rotating lines: skip any shown in the last 7 days (look.recent, oldest first) or already used
  // today; if all were, take the least recently used. lines_used goes back to the caller to store.
  const recentLines = look.recent ?? [];
  const used: string[] = [];
  const pick = (pool: string): string => {
    const lines = POOLS[pool];
    const start = pickIndex(lines.length, b.user_id, b.date, pool);
    const order = lines.map((_, k) => lines[(start + k) % lines.length]);
    const line = order.find((l) => !recentLines.includes(l) && !used.includes(l)) ??
      order.filter((l) => !used.includes(l)).sort((x, y) => recentLines.lastIndexOf(x) - recentLines.lastIndexOf(y))[0] ?? order[0];
    used.push(line);
    return line;
  };
  const fill = (s: string) => s.startsWith("@") ? pick(s.slice(1)) : s;
  // Picked by person and date only (not by the last 7 days), so "Tomorrow's good hour" shown today is
  // the same line the next day's own reading has.
  const suits = hourUse(b);
  // A split day that starts slower on paper but whose morning still bands easy reads as a good day,
  // so the headline never says "slow start" above "An easy start" (Grok review, days 1 and 16).
  const easyMorning = split && after.v > before.v && ["good", "strong", "steady"].includes(b.parts[0]?.band);
  const hardCopy = hard && !easyMorning;
  // "Not you" once per screen (D1): a go-easy energy day already says it in the line under the headline.
  const notYou = hardCopy && !(b.topic_area === "health" && b.theme_good === false) ? pick("not_you") : "";
  const nY = notYou ? `, ${notYou}` : "";
  const part = b.part_of_day;
  const window = best ? `around ${span(hs!, he!)}` : null;
  // The parts as the screen shows them (17 Dec 2026, Fable's audit): a promise about later in the day
  // ("lighter from 6pm", "the rest of the day stays easy") is made only when the parts from the good
  // hour on really read that way.
  const RANK: Record<Band, number> = { rough: 0, careful: 1, steady: 2, good: 3, strong: 4 };
  const PART_ORDER = ["morning", "afternoon", "evening"];
  const hourPartI = PART_ORDER.indexOf(b.part_of_day ?? "");
  const fromHour = (b.parts ?? []).filter((x) => PART_ORDER.indexOf(x.id) >= hourPartI);
  const afterHour = (b.parts ?? []).filter((x) => PART_ORDER.indexOf(x.id) > hourPartI);
  const lighterAfter = !!best && fromHour.length > 0 && fromHour.every((x) => RANK[x.band] >= RANK.steady);
  const energyLow = (b.shown?.feel ?? 0) <= 0;
  // "A slower day" in the headline only when the line under it also goes easy (never above "A good day
  // to get through the tasks on your list").
  const slowerDay = energyLow && b.theme_good === false;

  let lift: string | null = null;
  if (hardCopy && look.lighter_next) lift = look.lighter_next === "tomorrow" ? "Tomorrow starts lighter." : `${look.lighter_next} looks lighter.`;

  // Headline: forecast first, with the exact hour. Never an order, never a personality word.
  let headline: string;
  if (!best) headline = "A quiet day that moves at its own pace.";
  else if (!known) {
    const mood = tone === "steady" && slowerDay ? "A slower day"
      : { strong: "A bright day", good: "A good day", steady: "An ordinary day", careful: "A slower day", rough: "A slower day", split: "A day of two halves" }[tone];
    headline = hardCopy || tone === "steady" ? `${mood}, easier in the ${part}.` : `${mood}, at its best in the ${part}.`;
  } else if (easyMorning) {
    headline = b.parts[0].band !== "steady" ? `A good day, at its best from ${t}.`
      : slowerDay ? `A slower day, with its best hour at ${t}.` : `An ordinary day, with its best hour at ${t}.`;
  }
  else if (hard && prevHard) {
    headline = `A slower day${nY}. Your good hour is ${t}.`;
  } else if (split && after.v > before.v) {
    const bb = band(before.v, b.rules);
    headline = bb === "rough" || bb === "careful"
      ? `A heavy start${nY}. ` + (lighterAfter ? `It should feel lighter from ${t}.` : `Your good hour is ${t}.`)
      : bb === "steady" ? (lighterAfter ? `A slow start that should feel easier from ${t}.` : `A slow start. Your good hour is ${t}.`) : `A good day, at its best from ${t}.`;
  } else if (split) {
    // "A strong start" only when the morning row really is strong, the hour is in the morning and
    // energy is not low (Fable, 17 Dec 2026: 9 of 14 split screens said it falsely).
    headline = b.parts?.[0]?.band === "strong" && part === "morning" && !energyLow
      ? `A strong start, with its best hour at ${t}.`
      : slowerDay ? `A slower day, with its best hour at ${t}.` : energyLow ? `An ordinary day, with its best hour at ${t}.` : `A good day, with your best hour at ${t}.`;
  }
  else if (hard) {
    // Name the heavy part only if its row really reads low: "A heavy morning" above an "Even"
    // Morning row contradicted itself (24-person comparison, 7 Dec 2026). Parts before the good
    // hour's part are checked, lowest first; if none reads low, the day as a whole is named.
    const ORDER = ["morning", "afternoon", "evening"];
    const low = (b.parts ?? [])
      .filter((x) => ORDER.indexOf(x.id) < ORDER.indexOf(part) && (x.band === "careful" || x.band === "rough"))
      .sort((x, y) => (x.band === "rough" ? 0 : 1) - (y.band === "rough" ? 0 : 1));
    const lead = b.rules !== "v2" ? (part !== "morning" ? "A heavy morning" : "A slower day")
      : part !== "morning" && low.length ? `A heavy ${low[0].id}` : "A slower day";
    headline = `${lead}${nY}. ` + (part !== "morning" && lighterAfter ? `It should feel lighter from ${t}.` : `Your good hour is ${t}.`);
  } else if (tone === "strong" && b.parts?.find((x) => x.id === part)?.band === "strong") headline = `A strong ${part}, with its best hour at ${t}.`;
  else if (tone === "strong") headline = `A good day, with your best hour at ${t}.`;
  else if (tone === "good") headline = `A good day, with your best hour at ${t}.`;
  else headline = slowerDay ? `A slower day, with its best hour at ${t}.` : `An ordinary day, with its best hour at ${t}.`;

  // Never the same headline as the day before, times aside (6 Dec 2026).
  const prevHeadline: string | undefined = prev?.home?.headlines?.before ?? prev?.home?.headline;
  if (prevHeadline && headlineShape(headline) === headlineShape(prevHeadline)) {
    for (const [re, alts] of HEADLINE_ALT) {
      const m = headline.match(re);
      if (!m) continue;
      const fillAlt = (a: string) => a.replace(/\{(\d)\}/g, (_x, n) => m[Number(n)]);
      headline = fillAlt(alts.find((a) => headlineShape(fillAlt(a)) !== headlineShape(prevHeadline)) ?? alts[0]);
      break;
    }
  }

  // The line under it: what to make of it. A use for the hour only when the engine gives one.
  let under: string;
  if (!best) under = pick("no_hour");
  else if (!known) {
    under = `Your good window is ${window}.`;
    if (prev === null) under += " We don't have your birth time, so this is a window rather than an exact hour.";
  } else if (hardCopy) {
    // A use that already carries its own "if" keeps only that one.
    under = prevHard && lift ? `Today asks for less. ${lift}`
      : suits ? `${t} suits ${suits}${/\bif\b/.test(suits) ? "." : ", if you feel like it."}`
      : `From ${t}, the day should ask less of you.`;
    if (lift && !prevHard) under += ` ${lift}`;
  } else if (suits) {
    under = pick("suits_open").replace("{use}", suits);
  } else under = `${t} is your good hour, for anything that can wait.`;

  // Push: the same hour, written the same way.
  const leadPhrase = headline.split(",")[0].split(". ")[0].split(" that ")[0].replace(/\.+$/, "");
  let notification: string;
  if (!best) notification = headline;
  else if (!known) notification = `${leadPhrase}. ${cap(window!)} is your good window.`;
  else if (hardCopy) notification = `${leadPhrase}. ` + (/lighter from/.test(headline) ? `It should feel lighter from ${t}.` : /easier from/.test(headline) ? `It should feel easier from ${t}.` : `Your good hour is ${t}.`);
  else if (suits) notification = `${leadPhrase}. ${t} is a good hour for ${suits}.`;
  else notification = `${leadPhrase}. ${t} is your good hour, if something can wait.`;
  // Push max 90 characters. If the use makes it longer, fall back to the shorter form without it.
  if (notification.length > 90 && suits && !hardCopy && known) notification = `${leadPhrase}. ${t} is your good hour.`;
  if (notification.length > 90) {
    const cut = notification.slice(0, 87);
    const i = cut.lastIndexOf(" ");
    notification = (i >= 0 ? cut.slice(0, i) : cut) + "...";
  }

  // Opened during or after the hour.
  let during: string | null = null, later: { headline: string; summary: string } | null = null;
  if (best) {
    during = `You're in your good hour now, until ${clock(he!)}.`;
    // From the parts the screen shows after the hour's part, the lowest of them; none left, no sentence.
    // Only when every part left reads the same; else name the slower part, or say nothing (Fable, 2nd pass).
    const same = afterHour.length > 0 && afterHour.every((x) => x.band === afterHour[0].band);
    const restBand = same ? afterHour[0].band : null;
    const slowLeft = !same ? afterHour.find((x) => x.band === "careful" || x.band === "rough") : undefined;
    const rest = slowLeft ? `The ${slowLeft.id} is slower, so a light pace is best then.` : restBand ? {
      strong: "The rest of the day stays lively.", good: "The rest of the day stays easy.",
      steady: "The rest of the day stays ordinary.", careful: "The rest of the day is slower, so a light pace is best.",
      rough: "The rest of the day is slower, so a light pace is best.",
    }[restBand] : "";
    const nh = known && look.next_hour?.start ? clock(look.next_hour.start) : null;
    let nxt: string;
    if (lift === "Tomorrow starts lighter.") nxt = nh ? `Tomorrow starts lighter, and its good hour starts at ${nh}.` : "Tomorrow starts lighter.";
    else if (nh) nxt = `Tomorrow's good hour starts at ${nh}.` + (lift ? ` ${lift}` : "");
    else nxt = lift || (known ? "Tomorrow has its own good hour." : "Tomorrow has its own good window.");
    const leadLater = known ? `Your good hour was at ${t}.` : `Your good window was ${window}.`;
    later = { headline: rest ? `${leadLater} ${rest}` : leadLater, summary: nxt };
  }

  const bestLine = best
    ? { start: hs!, end: he!, text: suits ? `Good for ${suits}.` : "Your good hour today." }
    : null;
  // Whenever a part mentions the slow patch, its row shows too (Fable 2nd pass).
  const avoidWin = b.avoid ?? (b.rahu && b.parts.some((x) => x.has_rk) ? b.rahu : null);
  const avoidLine = avoidWin ? { start: avoidWin.start, end: avoidWin.end, text: "Better for routine tasks than for starting something new." } : null;

  // Chapters: before your hour, your hour, after it.
  const chapterText = (bnd: Band, when: "before" | "after") => when === "before"
    ? { strong: "Steady work. Anything big fits your hour better.", good: "Steady work. Anything big fits your hour better.",
      steady: "Ordinary pace, good for small things.", careful: "A slower stretch, better for finishing than starting.",
      rough: "A slower stretch, better for finishing than starting." }[bnd]
    : { strong: "Good for carrying on with what you started.", good: "Good for carrying on with what you started.", steady: "A light pace suits it.",
      careful: "A light evening suits it, and an earlier night.", rough: "A light evening suits it, and an earlier night." }[bnd];
  const chapters: { label: string; text: string }[] = [];
  if (best) {
    chapters.push({ label: `Until ${clock(hs!)}`, text: chapterText(b.chapter_before_band, "before") });
    chapters.push({ label: span(hs!, he!), text: "Your good hour, if a task needs it." });
    chapters.push({ label: "After that", text: chapterText(b.chapter_after_band, "after") + (lift ? ` ${lift}` : "") });
  }

  // Areas (older field): only the ones that moved.
  const s2 = b.shown;
  const sentences: Record<string, string> = {
    "work:true": "@work_up",
    "work:false": "Better for finishing what you started." + (t && known ? ` New things sit better after ${t}.` : ""),
    "money:true": "A good day to sort out money, like paying a bill.",
    "money:false": "@money_down",
    "love:true": "People close to you are easy to reach. A good day for making plans together.",
    "love:false": "Listen first, and keep plans light.",
    "feel:true": "@feel_high",
    "feel:false": "A slower pace suits the day, so plan fewer tasks.",
  };
  const shownKeys = Object.keys(s2) as ShownArea[];
  const moved = shownKeys.filter((a) => Math.abs(s2[a]) > 1).sort((x, y) => Math.abs(s2[y]) - Math.abs(s2[x])).slice(0, 3);
  const areas = moved.map((a) => ({ area: a, band: band(s2[a], b.rules), lean: s2[a] > 0, text: fill(sentences[key(a, s2[a] > 0)]) }));

  // v0.5 layer: theme, the day in parts, time-aware headlines, areas now and tonight, tagged why.
  // The line under the headline (17 Dec 2026): the day's area and its direction, from THEME_LINE.
  // A carry-over ("Today is still ...") only when yesterday had the same area AND the same direction;
  // if the direction flipped, the plain line shows, so "still" never joins two different days.
  const area = b.topic_area;
  const dir: Dir = b.theme_good === false ? "hold" : "good";
  let theme = THEME_LINE[area][dir];
  let themePast = `We read it as ${THEME_STILL[area][dir]}.`;
  const prevArea = themeAreaOf(prev);
  const prevGood: boolean | undefined = typeof prev?.theme_good === "boolean" ? prev.theme_good : undefined;
  if (prevArea === area && prevGood === (dir === "good")) {
    const diff = (TONE_RANK[tone] ?? 2) - (TONE_RANK[prev?.tone] ?? 2);
    // Only good days compare with yesterday: "a day for finishing, not starting, and easier than
    // yesterday" read as a muddle (Fable, 16 Dec 2026).
    // No comparison with yesterday (17 Dec 2026, Fable: "but quieter than yesterday" sat above "A strong
    // start"; people cannot feel the difference the scores see).
    void diff;
    const how = "";
    const angles = THEME_ANGLES[area][dir];
    const prevTheme: string = prev?.home?.theme ?? "";
    const start = pickIndex(angles.length, b.user_id, b.date, "theme_angle");
    const angle = angles.map((_, k) => angles[(start + k) % angles.length]).find((a) => !prevTheme.includes(a)) ?? angles[start];
    theme = `Today is still ${THEME_STILL[area][dir]}${how}. ${angle}`;
  }
  // The day's area, named with a time in the part that holds the good hour (Hitesh, 15 Dec 2026: the
  // headline said money and the day in parts never did).
  const themeUse = suits;
  const rowOfArea = (a: string): ShownArea => (a === "health" || a === "mind" ? "feel" : a as ShownArea);
  const lowEnergy = (b.shown?.feel ?? 0) <= 0;
  const peopleGood = (b.shown?.love ?? 0) > 0;
  const rk = b.rahu;
  const patchText = (pool: string, a: string, b2: string) => pick(pool).replace("{a}", a).replace("{b}", b2);
  const parts: Record<string, string>[] = b.parts.map((pb) => {
    let feel = PART_FEEL_OVERRIDE[pb.id]?.[pb.band] ?? FEEL[pb.band];
    const slower = pb.band === "careful" || pb.band === "rough";
    // Evening lines that assume people show only when the People row is good; a strong evening on a
    // low-energy day reads calm, never "good for finishing something" under "an earlier night helps"
    // (17 Dec 2026, Fable's audit).
    let base = PART_LINE[pb.id][pb.band];
    if (pb.id === "evening" && (pb.band === "strong" || pb.band === "good")) {
      if (lowEnergy) base = "A calm evening, fine at your own pace.";
      else if (!peopleGood) base = pb.band === "strong" ? "A strong evening, good for a task you want to finish." : "An easy evening, good for a hobby or a film you like.";
    }
    let line = pb.has_best ? "" : fill(base);
    const bS = hs ? Date.parse(hs) : 0, rS = rk ? Date.parse(rk.start) : 0;
    // The clearest part never starts inside the stuck stretch (a no-birth-time window can overlap it).
    const clearFrom = hs && rk && Date.parse(rk.start) <= bS && bS < Date.parse(rk.end) ? rk.end : hs;
    // The part holding the good hour names the day's area with its time (17 Dec 2026).
    const hourName = known ? "good hour" : "good window";
    const clear = (from: string) => `Your ${hourName} starts at ${clock(from)}, a good time for ${themeUse}.`;
    if (pb.has_best && pb.has_rk) feel = bS > rS ? "Slow, then clear" : "Clear, then slow";
    else if (pb.has_best) feel = slower ? "Clearer" : feel;
    else if (pb.has_rk && pb.band === "steady") feel = "A slow patch";
    if (pb.has_rk) {
      // The slow patch (Rahu kaal; called "stuck stretch" before 9 Dec 2026). Every mention says what
      // the time suits, and the rest of the part gets its own sentence that names the part: the old
      // "Otherwise, <part line>" had nothing for "otherwise" to point at (Hitesh, 9 Dec 2026,
      // docs/review/reading-copy-2026-12-09.md). A patch that began in the part before says it
      // carries on, so no sentence repeats. The wording rotates (POOLS patch_*), 17 Dec 2026.
      const carried = Date.parse(rk!.start) < Date.parse(pb.start);
      const ra = clock(rk!.start), rb = clock(rk!.end);
      const patch = pb.has_best ? "" : carried ? patchText("patch_carried", ra, rb) : patchText("patch_lead", ra, rb);
      const pname = PART_META[pb.id][0].toLowerCase();
      const endsPart = !carried && Date.parse(rk!.end) >= Date.parse(pb.end);
      const rest = endsPart ? `Before ${ra}, the ${pname} ${fill(REST_OF_PART[pb.band])}.` : `The rest of the ${pname} ${fill(REST_OF_PART[pb.band])}.`;
      if (pb.has_best && bS >= rS) {
        const short = carried ? `The slow patch runs on until ${rb}.` : patchText("patch_short", ra, rb);
        line = `${short} Then ${lowerFirst(clear(clearFrom!))}`;
      }
      else if (pb.has_best) line = `${clear(hs!)} ` + (carried ? `The slow patch runs on until ${rb}.` : patchText("patch_then", ra, rb));
      else line = `${patch} ${rest}`;
    } else if (pb.has_best) {
      // A slower part that holds the good hour says it slows after the hour, never "a slow start"
      // under a line that calls the hour the clearest part of the day.
      line = clear(clearFrom!) + (slower ? ` After your ${hourName}, a slower pace suits the day.` : "");
    }
    const [name, range] = PART_META[pb.id];
    return { id: pb.id, name, range, start: pb.start, end: pb.end, feel, band: pb.band, line };
  });
  // When morning, afternoon and evening still share one label, say it once (parts_summary) and the
  // app hides the per-part labels, so the lines carry the differences (4 Dec 2026).
  const ALL_DAY: Record<string, string> = {
    "Clear and bright": "Clear and bright all day", Easy: "Easy all day", Ordinary: "Ordinary all day",
    "Slow to get going": "Slower all day", "Low and slow": "Low and slow all day",
  };
  const partsSummary = parts.length === 3 && new Set(parts.map((p) => p.feel)).size === 1 ? ALL_DAY[parts[0].feel] ?? null : null;
  // Two neighbouring parts with the same label: the second says "Still ..." (Hitesh, 5 Dec 2026,
  // after "Clear and bright" twice on his Friday). Honest, because the first part's feel carries on.
  // Not when all three match: then parts_summary says it once and the labels are hidden anyway.
  if (!partsSummary) {
    const orig = parts.map((p) => p.feel);
    for (let i = 1; i < parts.length; i++) {
      if (orig[i] === orig[i - 1]) parts[i].feel = STILL[orig[i]] ?? `Still ${lowerFirst(orig[i])}`;
    }
  }
  const ten = `${b.date}T22:00:00${b.off}`;
  if (b.night_event && false) {
    parts.push({
      id: "night", name: "Night", range: "after 10pm", start: ten, end: b.next_sunrise, feel: "A change overnight",
      // Plain words on the main screen; the Moon is named only under Why this (17 Dec 2026).
      line: `Tomorrow may feel different from today. The change comes at ${clock(b.night_event)}.`,
    });
  }

  let headlineBefore = headline;
  if (best && known && split && after.v > before.v && ["Easy", "Clear and bright"].includes(parts[0].feel)) {
    headlineBefore = `A good day, at its best from ${clock(hs!)}.`;
  }
  const headlineDuring = best && !known ? `Your good window is now, until ${clock(he!)}.`
    : best ? pick("during").replace("{t}", clock(he!)) : headline;
  // The evening and afternoon headlines take their mood from the part row as it is shown (its band
  // after the stuck-stretch cap, rules.ts), never from a separate reading of the sky at one moment.
  // Before v0.9.7 they used evening_band (the value at 7:30pm), so "An even evening." could sit above
  // an Evening row reading "A slow patch" (Hitesh, 6 Dec 2026). A part that holds the stuck stretch
  // names it in the headline, worded to read right before and after it.
  const shownPart = (id: "afternoon" | "evening") => b.parts.find((p) => p.id === id);
  const slowPatch = (pb?: { start: string; has_rk: boolean; band: Band }) => {
    if (!pb || !pb.has_rk || !rk || pb.band === "careful" || pb.band === "rough") return "";
    return Date.parse(rk.start) < Date.parse(pb.start)
      ? `, with a slow patch until ${clock(rk.end)}` : `, with a slow patch from ${clock(rk.start)} to ${clock(rk.end)}`;
  };
  const eve = shownPart("evening"), aft = shownPart("afternoon");
  const eveBand: Band = eve?.band ?? b.evening_band;
  const aftBand: Band = aft?.band ?? b.afternoon_band;
  const evePatch = slowPatch(eve), aftPatch = slowPatch(aft);
  const eveWord = { strong: "A bright", good: "A warm, easy", steady: "A quiet", careful: "A slow", rough: "A low-key" }[eveBand];
  const late = !!b.night_event && Date.parse(b.night_event) < Date.parse(`${b.date}T23:59:00${b.off}`);
  const afterPool = { strong: "after_strong", good: "after_good", steady: "after_steady" }[eveBand as "strong" | "good" | "steady"];
  const headlineAfter = evePatch ? `${{ strong: "A bright", good: "An easy", steady: "An ordinary" }[eveBand as "strong" | "good" | "steady"]} evening${evePatch}.`
    : late && afterPool && false ? `${eveWord} evening.`
    : afterPool ? pick(afterPool) : `${eveWord} evening.`;
  const headlineAfterDay = aftPatch ? `${{ strong: "A strong", good: "An easy", steady: "An ordinary" }[aftBand as "strong" | "good" | "steady"]} afternoon ahead${aftPatch}.` : {
    strong: "A strong afternoon ahead.", good: "An easy afternoon ahead.",
    steady: "An ordinary afternoon ahead.", careful: "A slower afternoon, better kept light.",
    rough: "A low-energy afternoon. Doing only what has to be done is enough.",
  }[aftBand];
  // The evening line is written whole for each area and direction (17 Dec 2026); "Tonight is the
  // best part of the day" is its own sentence, never glued onto a hold-back line.
  // Only when it is true and helps: a good day whose good hour is in the evening (17 Dec 2026; it used
  // to follow any easy evening, even when the clearest part of the day was at 4pm).
  const bestInEvening = b.parts.some((pb) => pb.id === "evening" && pb.has_best);
  // A good day with a slow evening: no "still suits finishing a task" above "An evening for rest"; and
  // no "Tonight is the best part of the day" (it showed after the hour had passed). 17 Dec 2026.
  const slowEve = eveBand === "careful" || eveBand === "rough";
  void bestInEvening;
  const underAfter = dir === "good" && slowEve ? "A quiet evening suits the day." : THEME_EVENING[area][dir];

  let tomorrow = null;
  if (look.next_hour?.start && known) {
    // A go-easy tomorrow shows the time only, never "Good for a short rest" with no context (17 Dec 2026).
    const txt = look.next_hour.hold ? "" : (look.next_hour.text ?? "").replace("Your good hour today.", "Your good hour tomorrow.");
    tomorrow = { label: "Tomorrow's hour", start: look.next_hour.start, end: look.next_hour.end, text: txt || "Your good hour tomorrow." };
  }

  // What moved today (17 Dec 2026): the day's area is always the first row, even when its score is
  // small, so the line under the headline always has its row. Then the areas that moved most, a
  // positive one first, at most three. On a thoughts-and-plans day the How you feel row speaks about
  // thoughts (labels and lines keyed "mind"), not energy.
  const themeRow = rowOfArea(area);
  let moved2 = shownKeys.filter((a) => a !== themeRow && Math.abs(s2[a]) > 1)
    .sort((x, y) => (Number(s2[x] <= 0) - Number(s2[y] <= 0)) || (Math.abs(s2[y]) - Math.abs(s2[x])));
  moved2 = [themeRow, ...moved2].slice(0, 3);
  if (!moved2.some((a) => s2[a] > 0)) {
    const pos = shownKeys.filter((a) => s2[a] > 0 && !moved2.includes(a));
    if (pos.length) {
      let top = pos[0];
      for (const a of pos) if (s2[a] > s2[top]) top = a;
      moved2 = [themeRow, top, ...moved2.slice(1)].slice(0, 3);
    }
  }
  // Rows never pull against the day (17 Dec 2026, Fable's audit): on a low-energy day no "Work · keep
  // going" row; at most two go-easy rows (three read bleak).
  if ((s2.feel ?? 0) <= 0) moved2 = moved2.filter((a) => a === themeRow || !(a === "work" && s2[a] > 0));
  const holds = moved2.filter((a) => s2[a] <= 0);
  if (holds.length > 2) moved2 = moved2.filter((a) => a === themeRow || s2[a] > 0 || holds.indexOf(a) < 2);
  const rk2 = (a: ShownArea) => (a === "feel" && area === "mind" ? "mind" : a);
  const leanOf = (a: ShownArea) => s2[a] > 0;
  // On a good day whose How you feel row is go-easy (and not the day's own row), the row says take
  // breaks, never "Energy is lower" under "A good day to get through the tasks on your list".
  const breaks = (a: ShownArea) => dir === "good" && a === "feel" && a !== themeRow && !leanOf(a);
  const areasNow = moved2.map((a) => breaks(a)
    ? { area: a, name: AREA_NAME[a], word: "take breaks", text: "Short breaks between tasks suit the day.", lean: false }
    : { area: a, name: AREA_NAME[a], word: WORD[key(rk2(a), leanOf(a))], text: fill(TEXT[key(rk2(a), leanOf(a))]), lean: leanOf(a) });
  // A slow evening on a good day: a good row repeats its day line, never "A good evening to ...".
  // A slow evening (Fable 2nd pass): no "keep going" or "get moving" rows; take breaks becomes wind down;
  // other rows keep their evening text.
  const areasEvening = moved2
    .filter((a) => !(slowEve && leanOf(a) && (a === "work" || a === "feel") && a !== themeRow))
    .map((a) => breaks(a) ? { ...areasNow[moved2.indexOf(a)], text: "Wind down a little earlier than usual." }
      : a === themeRow && leanOf(a) && slowEve ? { ...areasNow[moved2.indexOf(a)] }
      : { area: a, name: AREA_NAME[a], word: WORD[key(rk2(a), leanOf(a))], text: EVENING_TEXT[key(rk2(a), leanOf(a))], lean: leanOf(a) });

  // One reason for the day, naming the same area as the line under the headline (17 Dec 2026).
  const AREA_WORD: Record<string, string> = { love: "people", work: "work", money: "money", health: "energy", mind: "thoughts and plans" };
  const whyTagged = [{ tag: "The day", text: `Today's Moon sits in the part of your chart about ${TOPIC_FLAVOUR[b.topic_house]}. That's why today is about ${AREA_WORD[area]}.` }];
  if (["Slow to get going", "Low and slow"].includes(parts[0].feel)) {
    whyTagged.push({ tag: "Morning", text: "Until later in the day the Moon is at a weak angle to your birth Moon, which slows the start." });
  }
  if (best && known) {
    // v1 always said "a friendly planet for your Moon sign", even when the hour was scored against the
    // rising sign or the planet was not friendly. v2 says which sign it suits, or nothing it cannot back.
    const ft = b.friendly_to;
    const whom = !ft ? "a friendly planet for your Moon sign" : ft.includes("moon") && ft.includes("rising")
      ? "a friendly planet for both your Moon sign and your rising sign"
      : ft.includes("moon") ? "a friendly planet for your Moon sign" : ft.includes("rising") ? "a friendly planet for your rising sign" : null;
    whyTagged.push({
      tag: "Good hour",
      text: whom
        ? `From ${clock(hs!)} the hour is ruled by ${ft ? thePlanet(best.lord) : best.lord}, ${whom}. It lasts until ${clock(he!)}.`
        : `From ${clock(hs!)} the hour is ruled by ${thePlanet(best.lord)}, and it is the best hour of your day. It lasts until ${clock(he!)}.`,
    });
  } else if (best) whyTagged.push({ tag: "Good hour", text: "Without a birth time we can only narrow it to a two-hour window." });
  if (rk) {
    whyTagged.push({ tag: "Slow patch", text: `${clock(rk.start)} to ${clock(rk.end)} is Rahu kaal in ${b.city} today. In Vedic tradition this stretch comes every day, and it is kept for routine things, not new starts.` });
  }
  if (b.night_event) whyTagged.push({ tag: "Night", text: `The Moon moves into a new sign at ${clock(b.night_event)}.` });

  const why = [{
    reason_id: "moon", title: `Your Moon sign is ${b.natal_moon}`,
    // One reason for where today's Moon is: the tagged "The day" line (Fable 2nd pass, 17 Dec 2026).
    text: `You were born with the Moon in ${b.natal_moon}.`,
  }];
  if (split && known) {
    why.push({
      reason_id: "turn", title: "Why the day changes",
      text: after.v > before.v
        ? "The Moon moves to a kinder place for you later today, which is why the day gets easier."
        : "The Moon moves somewhere quieter for you later today" + (b.part_of_day === "morning" ? ", which is why the morning is the best part." : "."),
    });
  }
  if (best) {
    why.push({
      reason_id: "hour", title: `Why ${clock(hs!)}`,
      text: known
        ? `${span(hs!, he!)} is the hour that works best with your chart today, and it is outside today's slow patch.`
        : "Without a birth time we can only narrow it down to a two-hour window. Add even a rough birth time to sharpen it.",
    });
  }

  return {
    contract: "reading/v0",
    generator: `sitara-engine rules ${b.rules} + template writer`,
    user_id: b.user_id, first_name: firstName, date: b.date,
    confidence: known ? "high" : "low", tone, start_flag: b.start_flag,
    headline_area: b.headline_area, topic_area: b.topic_area, theme_good: dir === "good", hard, notification, lines_used: used,
    home: {
      headline, summary: under, chapters, areas,
      window_lines: { best: bestLine, avoid: avoidLine },
      segments: b.segs.map((s) => ({ start: s.start, end: s.end, band: band(s.v, b.rules) })),
      why,
      during, later, theme, theme_past: themePast,
      headlines: { before: headlineBefore, during: headlineDuring, after: headlineAfter, after_day: headlineAfterDay },
      unders: { before: theme, during: theme, after: underAfter, after_day: theme },
      tomorrow, parts, parts_summary: partsSummary, areas_now: areasNow, areas_evening: areasEvening, why_tagged: whyTagged,
    },
  };
}

// Third person, for someone else's day. The app swaps {name} for their name. The cause stays the
// sky, never them. The AI writer will take the subject as an input instead.
const THIRD: [string, string][] = [
  ["You're in your good hour now", "{name} is in their good hour now"],
  ["and it isn't you", "and it isn't {name}"], [", not you.", ", not {name}."],
  ["ask less of you", "ask less of {name}"], ["asks little of you", "asks little of {name}"],
  ["if you feel like it", "if {name} feels like it"], ["your own pace", "their own pace"],
  ["Your easier hour", "{name}'s easier hour"], ["Your easiest hour", "{name}'s easiest hour"],
  ["Your best hour", "{name}'s best hour"], ["of your day", "of {name}'s day"],
  ["You're in the best part of today", "{name} is in the best part of today"],
  ["Things you've started", "Things they've started"], ["Anything you don't need", "Anything they don't need"],
  ["You have energy", "{name} has energy"], ["what you started", "what they started"],
  ["fits your hour", "fits {name}'s hour"], ["on your side", "on their side"],
  ["People close to you", "People close to them"],
  ["not from you", "not from {name}"],
  ["sitting with you,", "sitting with {name},"],
  ["asks something of you", "asks something of {name}"],
  ["You were born with the Moon in", "{name} was born with the Moon in"],
  ["We don't have your birth time", "We don't have {name}'s birth time"],
  ["Your good hour", "{name}'s good hour"], ["your good hour", "{name}'s good hour"],
  ["Your better window", "{name}'s better window"], ["Your good window", "{name}'s good window"],
  ["your kinder hour", "{name}'s kinder hour"], ["Your kinder hour", "{name}'s kinder hour"],
  ["Your better hour", "{name}'s better hour"], ["your best hour", "{name}'s best hour"],
  ["Your hour is", "{name}'s hour is"], ["by your hour", "by {name}'s hour"],
  ["up to your hour", "up to {name}'s hour"], ["for your hour", "for {name}'s hour"],
  ["with your chart", "with {name}'s chart"], ["for you later today", "for {name} later today"],
  ["Your Moon sign is", "{name}'s Moon sign is"], ["spot where your", "spot where their"],
  ["Your energy", "Their energy"], ["for you.", "for them."],
  ["The clearest part of your day", "The clearest part of {name}'s day"],
  ["Your better window is now", "{name}'s better window is now"],
  ["around you", "around them"], ["you're close to", "they're close to"],
  ["If sleep comes late, it isn't you", "If sleep comes late, it isn't {name}"],
  ["your birth Moon", "their birth Moon"], ["your Moon sign", "their Moon sign"],
  ["part of your chart", "part of their chart"], ["If someone has been on your mind", "If someone has been on their mind"],
  ["Today's slower pace comes from where the Moon is, not from you", "Today's slower pace comes from where the Moon is, not from {name}"],
];
// After the phrases above, any "you" left over: "they" takes the same verb forms as "you", so a
// subject swaps word for word; after a preposition or a verb that takes an object it is "them".
const OBJECT_BEFORE = /\b(to|for|with|around|about|at|on|of|from|helps?|let|lets|makes?|gives?|asked|tells?|told|suits?|keeps?)\s+$/i;
function thirdWords(s: string): string {
  s = s.replace(/\b([Yy])ou(['’])(re|ve|d|ll)\b/g, (_m, y, q, t) => `${y === "Y" ? "T" : "t"}hey${q}${t}`)
    .replace(/\byourself\b/g, "themselves").replace(/\bYourself\b/g, "Themselves")
    .replace(/\byours\b/g, "theirs").replace(/\bYours\b/g, "Theirs")
    .replace(/\byour\b/g, "their").replace(/\bYour\b/g, "Their");
  return s.replace(/\b([Yy])ou\b/g, (_m, y, off: number, all: string) =>
    y === "Y" ? "They" : OBJECT_BEFORE.test(all.slice(0, off)) ? "them" : "they");
}
export function thirdPerson<T>(obj: T): T {
  if (typeof obj === "string") return thirdWords(THIRD.reduce((s, [a, b]) => s.split(a).join(b), obj as string)) as T;
  if (Array.isArray(obj)) return obj.map(thirdPerson) as T;
  if (obj && typeof obj === "object") return Object.fromEntries(Object.entries(obj).map(([k, v]) => [k, thirdPerson(v)])) as T;
  return obj;
}

const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
const monthYear = (d: string) => `${MONTHS[Number(d.slice(5, 7)) - 1]} ${d.slice(0, 4)}`;

/** Marker kept in lines_used (reading_memory) on days the chapter line shows. */
export const CHAPTER_LINE = "why:chapter";
/** "the Sun", "the Moon", "Venus": planet names as they read in a sentence. */
const thePlanet = (p: string) => (p === "Sun" || p === "Moon" ? `the ${p}` : p);

/** The "Your chapter" line under Why this (rules v2), or null. Shown only when the chapter planet
 *  really caused something on screen: it rules the good hour, or it was moved to the front for the
 *  small thing AND the small thing came from it. The antar (shorter) chapter is named when it is the
 *  planet that matters today, else the maha (longer) one. */
export function chapterLine(b: DayBrief, smallPlanet: string | null): string | null {
  const c = b.chapter;
  if (!c || !b.known) return null;
  const hourLord = b.best?.lord ?? null;
  const smallBy = b.small_from_chapter && b.small_from_chapter === smallPlanet ? smallPlanet : null;
  const pick = [c.antar, c.maha].find((L) => L && (L === hourLord || L === smallBy));
  if (!pick) return null;
  const isAntar = pick === c.antar;
  const until = isAntar ? (c.antar_ends ? monthYear(c.antar_ends) : null) : c.maha_ends.slice(0, 4);
  const name = thePlanet(pick);
  // Plain words for "dasha" (17 Dec 2026, Fable: "chapter" was never explained).
  const head = `In Vedic astrology, your chart moves through long planet periods. Yours is ${cap(name)}'s${until ? ` until ${until}` : ""}`;
  void isAntar;
  const both = pick === hourLord && pick === smallBy;
  const tail = both ? `, and ${cap(name)} also rules today's good hour and today's small thing.`
    : pick === hourLord ? `, and ${cap(name)} also rules today's good hour.`
    : `, and today's small thing comes from ${cap(name)}.`;
  return head + tail;
}

const WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

/** Readings for consecutive days of one person, with look-ahead (when a hard day eases, tomorrow's
 *  hour) and look-back (anti-repetition, the small thing's 14-day memory). `dailies` must be in date order.
 *  `recentSuits`: "good hour for" lines shown on the days before the first one (the server stores them).
 *  `recentLinesBefore`: each earlier day's reading.lines_used (the rotating lines), oldest day first.
 *  `small`: what "one small thing" needs to know (last 14 days' picks, India, first day). */
// deno-lint-ignore no-explicit-any
export function buildReadings(
  natal: any, dailies: any[], firstName: string, prevReading: any | null = null, recentSuits: string[] = [],
  recentLinesBefore: string[][] = [], small: SmallContext = {}, opts: { rules?: RulesVersion } = {},
) {
  const first = dailies.map((d) => renderReading(scoreDay(natal, d, null, opts), firstName, null));
  const light = first.map((r) => !r.hard);
  const hours = first.map((r) => r.home.window_lines.best ? { ...r.home.window_lines.best, hold: r.theme_good === false } : null);
  // deno-lint-ignore no-explicit-any
  const out: any[] = [];
  let prev = prevReading;
  const recent = [...recentSuits];
  const recentLines: string[][] = [...recentLinesBefore];
  const smallHistory = [...(small.history ?? [])];
  dailies.forEach((daily, i) => {
    let lighterNext: string | null = null;
    const nxt = light.findIndex((l, j) => j > i && l);
    if (nxt >= 0) lighterNext = nxt === i + 1 ? "tomorrow" : WEEKDAYS[new Date(dailies[nxt].date + "T12:00:00Z").getUTCDay()];
    const pd: PrevDay | null = prev ? { headline_area: prev.headline_area, hard: prev.hard, tone: prev.tone, recent_suits: recent.slice(-7) } : null;
    // deno-lint-ignore no-explicit-any
    const brief = scoreDay(natal, daily, pd, opts);
    brief.prev_headline = prev?.home?.headlines?.before ?? prev?.home?.headline ?? null;
    recent.push(brief.theme_use ?? brief.suits ?? ""); // one entry a day, blank if none, so the last 7 are 7 days
    // Tomorrow's hour as tomorrow's own reading will have it: scored with today as its yesterday, because
    // today's headline area and "good for" line change its pick (fixed 8 Dec 2026: the evening's
    // "Tomorrow's good hour" could differ from the Tomorrow tab). The frozen v1 mocks keep the old way.
    let nh = i + 1 < dailies.length ? hours[i + 1] : null;
    if (nh && brief.rules === "v2") {
      const asPrev: PrevDay = { headline_area: brief.headline_area, hard: brief.hard, tone: brief.tone, recent_suits: recent.slice(-7) };
      const r2 = renderReading(scoreDay(natal, dailies[i + 1], asPrev, opts), firstName, null);
      nh = r2.home.window_lines.best ? { ...r2.home.window_lines.best, hold: r2.theme_good === false } : null;
    }
    const r: any = renderReading(brief, firstName, prev, { lighter_next: lighterNext, next_hour: nh, recent: recentLines.slice(-7).flat() });
    // One small thing, with its 14-day memory carried across the days built here.
    // A small thing never pulls against the day's direction (17 Dec 2026): "Make one small decision"
    // is skipped on a thoughts-and-plans hold-back day ("thinking more than deciding").
    const skip = [
      ...(brief.theme_good === false ? SMALL_HOLD_BACK_SKIP[brief.topic_area] ?? [] : []),
      ...((brief.shown?.feel ?? 0) <= 0 ? SMALL_LOW_ENERGY_SKIP : []),
      ...(brief.topic_area === "health" && brief.theme_good !== false ? SMALL_GET_MOVING_SKIP : []),
    ];
    const st = pickSmallThing(brief.user_id, brief.date, brief.small_planets, daily.sun?.sunset ?? null, { ...small, history: smallHistory, skip });
    r.home.small_thing = st.small_thing;
    r.home.small_thing_after_dark = st.after_dark;
    r.lines_used = [...r.lines_used, ...st.ids.map((id) => SMALL_PREFIX + id)];
    // v2: the life chapter (dasha), exact birth times only, and only when it explains something on
    // screen: the good hour's planet or the small thing's planet.
    // At most once in 3 days: the chapter lasts months, and the same line every day would read stuck.
    const ch = recentLines.slice(-2).flat().includes(CHAPTER_LINE) ? null : chapterLine(brief, st.small_thing.planet);
    if (ch) {
      r.home.why_tagged.push({ tag: "Your chapter", text: ch });
      r.lines_used.push(CHAPTER_LINE);
    }
    // Shadow score (v2): what the old rules (v1) would have said about the day, never shown. Compared
    // later with the Yesterday check-in (Easy, Mixed, Hard) to see which rules match people's days.
    if (brief.rules === "v2") {
      const old = scoreDay(natal, daily, pd, { rules: "v1" });
      r.shadow = { rules: "v1", tone: old.tone, hard: old.hard, v_day: Math.round(old.v_day * 100) / 100 };
    }
    smallHistory.push({ date: brief.date, ids: st.ids });
    recentLines.push(r.lines_used);
    // For someone else's day (home_third) there is no small thing: it is for the person themselves.
    const { small_thing: _s, small_thing_after_dark: _a, ...rest } = r.home;
    r.home_third = thirdPerson(rest);
    // Someone else's day gets its own line under the headline (17 Dec 2026, Fable): never a go-easy line
    // about a partner's talking or spending that could be quoted in an argument (pair rules).
    const tl = THEME_THIRD[brief.topic_area][r.theme_good === false ? "hold" : "good"];
    r.home_third.theme = tl;
    if (r.home_third.unders) for (const k of Object.keys(r.home_third.unders)) r.home_third.unders[k] = tl;
    // Someone else's day has no small thing, so their chapter line may only point at the good hour.
    if (ch) {
      const hourOnly = chapterLine(brief, null);
      const tagged = r.home_third.why_tagged.filter((w: { tag: string }) => w.tag !== "Their chapter");
      if (hourOnly) tagged.push(thirdPerson({ tag: "Your chapter", text: hourOnly }));
      r.home_third.why_tagged = tagged;
    }
    // The DayBrief rides along, hidden from JSON, for the AI writer and the server's memory.
    Object.defineProperty(r, "brief", { value: brief, enumerable: false });
    out.push(r);
    prev = r;
  });
  return out;
}
