// Template writer: turns a DayBrief (rules.ts) into the reading/v0 JSON the app reads
// (docs/reading-contract-v0.md). This is the deterministic fallback for the AI writer (step 4) and,
// until that lands, the writer itself. Every string follows docs/voice-guide.md. No em dashes.
//
// Port of the templates in tools/make_readings.py; test/reading.test.ts checks the output is
// identical to the approved mocks in mocks/readings/.

import { band, type Band, type DayBrief, pickIndex, type PrevDay, type RulesVersion, scoreDay, type ShownArea } from "./rules.ts";
import { CHANDRA_PLAIN, TOPIC_FLAVOUR } from "./content.ts";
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

const THEME: Record<string, string> = {
  love: "Today leans towards the people around you. Conversations go further than tasks.",
  work: "Today leans towards work and getting things done. Steady effort counts more than talk.",
  money: "Today leans towards money and the practical side of life. A good day for small, everyday money tasks.",
  health: "Today leans towards your body and energy. How you pace yourself shapes the day.",
  mind: "Today leans inward, towards your thoughts and plans. Quiet time helps.",
};
/** When the theme carries over from the day before (6 Dec 2026, Hitesh: three days running read
 *  "Today leans towards the people around you"). The Moon spends about two and a quarter days in a
 *  sign, so the same area of life often leads two or three days in a row: true, but it must not read
 *  like a copy. The line says it carries on, how the day compares with the one before, and a
 *  different angle on the same area. Starts with "Today" so the app's day words still follow the tab. */
const THEME_STILL: Record<string, string> = {
  love: "a people day", work: "a work day", money: "a day for money and practical things",
  health: "a day about your body and energy", mind: "a day for your thoughts and plans",
};
export const THEME_ANGLES: Record<string, string[]> = {
  love: [
    "This time, listening counts more than talking.", "This time, one-to-one suits it better than a crowd.",
    "This time, a message to someone you haven't spoken to in a while fits it.", "This time, small gestures say more than big plans.",
  ],
  work: [
    "This time, finishing counts more than starting.", "This time, the details are where the progress is.",
    "This time, the day suits work you can do on your own.", "This time, finishing small leftover tasks helps.",
  ],
  money: [
    "This time, the day suits checking rather than spending.", "This time, small everyday sums are the focus.",
    "This time, the day suits planning ahead rather than acting.", "This time, sorting paperwork fits it well.",
  ],
  health: [
    "This time, rest counts as much as effort.", "This time, a steady routine suits it.",
    "This time, an earlier night helps.", "This time, a gentle pace suits it better than a push.",
  ],
  mind: [
    "This time, writing things down helps.", "This time, the day suits sorting plans rather than making new ones.",
    "This time, a quiet hour on your own helps.", "This time, the day suits thinking something through slowly.",
  ],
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
  return Object.entries(THEME).find(([, line]) => line === t)?.[0] ?? null;
}
/** Headlines with the times taken out, to tell whether two days read the same. */
export const headlineShape = (h: string | undefined | null) =>
  String(h ?? "").toLowerCase().replace(/\d{1,2}(:\d{2})?\s?(am|pm)/g, "T").replace(/[^a-z t]/g, "").replace(/\s+/g, " ").trim();
/** Other ways to say the common headlines, used when the template's headline would read the same as
 *  the day before (6 Dec 2026). {t} is the hour, {p} the part of day. */
const HEADLINE_ALT: [RegExp, string[]][] = [
  [/^A steady day, with its best hour at (.+)\.$/, ["An even day. Its clearest hour is {1}.", "A level day, at its clearest at {1}."]],
  [/^A good day, with your best hour at (.+)\.$/, ["An easy day, at its clearest at {1}.", "A good day. {1} is the clearest hour."]],
  [/^A strong (\w+), with its best hour at (.+)\.$/, ["A bright {1}. Its best hour is {2}.", "A strong {1}, clearest at {2}."]],
  [/^A good day, at its best from (.+)\.$/, ["An easy day, clearest from {1}.", "A good day. It is at its best from {1}."]],
  [/^A slow start that should feel easier from (.+)\.$/, ["A slow start. It should ease from {1}.", "A gentle start, easier from {1}."]],
  [/^A quiet day that moves at its own pace\.$/, ["A quiet day, at its own pace.", "An unhurried day with no hour that stands out."]],
];

const FEEL: Record<Band, string> = {
  strong: "Clear and bright", good: "Easy", steady: "Even", careful: "Slow to get going", rough: "Low and slow",
};
/** Rotating variants for stock phrases (round 2 lines, 4 Dec 2026). One is picked per day per
 *  person; a line shown in the last 7 days is skipped, and if every line in a pool was shown, the
 *  least recently used comes back. {t} is replaced with a clock time. */
export const POOLS: Record<string, string[]> = {
  /** A: ordinary morning. */
  morning_steady: [
    "An ordinary start, good for small jobs.", "Small tasks go quickly this morning.",
    "A plain start, fine for the everyday list.", "A regular morning, good for getting small things out of the way.",
    "An unhurried start, which suits routine work.",
  ],
  /** B: quiet evening. */
  evening_steady: [
    "A quiet evening, with nothing pressing.", "An evening that asks little of you.",
    "A calm evening, fine at your own pace.", "A gentle evening, with no rush in it.",
    "A plain evening, good for winding down.",
  ],
  /** C: ordinary afternoon. */
  afternoon_steady: [
    "Fine for routine work and small jobs.", "A steady afternoon, nothing out of the ordinary.", "An ordinary afternoon, easy to work through.",
    "A smooth afternoon, fine for routine work.", "An unremarkable afternoon, easy to get through.",
  ],
  /** D: energy low. */
  feel_low: [
    "Energy is lower than usual, so a shorter to-do list is fine.",
    "Energy is lower than usual. The day may feel different later on.",
    "Energy runs a little low today, so a gentler pace suits it.",
    "A lower-energy day, better for steady than fast.", "Energy is lower than usual. Small breaks help.",
  ],
  /** E: energy high. */
  feel_high: [
    "You have energy to spare, good for a walk or a fresh routine.", "Energy is up today. A good day to get moving.",
    "More energy than usual, which suits something active.", "Energy is good today, and it suits something active.",
    "A lively day, good for a walk or some light exercise.",
  ],
  /** F: work moving. */
  work_up: [
    "Effort goes further today, good for following up on something already moving.",
    "Work moves well today. A good day for following up.",
    "A productive day, good for moving something already started forward.",
    "Things you've started move more easily today.", "A good day for work that's already in motion.",
  ],
  /** G: work slower. */
  work_down: [
    "Better for finishing than starting. Replies can wait until later.",
    "A day for finishing things rather than starting new ones.",
    "Work moves slower, so finishing suits it more than starting.",
    "Not a day for new starts at work. Finishing things suits it better.", "A slower work day, better for small unfinished tasks.",
  ],
  /** H: money careful. */
  money_down: [
    "Buying things you don't need can wait a day.", "Big money decisions can wait for another day.",
    "Nothing about money needs deciding in a rush.", "A day for everyday spending, not big purchases.", "Money choices that are not urgent can wait until tomorrow.",
  ],
  /** I: opened inside the good hour. */
  during: [
    "The clearest part of your day is now, until {t}.", "This is the easiest stretch of your day, until {t}.",
    "You're in the best part of today, until {t}.", "Right now is the clearest it gets today, until {t}.",
    "The day is at its easiest now, until {t}.",
  ],
  /** J: "it's not you" on hard days, inside the headline. */
  not_you: ["and it isn't you", "and that's the day, not you", "and it's the sky, not you", "and it passes"],
  /** K: line under the headline when there is no good hour. */
  no_hour: [
    "Nothing in it needs rushing.", "No hour stands out, so any time works.",
    "Your own pace is fine today.", "A day to take as it comes.", "Nothing about today needs timing.",
  ],
  /** Evening headline after the good hour, by the evening's band (was "A bright evening." every time). */
  after_strong: [
    "A bright evening.", "The evening keeps its pace.", "An evening with energy left in it.", "A lively end to the day.",
    "A good evening to round things off.",
  ],
  after_good: [
    "A warm, easy evening.", "An easy end to the day.", "A relaxed evening.", "A comfortable evening.", "An evening with an easy feel.",
  ],
  after_steady: ["A calm end to the day.", "An even evening.", "A settled evening.", "A plain, steady evening.", "An ordinary evening."],
  /** Openings for the line under the headline when the hour has a use. */
  suits_open: ["It's a good hour for {use}.", "That hour suits {use}.", "A good hour for {use}."],
};

const PART_LINE: Record<string, Record<Band, string>> = {
  morning: {
    strong: "If something hard is waiting, the morning is a good time for it.", good: "If there's a task you've been putting off, the morning suits it.",
    steady: "@morning_steady",
    careful: "Better for what's already on your list. The day gets easier later.",
    rough: "A slow start. The essentials are enough.",
  },
  afternoon: {
    strong: "A strong stretch, good for what matters most.", good: "Things move without forcing.",
    steady: "@afternoon_steady", careful: "Things may take longer than you want.",
    rough: "Energy is lower this afternoon, so a light plan is enough.",
  },
  evening: {
    strong: "Good for plans with people, if you have any.", good: "Good for unhurried time with people.",
    steady: "@evening_steady",
    careful: "A light evening is best. Decisions can wait.",
    rough: "An evening for rest. Tomorrow is a fresh day.",
  },
};
/** How the rest of a part reads beside its slow patch, by the part's band (9 Dec 2026). */
const REST_OF_PART: Record<Band, string> = {
  strong: "moves easily", good: "moves easily", steady: "is ordinary, with nothing pressing",
  careful: "is slower, so plan fewer things for it", rough: "is low in energy, so a light plan is enough",
};
const PART_FEEL_OVERRIDE: Record<string, Partial<Record<Band, string>>> = {
  afternoon: { careful: "Patchy" }, evening: { careful: "Slow and quiet", rough: "Low-key" },
};
/** "Still ..." forms for a part that repeats the label before it. */
const STILL: Record<string, string> = {
  "Clear and bright": "Still clear and bright", Easy: "Still easy", Even: "Still even",
  "Slow to get going": "Still slow", "Low and slow": "Still low and slow", Patchy: "Still patchy",
};
const PART_META = {
  morning: ["Morning", "until 12pm"], afternoon: ["Afternoon", "12 to 5pm"], evening: ["Evening", "5 to 10pm"],
} as const;
const AREA_NAME: Record<ShownArea, string> = { love: "People", work: "Work", money: "Money", feel: "How you feel" };
const key = (a: string, pos: boolean) => `${a}:${pos}`;
const WORD: Record<string, string> = {
  "love:true": "warm", "love:false": "tender", "work:true": "moving", "work:false": "slow start",
  "money:true": "steady", "money:false": "hold back", "feel:true": "bright", "feel:false": "low",
};
const TEXT: Record<string, string> = {
  "love:true": "People are the easy part of today. Time with those you're close to comes without effort.",
  "love:false": "A small comment can feel bigger than it was meant to, so listening first helps.",
  "work:true": "@work_up",
  "work:false": "@work_down",
  "money:true": "A calm day for everyday money things, like bills and lists.",
  "money:false": "@money_down",
  "feel:true": "@feel_high",
  "feel:false": "@feel_low",
};
const EVENING_TEXT: Record<string, string> = {
  "love:true": "If someone has been on your mind, tonight is a good time to reach out.",
  "love:false": "Keep tonight's conversations light.",
  "money:true": "A calm evening to look over plans.",
  "money:false": "Spending decisions can wait until tomorrow.",
  "feel:true": "You still have energy left this evening.",
  "feel:false": "Wind down a little earlier than usual.",
};

export interface Lookahead {
  /** "tomorrow", a weekday name ("Friday") for the next lighter day, or null if none is known. */
  lighter_next?: string | null;
  /** Tomorrow's best window line (window_lines.best of tomorrow's reading), if known. */
  next_hour?: { start: string; end: string; text?: string } | null;
  /** Rotating lines (POOLS) shown in the last 7 days, oldest first, so none repeats within a week. */
  recent?: string[];
}

// deno-lint-ignore no-explicit-any
export function renderReading(b: DayBrief, firstName: string, prev: any | null, look: Lookahead = {}) {
  const { known, best, hard, split, before, after } = b;
  const tone = b.tone;
  const prevHard = !!prev && !!prev.hard;
  const suits = b.suits;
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
  // A split day that starts slower on paper but whose morning still bands easy reads as a good day,
  // so the headline never says "slow start" above "An easy start" (Grok review, days 1 and 16).
  const easyMorning = split && after.v > before.v && ["good", "strong"].includes(b.parts[0]?.band);
  const hardCopy = hard && !easyMorning;
  const notYou = hardCopy ? pick("not_you") : "";
  const part = b.part_of_day;
  const window = best ? `around ${span(hs!, he!)}` : null;

  let lift: string | null = null;
  if (hardCopy && look.lighter_next) lift = look.lighter_next === "tomorrow" ? "Tomorrow starts lighter." : `${look.lighter_next} looks lighter.`;

  // Headline: forecast first, with the exact hour. Never an order, never a personality word.
  let headline: string;
  if (!best) headline = "A quiet day that moves at its own pace.";
  else if (!known) {
    const mood = { strong: "A bright day", good: "A good day", steady: "An ordinary day", careful: "A slower day", rough: "A slower day", split: "A day of two halves" }[tone];
    headline = hardCopy || tone === "steady" ? `${mood}, easier in the ${part}.` : `${mood}, at its best in the ${part}.`;
  } else if (easyMorning) headline = `A good day, at its best from ${t}.`;
  else if (hard && prevHard) {
    headline = `A slower day, ${notYou}. Your good hour is ${t}.`;
  } else if (split && after.v > before.v) {
    const bb = band(before.v, b.rules);
    headline = bb === "rough" || bb === "careful"
      ? `A heavy start, ${notYou || "and it isn't you"}. It should feel lighter from ${t}.`
      : bb === "steady" ? `A slow start that should feel easier from ${t}.` : `A good day, at its best from ${t}.`;
  } else if (split) headline = `A strong start, with its best hour at ${t}.`;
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
    headline = `${lead}, ${notYou}. ` + (part !== "morning" ? `It should feel lighter from ${t}.` : `Your good hour is ${t}.`);
  } else if (tone === "strong") headline = `A strong ${part}, with its best hour at ${t}.`;
  else if (tone === "good") headline = `A good day, with your best hour at ${t}.`;
  else headline = `A steady day, with its best hour at ${t}.`;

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
  } else under = `${t} is the easiest point of the day, for anything that can wait.`;

  // Push: the same hour, written the same way.
  const leadPhrase = headline.split(",")[0].split(". ")[0].split(" that ")[0].replace(/\.+$/, "");
  let notification: string;
  if (!best) notification = headline;
  else if (!known) notification = `${leadPhrase}. ${cap(window!)} is your good window.`;
  else if (hardCopy) notification = `${leadPhrase}. It should feel easier from ${t}.`;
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
    const rest = {
      strong: "The rest of the day keeps its pace.", good: "The rest of the day stays easy.",
      steady: "The rest of the day runs steady.", careful: "The rest of the day stays slower, so a light pace is best.",
      rough: "The rest of the day stays slower, so a light pace is best.",
    }[b.rest_band];
    const nh = known && look.next_hour?.start ? clock(look.next_hour.start) : null;
    let nxt: string;
    if (lift === "Tomorrow starts lighter.") nxt = nh ? `Tomorrow starts lighter, and its good hour opens at ${nh}.` : "Tomorrow starts lighter.";
    else if (nh) nxt = `Tomorrow's good hour opens at ${nh}.` + (lift ? ` ${lift}` : "");
    else nxt = lift || "Tomorrow brings a new hour.";
    const leadLater = known ? `Your good hour was at ${t}.` : `Your good window was ${window}.`;
    later = { headline: `${leadLater} ${rest}`, summary: nxt };
  }

  const bestLine = best
    ? { start: hs!, end: he!, text: suits ? `Good for ${suits}.` : "Your good hour today." }
    : null;
  const avoidLine = b.avoid ? { start: b.avoid.start, end: b.avoid.end, text: `Better for routine things. New starts and big decisions fit better after ${clock(b.avoid.end)}.` } : null;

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
    chapters.push({ label: span(hs!, he!), text: "Your good hour, if something needs it." });
    chapters.push({ label: "After that", text: chapterText(b.chapter_after_band, "after") + (lift ? ` ${lift}` : "") });
  }

  // Areas (older field): only the ones that moved.
  const s2 = b.shown;
  const sentences: Record<string, string> = {
    "work:true": "@work_up",
    "work:false": "Better for finishing what you started." + (t && known ? ` New things sit better after ${t}.` : ""),
    "money:true": "Money should be the easier subject today.",
    "money:false": "@money_down",
    "love:true": "People close to you are easy to reach. A good day for making plans together.",
    "love:false": "Listen first, and keep plans light.",
    "feel:true": "@feel_high",
    "feel:false": "Energy is lower. Plan fewer things today.",
  };
  const shownKeys = Object.keys(s2) as ShownArea[];
  const moved = shownKeys.filter((a) => Math.abs(s2[a]) > 1).sort((x, y) => Math.abs(s2[y]) - Math.abs(s2[x])).slice(0, 3);
  const areas = moved.map((a) => ({ area: a, band: band(s2[a], b.rules), lean: s2[a] > 0, text: fill(sentences[key(a, s2[a] > 0)]) }));

  // v0.5 layer: theme, the day in parts, time-aware headlines, areas now and tonight, tagged why.
  let theme = THEME[b.topic_area];
  const prevArea = themeAreaOf(prev);
  let themePast = theme.replace(/^Today leans (inward, )?towards ([^.]+)\..*$/, "We read it as a day that leaned $1towards $2.");
  if (prevArea === b.topic_area && THEME_STILL[b.topic_area]) {
    const diff = (TONE_RANK[tone] ?? 2) - (TONE_RANK[prev?.tone] ?? 2);
    const how = diff < 0 ? ", but quieter than yesterday" : diff > 0 ? ", and easier than yesterday" : "";
    const angles = THEME_ANGLES[b.topic_area];
    const prevTheme: string = prev?.home?.theme ?? "";
    const start = pickIndex(angles.length, b.user_id, b.date, "theme_angle");
    const angle = angles.map((_, k) => angles[(start + k) % angles.length]).find((a) => !prevTheme.includes(a)) ?? angles[start];
    theme = `Today is still ${THEME_STILL[b.topic_area]}${how}. ${angle}`;
    themePast = `We read it as another ${THEME_STILL[b.topic_area].replace(/^a /, "")}.`;
  }
  const rk = b.rahu;
  const parts: Record<string, string>[] = b.parts.map((pb) => {
    let feel = PART_FEEL_OVERRIDE[pb.id]?.[pb.band] ?? FEEL[pb.band];
    // A slower part that holds the good hour says "slower after that", never "a slow start" under a
    // line that calls the hour the clearest part of the day.
    let line = pb.has_best && (pb.band === "careful" || pb.band === "rough")
      ? "After that the day slows down, so a light pace is best." : fill(PART_LINE[pb.id][pb.band]);
    const bS = hs ? Date.parse(hs) : 0, rS = rk ? Date.parse(rk.start) : 0;
    // The clearest part never starts inside the stuck stretch (a no-birth-time window can overlap it).
    const clearFrom = hs && rk && Date.parse(rk.start) <= bS && bS < Date.parse(rk.end) ? rk.end : hs;
    if (pb.has_best && pb.has_rk) feel = bS > rS ? "Patchy, then clear" : "Clear, then patchy";
    else if (pb.has_best) feel = pb.band === "careful" || pb.band === "rough" ? "Clearer" : feel;
    else if (pb.has_rk && pb.band === "steady") feel = "A slow patch";
    if (pb.has_rk) {
      // The slow patch (Rahu kaal; called "stuck stretch" before 9 Dec 2026). Every mention says what
      // the time suits, and the rest of the part gets its own sentence that names the part: the old
      // "Otherwise, <part line>" had nothing for "otherwise" to point at (Hitesh, 9 Dec 2026,
      // docs/review/reading-copy-2026-12-09.md). A patch that began in the part before says it
      // carries on, so no sentence repeats.
      const carried = Date.parse(rk!.start) < Date.parse(pb.start);
      const patch = carried ? `The slow patch runs on until ${clock(rk!.end)}.`
        : `A slow patch from ${clock(rk!.start)} to ${clock(rk!.end)}, better for routine things than for starting something new.`;
      const pname = PART_META[pb.id][0].toLowerCase();
      const endsPart = !carried && Date.parse(rk!.end) >= Date.parse(pb.end);
      const rest = endsPart ? `Before ${clock(rk!.start)}, the ${pname} ${REST_OF_PART[pb.band]}.` : `The rest of the ${pname} ${REST_OF_PART[pb.band]}.`;
      if (pb.has_best && bS >= rS) line = `${patch} Then the clearest part of the day from ${clock(clearFrom!)}.`;
      else if (pb.has_best) line = `The clearest part of the day from ${clock(hs!)}. ` + (carried ? patch : `Then a slow patch from ${clock(rk!.start)} to ${clock(rk!.end)}, better for routine things than for starting something new.`);
      else line = `${patch} ${rest}`;
    } else if (pb.has_best) line = `The clearest part of the day from ${clock(clearFrom!)}. ` + line;
    const [name, range] = PART_META[pb.id];
    return { id: pb.id, name, range, start: pb.start, end: pb.end, feel, band: pb.band, line };
  });
  // When morning, afternoon and evening still share one label, say it once (parts_summary) and the
  // app hides the per-part labels, so the lines carry the differences (4 Dec 2026).
  const ALL_DAY: Record<string, string> = {
    "Clear and bright": "Clear and bright all day", Easy: "Easy all day", Even: "Even all day",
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
  if (b.night_event) {
    parts.push({
      id: "night", name: "Night", range: "after 10pm", start: ten, end: b.next_sunrise, feel: "A turning point",
      line: `The Moon moves into a new sign ${b.night_event.slice(0, 10) === b.date ? "tonight" : "overnight"}, at ${clock(b.night_event)}, so tomorrow may feel different.`,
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
  const headlineAfter = evePatch ? `${{ strong: "A bright", good: "An easy", steady: "An even" }[eveBand as "strong" | "good" | "steady"]} evening${evePatch}.`
    : late && afterPool ? `${eveWord} evening, steady until ${clock(b.night_event!)}.`
    : afterPool ? pick(afterPool) : `${eveWord} evening.`;
  const headlineAfterDay = aftPatch ? `${{ strong: "A strong", good: "An easy", steady: "An even" }[aftBand as "strong" | "good" | "steady"]} afternoon ahead${aftPatch}.` : {
    strong: "A strong afternoon, with momentum on your side.", good: "An easy afternoon ahead.",
    steady: "An even afternoon ahead.", careful: "A slower afternoon, better kept light.",
    rough: "A low-energy afternoon. The essentials are enough.",
  }[aftBand];
  const underAfter = (theme.startsWith("Today is still") ? theme.split(".")[0].replace("Today is still", "The day is still").replace(/, (but|and) [a-z]+ than yesterday$/, "")
    : theme.split(".")[0].replace("Today leans", "The day still leans")) +
    ((eveBand === "strong" || eveBand === "good") && !evePatch ? ", and tonight is the best of it." : ".");

  let tomorrow = null;
  if (look.next_hour?.start && known) {
    const txt = (look.next_hour.text ?? "").replace("Your good hour today.", "Your good hour tomorrow.");
    tomorrow = { label: "Tomorrow's hour", start: look.next_hour.start, end: look.next_hour.end, text: txt || "Your good hour tomorrow." };
  }

  // Areas that moved: a positive one first, People included, at most three.
  let moved2 = shownKeys.filter((a) => Math.abs(s2[a]) > 1)
    .sort((x, y) => (Number(s2[x] <= 0) - Number(s2[y] <= 0)) || (Math.abs(s2[y]) - Math.abs(s2[x]))).slice(0, 3);
  if (!moved2.some((a) => s2[a] > 1)) {
    const pos = shownKeys.filter((a) => s2[a] > 0 && !moved2.includes(a));
    if (pos.length) {
      let top = pos[0];
      for (const a of pos) if (s2[a] > s2[top]) top = a;
      moved2 = [top, ...moved2].slice(0, 3);
    }
  }
  const areasNow = moved2.map((a) => ({ area: a, name: AREA_NAME[a], word: WORD[key(a, s2[a] > 0)], text: fill(TEXT[key(a, s2[a] > 0)]), lean: s2[a] > 0 }));
  const areasEvening = moved2.filter((a) => a !== "work")
    .map((a) => ({ area: a, name: AREA_NAME[a], word: WORD[key(a, s2[a] > 0)], text: EVENING_TEXT[key(a, s2[a] > 0)], lean: s2[a] > 0 }));

  const whyTagged = [{ tag: "The day", text: `Today's Moon sits in the part of your chart about ${TOPIC_FLAVOUR[b.topic_house]}.` }];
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
        : `From ${clock(hs!)} the hour is ruled by ${thePlanet(best.lord)}, and it is the clearest stretch of your day. It lasts until ${clock(he!)}.`,
    });
  } else if (best) whyTagged.push({ tag: "Good hour", text: "Without a birth time we can only narrow it to a two-hour window." });
  if (rk) {
    whyTagged.push({ tag: "Slow patch", text: `${clock(rk.start)} to ${clock(rk.end)} is Rahu kaal in ${b.city} today. In Vedic tradition this stretch comes every day, and it is kept for routine things, not new starts.` });
  }
  if (b.night_event) whyTagged.push({ tag: "Night", text: `The Moon moves into a new sign at ${clock(b.night_event)}.` });

  const why = [{
    reason_id: "moon", title: `Your Moon sign is ${b.natal_moon}`,
    text: `You were born with the Moon in ${b.natal_moon}. Today the Moon is in a spot where ${CHANDRA_PLAIN[b.moon_house_first]}.`,
  }];
  if (split && known) {
    why.push({
      reason_id: "turn", title: "Why the day changes",
      text: after.v > before.v
        ? "The Moon moves to a kinder place for you later today, which is why the morning is the hard part."
        : "The Moon moves somewhere quieter for you later today, which is why the early hours are your best.",
    });
  }
  if (best) {
    why.push({
      reason_id: "hour", title: `Why ${clock(hs!)}`,
      text: known
        ? `${span(hs!, he!)} is the hour that works best with your chart today, and it stays clear of the day's slower windows.`
        : "Without a birth time we can only narrow it down to a two-hour window. Add even a rough birth time to sharpen it.",
    });
  }

  return {
    contract: "reading/v0",
    generator: `sitara-engine rules ${b.rules} + template writer`,
    user_id: b.user_id, first_name: firstName, date: b.date,
    confidence: known ? "high" : "low", tone, start_flag: b.start_flag,
    headline_area: b.headline_area, topic_area: b.topic_area, hard, notification, lines_used: used,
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
  const head = `Your chart is in ${isAntar ? "a" : "a longer"} ${pick} chapter${until ? ` until ${until}` : ""}.`;
  const both = pick === hourLord && pick === smallBy;
  const tail = both ? ` ${cap(name)} also rules your good hour today and picks your small thing.`
    : pick === hourLord ? ` ${cap(name)} also rules your good hour today, one reason that hour stands out.`
    : ` That is why today's small thing comes from ${name}.`;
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
  const hours = first.map((r) => r.home.window_lines.best);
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
    recent.push(brief.suits ?? ""); // one entry a day, blank if none, so the last 7 are 7 days
    // Tomorrow's hour as tomorrow's own reading will have it: scored with today as its yesterday, because
    // today's headline area and "good for" line change its pick (fixed 8 Dec 2026: the evening's
    // "Tomorrow's good hour" could differ from the Tomorrow tab). The frozen v1 mocks keep the old way.
    let nh = i + 1 < dailies.length ? hours[i + 1] : null;
    if (nh && brief.rules === "v2") {
      const asPrev: PrevDay = { headline_area: brief.headline_area, hard: brief.hard, tone: brief.tone, recent_suits: recent.slice(-7) };
      nh = renderReading(scoreDay(natal, dailies[i + 1], asPrev, opts), firstName, null).home.window_lines.best;
    }
    const r: any = renderReading(brief, firstName, prev, { lighter_next: lighterNext, next_hour: nh, recent: recentLines.slice(-7).flat() });
    // One small thing, with its 14-day memory carried across the days built here.
    const st = pickSmallThing(brief.user_id, brief.date, brief.small_planets, daily.sun?.sunset ?? null, { ...small, history: smallHistory });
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
