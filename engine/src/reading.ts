// Template writer: turns a DayBrief (rules.ts) into the reading/v0 JSON the app reads
// (docs/reading-contract-v0.md). This is the deterministic fallback for the AI writer (step 4) and,
// until that lands, the writer itself. Every string follows docs/voice-guide.md. No em dashes.
//
// Port of the templates in tools/make_readings.py; test/reading.test.ts checks the output is
// identical to the approved mocks in mocks/readings/.

import { band, type Band, type DayBrief, type PrevDay, scoreDay, type ShownArea } from "./rules.ts";
import { CHANDRA_PLAIN, REMEDIES, TOPIC_FLAVOUR } from "./content.ts";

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
  money: "Today leans towards money and the practical side of life. Small sums matter.",
  health: "Today leans towards your body and energy. How you pace yourself shapes the day.",
  mind: "Today leans inward, towards your thoughts and plans. Quiet time pays off.",
};
const FEEL: Record<Band, string> = {
  strong: "Clear and bright", good: "Easy", steady: "Even", careful: "Slow to get going", rough: "Low and slow",
};
const PART_LINE: Record<string, Record<Band, string>> = {
  morning: {
    strong: "A good start. Put the harder thing first.", good: "An easy start. Get the awkward task done early.",
    steady: "An ordinary start. Clear the small things.",
    careful: "Stick to what's already on your list. It picks up later.",
    rough: "Go gently. Do the essentials and leave the rest.",
  },
  afternoon: {
    strong: "The strongest stretch of the day. Use it for what matters.", good: "Things move without forcing.",
    steady: "Even and workable.", careful: "Things may take longer than you want.",
    rough: "Energy dips. Keep the afternoon light.",
  },
  evening: {
    strong: "Good for plans and people. Say yes to the invitation.", good: "Good for long talks and slow dinners.",
    steady: "A quiet evening. Nothing needs pushing.",
    careful: "Keep it light. Leave decisions for another day.",
    rough: "Rest early. Tomorrow looks after itself.",
  },
};
const PART_FEEL_OVERRIDE: Record<string, Partial<Record<Band, string>>> = {
  afternoon: { careful: "Patchy" }, evening: { careful: "Slow and quiet", rough: "Low-key" },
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
  "love:true": "The easiest part of today. Time with people you're close to comes without effort.",
  "love:false": "Small comments can land harder than meant. Listen first.",
  "work:true": "Effort lands today. Follow up on something already moving.",
  "work:false": "Finish rather than start. Anything that needs a reply goes better later.",
  "money:true": "A good day to ask, settle or plan.",
  "money:false": "Wait a day on anything you don't need.",
  "feel:true": "You have energy to spare. Good for a walk or a fresh routine.",
  "feel:false": "Energy is lower than usual. Don't judge the day by its first hours.",
};
const EVENING_TEXT: Record<string, string> = {
  "love:true": "If someone has been on your mind, tonight is a good time to reach out.",
  "love:false": "Keep tonight's conversations light.",
  "money:true": "A calm evening to look over plans.",
  "money:false": "Leave spending decisions for tomorrow.",
  "feel:true": "Still plenty in the tank this evening.",
  "feel:false": "Wind down a little earlier than usual.",
};

export interface Lookahead {
  /** "tomorrow", a weekday name ("Friday") for the next lighter day, or null if none is known. */
  lighter_next?: string | null;
  /** Tomorrow's best window line (window_lines.best of tomorrow's reading), if known. */
  next_hour?: { start: string; end: string; text?: string } | null;
}

// deno-lint-ignore no-explicit-any
export function renderReading(b: DayBrief, firstName: string, prev: any | null, look: Lookahead = {}) {
  const { known, best, hard, split, before, after } = b;
  const tone = b.tone;
  const prevHard = !!prev && !!prev.hard;
  const suits = b.suits;
  const hs = b.hour_start, he = b.hour_end;
  const t = best ? clock(hs!) : null;
  const part = b.part_of_day;
  const window = best ? `around ${span(hs!, he!)}` : null;

  let lift: string | null = null;
  if (hard && look.lighter_next) lift = look.lighter_next === "tomorrow" ? "Tomorrow starts lighter." : `${look.lighter_next} looks lighter.`;

  // Headline: forecast first, with the exact hour. Never an order, never a personality word.
  let headline: string;
  if (!best) headline = "A quiet day. Go at your own pace.";
  else if (!known) {
    const mood = { strong: "A bright day", good: "A good day", steady: "An ordinary day", careful: "A slower day", rough: "A slower day", split: "A day of two halves" }[tone];
    headline = hard || tone === "steady" ? `${mood}, easier in the ${part}.` : `${mood}, at its best in the ${part}.`;
  } else if (hard && prevHard) {
    headline = `Another slower one, but your kinder hour comes ${part === "morning" ? "early" : "later"}, at ${t}.`;
  } else if (split && after.v > before.v) {
    const bb = band(before.v);
    headline = bb === "rough" || bb === "careful"
      ? `A heavy start, and it isn't you. It should feel lighter from ${t}.`
      : bb === "steady" ? `A slower start, and it gets better from ${t}.` : `A good day that gets better from ${t}.`;
  } else if (split) headline = `A strong day until about ${clock(after.start)}. Your hour is ${t}.`;
  else if (hard) {
    const lead = part !== "morning" ? "A heavy morning" : "A slower day";
    headline = `${lead}, and it isn't you. ` + (part !== "morning" ? `It should feel lighter from ${t}.` : `Your kinder hour is ${t}.`);
  } else if (tone === "strong") headline = `A strong ${part} ahead, at its best at ${t}.`;
  else if (tone === "good") headline = `A good day, with your best hour at ${t}.`;
  else headline = `An ordinary day, with a better hour at ${t}.`;

  // The line under it: what to make of it. A use for the hour only when the engine gives one.
  let under: string;
  if (!best) under = "Nothing needs pushing today.";
  else if (!known) {
    under = `The better window is ${window}. If something can wait, wait for then.`;
    if (prev === null) under += " We don't have your birth time, so this is a window rather than an exact hour.";
  } else if (hard) {
    under = prevHard && lift ? `Keep today small. ${lift}`
      : suits ? `If something has been sitting with you, ${t} is a kinder hour for it.`
      : `Let ${t} be the first thing that asks something of you.`;
    if (lift && !prevHard) under += ` ${lift}`;
  } else if (suits) {
    under = `It's a good hour for ${suits}.`;
    if (tone === "steady") under += " If nothing needs it, that's fine too.";
  } else under = `If something can wait until ${t}, it can. If it can't, that's fine too.`;

  // Push: the same hour, written the same way.
  const leadPhrase = headline.split(",")[0].split(". ")[0].replace(/\.+$/, "");
  let notification: string;
  if (!best) notification = headline;
  else if (!known) notification = `${leadPhrase}. ${cap(window!)} is the better window.`;
  else if (hard) notification = `${leadPhrase}. If you can, keep the harder thing for ${t}.`;
  else if (suits) notification = `${leadPhrase}. ${t} is a good hour for ${suits}.`;
  else notification = `${leadPhrase}. If something can wait, ${t} is the better hour.`;
  if (notification.length > 110) {
    const cut = notification.slice(0, 107);
    const i = cut.lastIndexOf(" ");
    notification = (i >= 0 ? cut.slice(0, i) : cut) + "...";
  }

  // Opened during or after the hour.
  let during: string | null = null, later: { headline: string; summary: string } | null = null;
  if (best) {
    during = `You're in your good hour now, until ${clock(he!)}.`;
    const rest = {
      strong: "The rest of the day keeps its pace.", good: "The rest of the day stays easy.",
      steady: "The rest of the day runs steady.", careful: "The rest of the day stays slower, so keep it light.",
      rough: "The rest of the day stays slower, so keep it light.",
    }[b.rest_band];
    const nh = known && look.next_hour?.start ? clock(look.next_hour.start) : null;
    let nxt: string;
    if (lift === "Tomorrow starts lighter.") nxt = nh ? `Tomorrow starts lighter, and its good hour opens at ${nh}.` : "Tomorrow starts lighter.";
    else if (nh) nxt = `Tomorrow's good hour opens at ${nh}.` + (lift ? ` ${lift}` : "");
    else nxt = lift || "Tomorrow brings a new hour.";
    const leadLater = known ? `Your good hour was at ${t}.` : `Your better window was ${window}.`;
    later = { headline: `${leadLater} ${rest}`, summary: nxt };
  }

  const remedyHeading = hard ? "To make the heavy part lighter" : "To make the most of it";
  const remedyIntro = hard
    ? "Today's slower pace comes from where the Moon is, not from you. These small things help soften it."
    : "The sky is on your side today. A small ritual helps you keep it that way.";

  const bestLine = best
    ? { start: hs!, end: he!, text: suits ? `Good for ${suits}.` : hard ? "Your kinder hour today." : "The better hour today." }
    : null;
  const avoidLine = b.avoid ? { start: b.avoid.start, end: b.avoid.end, text: "No fresh starts. No big decisions." } : null;

  // Chapters: before your hour, your hour, after it.
  const chapterText = (bnd: Band, when: "before" | "after") => when === "before"
    ? { strong: "Steady work. Save the bigger thing for your hour.", good: "Steady work. Save the bigger thing for your hour.",
      steady: "Ordinary pace. Clear the small things.", careful: "Go slow. Finish things rather than start new ones.",
      rough: "Go slow. Finish things rather than start new ones." }[bnd]
    : { strong: "Keep going on what you started.", good: "Keep going on what you started.", steady: "Keep it light.",
      careful: "Keep the evening light and sleep a little earlier.", rough: "Keep the evening light and sleep a little earlier." }[bnd];
  const chapters: { label: string; text: string }[] = [];
  if (best) {
    chapters.push({ label: `Until ${clock(hs!)}`, text: chapterText(b.chapter_before_band, "before") });
    chapters.push({ label: span(hs!, he!), text: hard ? "Your kinder hour. Keep it for the thing that matters most." : "Your better hour. Use it if something needs it." });
    chapters.push({ label: "After that", text: chapterText(b.chapter_after_band, "after") + (lift ? ` ${lift}` : "") });
  }

  // Areas (older field): only the ones that moved.
  const s2 = b.shown;
  const sentences: Record<string, string> = {
    "work:true": "Follow up on something already moving. Effort lands today.",
    "work:false": "Finish what you started." + (t && known ? ` Don't open anything new before ${t}.` : ""),
    "money:true": "Money should be the easier subject today." + (t && known ? ` If something needs asking or settling, ${t} is the hour.` : ""),
    "money:false": "Wait a day on anything you don't need.",
    "love:true": "People close to you are easy to reach. Make the plan.",
    "love:false": "Listen first. Keep plans at home light.",
    "feel:true": "You have energy to spare. Good for a workout or a fresh routine.",
    "feel:false": "Energy is lower. Plan fewer things today.",
  };
  const shownKeys = Object.keys(s2) as ShownArea[];
  const moved = shownKeys.filter((a) => Math.abs(s2[a]) > 1).sort((x, y) => Math.abs(s2[y]) - Math.abs(s2[x])).slice(0, 3);
  const areas = moved.map((a) => ({ area: a, band: band(s2[a]), lean: s2[a] > 0, text: sentences[key(a, s2[a] > 0)] }));

  // v0.5 layer: theme, the day in parts, time-aware headlines, areas now and tonight, tagged why.
  const theme = THEME[b.topic_area];
  const rk = b.rahu;
  const parts: Record<string, string>[] = b.parts.map((pb) => {
    let feel = PART_FEEL_OVERRIDE[pb.id]?.[pb.band] ?? FEEL[pb.band];
    let line = PART_LINE[pb.id][pb.band];
    const bS = hs ? Date.parse(hs) : 0, rS = rk ? Date.parse(rk.start) : 0;
    if (pb.has_best && pb.has_rk) feel = bS > rS ? "Patchy, then clear" : "Clear, then patchy";
    else if (pb.has_best) feel = pb.band === "careful" || pb.band === "rough" ? "Clearer" : feel;
    if (pb.has_rk) {
      line = `A stuck stretch from ${clock(rk!.start)} to ${clock(rk!.end)}. ` +
        (pb.has_best && bS > rS ? `Then the clearest part of the day from ${clock(hs!)}.` : "Otherwise, " + lowerFirst(line));
    } else if (pb.has_best) line = `The clearest part of the day from ${clock(hs!)}. ` + line;
    const [name, range] = PART_META[pb.id];
    return { id: pb.id, name, range, start: pb.start, end: pb.end, feel, line };
  });
  const ten = `${b.date}T22:00:00${b.off}`;
  if (b.night_event) {
    parts.push({
      id: "night", name: "Night", range: "after 10pm", start: ten, end: b.next_sunrise, feel: "A turning point",
      line: `The Moon moves into a new sign at ${clock(b.night_event)}, so tomorrow may feel different.`,
    });
  }

  let headlineBefore = headline;
  if (best && known && split && after.v > before.v && ["Easy", "Clear and bright"].includes(parts[0].feel)) {
    headlineBefore = `A good day that gets better from ${clock(hs!)}.`;
  }
  const headlineDuring = best && !known ? `Your better window is now, until ${clock(he!)}.`
    : best ? `The clearest part of your day is now, until ${clock(he!)}.` : headline;
  const eveWord = { strong: "A bright", good: "A warm, easy", steady: "A quiet", careful: "A slow", rough: "A low-key" }[b.evening_band];
  const late = !!b.night_event && Date.parse(b.night_event) < Date.parse(`${b.date}T23:59:00${b.off}`);
  const headlineAfter = `${eveWord} evening` +
    (late && ["strong", "good", "steady"].includes(b.evening_band) ? `, steady until ${clock(b.night_event!)}.` : ".");
  const headlineAfterDay = {
    strong: "A strong afternoon. Keep the momentum going.", good: "An easy afternoon ahead.",
    steady: "An even afternoon. Nothing needs pushing.", careful: "A slower afternoon. Keep it light.",
    rough: "A low-energy afternoon. Do the essentials.",
  }[b.afternoon_band];
  const underAfter = theme.split(".")[0].replace("Today leans", "The day still leans") +
    (b.evening_band === "strong" || b.evening_band === "good" ? ", and tonight is the best of it." : ".");

  let tomorrow = null;
  if (look.next_hour?.start && known) {
    const txt = (look.next_hour.text ?? "").replace("Your kinder hour today.", "A kinder hour tomorrow.")
      .replace("The better hour today.", "The better hour tomorrow.");
    tomorrow = { label: "Tomorrow's hour", start: look.next_hour.start, end: look.next_hour.end, text: txt || "The better hour tomorrow." };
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
  const areasNow = moved2.map((a) => ({ area: a, name: AREA_NAME[a], word: WORD[key(a, s2[a] > 0)], text: TEXT[key(a, s2[a] > 0)], lean: s2[a] > 0 }));
  const areasEvening = moved2.filter((a) => a !== "work")
    .map((a) => ({ area: a, name: AREA_NAME[a], word: WORD[key(a, s2[a] > 0)], text: EVENING_TEXT[key(a, s2[a] > 0)], lean: s2[a] > 0 }));

  const whyTagged = [{ tag: "The day", text: `Today's Moon sits in the part of your chart about ${TOPIC_FLAVOUR[b.topic_house]}.` }];
  if (["Slow to get going", "Low and slow"].includes(parts[0].feel)) {
    whyTagged.push({ tag: "Morning", text: "Until later in the day the Moon is at a weak angle to your birth Moon, which slows the start." });
  }
  if (best && known) {
    whyTagged.push({ tag: "Good hour", text: `From ${clock(hs!)} the hour is ruled by ${best.lord}, a friendly planet for your Moon sign. It lasts until ${clock(he!)}.` });
  } else if (best) whyTagged.push({ tag: "Good hour", text: "Without a birth time we can only narrow it to a two-hour window." });
  if (rk) {
    whyTagged.push({ tag: "Leave empty", text: `${clock(rk.start)} to ${clock(rk.end)} is Rahu kaal in ${b.city} today, a daily stretch kept free of new starts.` });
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

  const remedies = b.remedies.map(({ planet, index }) => ({ planet, ...REMEDIES[planet][index] }));
  let callback: string | null = null;
  if (prev && ["careful", "rough"].includes(prev.tone) && (tone === "careful" || tone === "rough")) {
    callback = "Yesterday also asked you to go slower. Today is the same kind of day, so keep the lighter plan.";
  } else if (prev) {
    const prevTitles = new Set((prev.home.remedies as { title: string }[]).map((r) => r.title));
    for (const r of remedies) {
      if (prevTitles.has(r.title) && r.kind === "mantra") {
        callback = `Yesterday you had ${r.title} too. Today a few quiet repetitions are enough, and you can add a white flower nearby for a little extra calm.`;
        break;
      }
    }
  }

  return {
    contract: "reading/v0",
    generator: "sitara-engine rules v1 + template writer",
    user_id: b.user_id, first_name: firstName, date: b.date,
    confidence: known ? "high" : "low", tone, start_flag: b.start_flag,
    headline_area: b.headline_area, hard, notification,
    home: {
      headline, summary: under, chapters, areas,
      window_lines: { best: bestLine, avoid: avoidLine },
      segments: b.segs.map((s) => ({ start: s.start, end: s.end, band: band(s.v) })),
      why, remedies, remedy_callback: callback, remedy_heading: remedyHeading, remedy_intro: remedyIntro,
      during, later, theme,
      headlines: { before: headlineBefore, during: headlineDuring, after: headlineAfter, after_day: headlineAfterDay },
      unders: { before: theme, during: theme, after: underAfter, after_day: theme },
      tomorrow, parts, areas_now: areasNow, areas_evening: areasEvening, why_tagged: whyTagged,
    },
  };
}

// Third person, for someone else's day. The app swaps {name} for their name. The cause stays the
// sky, never them. The AI writer will take the subject as an input instead.
const THIRD: [string, string][] = [
  ["You're in your good hour now", "{name} is in their good hour now"],
  ["and it isn't you", "and it isn't {name}"],
  ["not from you", "not from {name}"],
  ["sitting with you,", "sitting with {name},"],
  ["asks something of you", "asks something of {name}"],
  ["You were born with the Moon in", "{name} was born with the Moon in"],
  ["We don't have your birth time", "We don't have {name}'s birth time"],
  ["Your good hour", "{name}'s good hour"], ["your good hour", "{name}'s good hour"],
  ["Your better window", "{name}'s better window"],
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
export function thirdPerson<T>(obj: T): T {
  if (typeof obj === "string") return THIRD.reduce((s, [a, b]) => s.split(a).join(b), obj as string) as T;
  if (Array.isArray(obj)) return obj.map(thirdPerson) as T;
  if (obj && typeof obj === "object") return Object.fromEntries(Object.entries(obj).map(([k, v]) => [k, thirdPerson(v)])) as T;
  return obj;
}

const WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

/** Readings for consecutive days of one person, with look-ahead (when a hard day eases, tomorrow's
 *  hour) and look-back (anti-repetition, remedy callbacks). `dailies` must be in date order.
 *  `recentSuits`: "good hour for" lines shown on the days before the first one (the server stores them). */
// deno-lint-ignore no-explicit-any
export function buildReadings(natal: any, dailies: any[], firstName: string, prevReading: any | null = null, recentSuits: string[] = []) {
  const first = dailies.map((d) => renderReading(scoreDay(natal, d, null), firstName, null));
  const light = first.map((r) => !r.hard);
  const hours = first.map((r) => r.home.window_lines.best);
  // deno-lint-ignore no-explicit-any
  const out: any[] = [];
  let prev = prevReading;
  const recent = [...recentSuits];
  dailies.forEach((daily, i) => {
    let lighterNext: string | null = null;
    const nxt = light.findIndex((l, j) => j > i && l);
    if (nxt >= 0) lighterNext = nxt === i + 1 ? "tomorrow" : WEEKDAYS[new Date(dailies[nxt].date + "T12:00:00Z").getUTCDay()];
    const nh = i + 1 < dailies.length ? hours[i + 1] : null;
    const pd: PrevDay | null = prev ? { headline_area: prev.headline_area, hard: prev.hard, tone: prev.tone, recent_suits: recent.slice(-7) } : null;
    // deno-lint-ignore no-explicit-any
    const brief = scoreDay(natal, daily, pd);
    if (brief.suits) recent.push(brief.suits);
    const r: any = renderReading(brief, firstName, prev, { lighter_next: lighterNext, next_hour: nh });
    const { remedies: _r, ...rest } = r.home;
    r.home_third = thirdPerson(rest);
    out.push(r);
    prev = r;
  });
  return out;
}
