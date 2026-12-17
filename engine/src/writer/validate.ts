// Checks every AI-written reading before anyone sees it. A reading that fails any check is retried
// once with the problems listed, then replaced by the template draft. Rules come from
// docs/voice-guide.md and CLAUDE.md (hard rules).

import type { WriterDraft } from "./brief.ts";

const CLOCK = /\b(1[0-2]|0?[1-9])(?::([0-5]\d))?\s?(am|pm)\b/gi;
/** A window: "7 to 9am", "7am to 9am", "between 3pm and 5pm", "11am-1pm". The start may omit am/pm. */
const WINDOW = /\b(1[0-2]|0?[1-9])(?::([0-5]\d))?\s?(am|pm)?\s?(?:to|and|until|till|-)\s?(1[0-2]|0?[1-9])(?::([0-5]\d))?\s?(am|pm)\b/gi;
const norm = (h: string, m: string | undefined, ap: string) => `${Number(h)}${m ? ":" + m : ""}${ap.toLowerCase()}`;
/** Every time in a text, normalised. A window counts as one time ("7am-9am") however it is spelled,
 *  so "7 to 9am" and "7am to 9am" match; single times: "4:05pm", "4pm" and "4 pm" all normalise. */
const clocks = (s: string) => {
  const out: string[] = [];
  const rest = s.replace(WINDOW, (_w, h1, m1, a1, h2, m2, a2) => {
    out.push(`${norm(h1, m1, a1 ?? a2)}-${norm(h2, m2, a2)}`);
    return " ";
  });
  for (const m of rest.matchAll(CLOCK)) out.push(norm(m[1], m[2], m[3]));
  return out;
};

/** Words that must never appear (CLAUDE.md: no scary words; voice guide: no personality labels). */
const BANNED = [
  "death", "die", "dying", "accident", "loss", "altercation", "disaster", "danger", "dangerous", "doom", "curse",
  "unlucky", "bad luck", "malefic", "evil", "tragedy", "illness", "injury", "fight", "warning",
  "lucky", "radiant", "sharp", "confident", "destined", "guaranteed", "you will", "they will", "people will",
  "invest*", "stock market", "diagnos*", "medicine", "lawyer", "lawsuit",
];
/** Astrology words: allowed in a field only if the engine's draft for that field already uses them. */
const JARGON = [
  "Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo", "Libra", "Scorpio", "Sagittarius", "Capricorn", "Aquarius", "Pisces",
  "Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu",
  "nakshatra", "hora", "dasha", "kaal", "retrograde", "transit", "planet", "zodiac", "horoscope", "house", "chart", "star",
];
const MAX_LEN: Record<string, number> = {
  headline: 90, under: 170, notification: 90, during: 90, after: 110, after_day: 90, part: 190, area: 140,
};

/** Whole phrases from the round 2 review (4 Dec 2026). Matched as one phrase, never as single words,
 *  so "asking for what you need" or "the day should ask less of you" still pass. */
const PHRASES: [string, RegExp][] = [
  ["kinder hour", /\bkinder hours?\b/i], ["lands (as a time verb)", /\blands? (at|between|around|from)\b/i], ["say yes", /\bsay yes\b/i], ["putting off", /\bputting (it |this |that )?off\b/i],
  ["been meaning to", /\bbeen meaning to\b/i], ["landing at", /\blanding at\b/i], ["starting at", /\bstarting at\b/i],
  ["a better hour", /\ba better hour\b/i], ["sitting with you", /\bsitting with you\b/i],
  ["harder conversation", /\bharder conversations?\b/i], ["ask, settle or plan", /\bask, settle or plan\b/i],
  ["keep it open", /\bkeep it open\b/i], ["worth going", /\bworth going\b/i], ["yours to spend", /\byours to spend\b/i],
  ["clearing the air without an if", /\bclearing the air\b(?!,? if\b)/i],
  // Misread test (17 Dec 2026): lines people took as a prediction, mostly of money coming in.
  ["leans towards", /\bleans? (inward, )?towards\b/i], ["practical side", /\bpractical (side|things)\b/i],
  ["money day", /\bmoney day\b/i], ["gains", /\bgains?\b/i], ["luck", /\bluck\b/i],
  ["can wait until tomorrow", /\bwait until tomorrow\b/i],
  // "Even" was renamed "Ordinary" (17 Dec 2026); Sonnet still wrote "A steady, even day" on the first day.
  ["even day", /\beven (day|morning|afternoon|evening)\b/i],
  // Fable's audit (17 Dec 2026): predictions and idioms.
  ["you'll", /\byou'll\b/i], ["fresh day", /\bfresh day\b/i], ["to spare", /\bto spare\b/i], ["feet up", /\bfeet up\b/i], ["clearest / easiest stretch", /\b(clearest|easiest stretch|best part of today)\b/i],
  ["lighter / easier from", /\b(lighter|easier) from\b/i],
];
/** Streak words, checked only in the headline, the line under it and the push. */
const STREAK = ["another", "again", "still", "finally"];
const STREAK_FIELDS = new Set(["headline", "under", "notification"]);
/** Orders that may not open the line under the headline or the push. */
const ORDERS = new Set(["use", "spend", "give", "tackle", "make", "save", "keep", "let", "put", "get", "go", "do", "try",
  "take", "stick", "rest", "wait", "leave", "clear", "don't", "dont"]);

/** Whole word (plus a plural "s"), except stems ending in "*" which match any ending. */
const has = (text: string, word: string) =>
  new RegExp(word.endsWith("*") ? `\\b${word.slice(0, -1)}` : `\\b${word}s?\\b`, "i").test(text);

/** "a" followed by a word starting with a vowel, and words where "a" is right ("a one-off", "a unique"). */
const A_BEFORE_VOWEL = /\b[Aa] ([aeiouAEIOU][\w'-]*)/g;
const A_OK = new Set(["one", "once", "one-off", "unique", "unit", "union", "universal", "usual", "useful", "user", "use", "usually", "euro", "european"]);

/** A time is allowed if the engine gave it; a window is also allowed if both its ends are times the
 *  engine gave (for example the hour's start and its "until" time joined into one range). */
function isAllowed(c: string, allowed: Set<string>): boolean {
  if (allowed.has(c)) return true;
  if (!c.includes("-")) return false;
  const ends = new Set([...allowed].flatMap((a) => a.split("-")));
  return c.split("-").every((e) => ends.has(e));
}

/** `screen`: the other text shown with this field (headline and line under appear together), where a
 *  draft time may move instead. */
function checkField(name: string, out: string, draft: string, allowedClocks: Set<string>, errors: string[], screen = "") {
  if (typeof out !== "string" || out.trim() === "") { errors.push(`${name}: empty`); return; }
  if (/[\u2014\u2013]/.test(out)) errors.push(`${name}: uses a dash; use a comma or full stop`);
  const max = MAX_LEN[name.replace(/\[.*$/, "").replace(/^parts$/, "part").replace(/^areas$/, "area")] ?? 170;
  if (out.length > max) errors.push(`${name}: ${out.length} characters, max ${max}`);
  for (const c of clocks(out)) if (!isAllowed(c, allowedClocks)) errors.push(`${name}: time ${c} is not one the engine gave`);
  // A time the draft states must survive, written the same way, in this field or (for the headline
  // and the line under it) in the other one, since both are on screen together.
  const kept = clocks(out + " " + screen);
  for (const c of clocks(draft)) if (!kept.includes(c)) errors.push(`${name}: must keep the time ${c}`);
  for (const w of BANNED) if (has(out, w) && !has(draft, w)) errors.push(`${name}: banned word "${w}"`);
  for (const w of JARGON) if (has(out, w) && !has(draft, w)) errors.push(`${name}: astrology word "${w}"`);
  for (const [label, re] of PHRASES) if (re.test(out) && !re.test(draft)) errors.push(`${name}: banned phrase "${label}"`);
  // "A even-paced day" (Sonnet, 7 Dec 2026 comparison): "a" before a vowel sound reads as a typo.
  for (const m of out.matchAll(A_BEFORE_VOWEL)) {
    if (!A_OK.has(m[1].toLowerCase()) && !draft.includes(m[0])) errors.push(`${name}: "a ${m[1]}" should be "an ${m[1]}"`);
  }
  if (STREAK_FIELDS.has(name)) {
    for (const w of STREAK) if (has(out, w) && !has(draft, w)) errors.push(`${name}: streak word "${w}"`);
    const first = out.trim().split(/[\s,.]+/)[0].toLowerCase().replace(/\u2019/g, "'");
    const draftFirst = draft.trim().split(/[\s,.]+/)[0].toLowerCase();
    if (ORDERS.has(first) && first !== draftFirst) errors.push(`${name}: starts with an order ("${first}")`);
  }
}

/** Returns a list of problems; empty means the reading may be shown. */
export function validate(
  out: WriterDraft, draft: WriterDraft, firstName?: string, guard: { must_keep: string[]; hold: string[] } = { must_keep: [], hold: [] },
): string[] {
  const errors: string[] = [];
  if (!out || typeof out !== "object") return ["no output"];
  // The model never receives the name, so it should never appear (privacy guard, 5 Dec 2026). To
  // avoid false alarms on names that are also words (Will, Joy, May), it only counts the capitalised
  // name mid-sentence or as an opening "Name,", and only when the draft did not already use that word.
  if (firstName && firstName.trim().length >= 2) {
    const n = firstName.trim().replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const mid = new RegExp(`(?:[^.!?\\s]\\s+${n}\\b)|(?:^${n},)`);
    const fields = [out.headline, out.under, out.notification, out.during, out.after, out.after_day,
      ...(out.parts ?? []).map((p) => p?.line), ...(out.areas ?? []).map((a) => a?.text)].filter((x) => typeof x === "string");
    const draftAll = JSON.stringify(draft);
    if (!new RegExp(`\\b${n}\\b`, "i").test(draftAll) && fields.some((f) => mid.test(f))) errors.push("output contains the person's name");
  }
  const all = [draft.headline, draft.under, draft.notification, draft.during, draft.after, draft.after_day,
    ...draft.parts.map((p) => p.line), ...draft.areas.map((a) => a.text)].join(" ");
  const allowed = new Set(clocks(all));
  for (const k of ["headline", "under", "notification", "during", "after", "after_day"] as const) {
    const screen = k === "headline" ? String(out.under ?? "") : k === "under" ? String(out.headline ?? "") : "";
    checkField(k, out[k], draft[k], allowed, errors, screen);
  }
  if (!Array.isArray(out.parts) || out.parts.length !== draft.parts.length) errors.push(`parts: expected ${draft.parts.length}`);
  else out.parts.forEach((p, i) => {
    if (p.id !== draft.parts[i].id) errors.push(`parts[${i}]: id must be ${draft.parts[i].id}`);
    checkField(`parts[${i}]`, p.line, draft.parts[i].line, allowed, errors);
  });
  if (!Array.isArray(out.areas) || out.areas.length !== draft.areas.length) errors.push(`areas: expected ${draft.areas.length}`);
  else out.areas.forEach((a, i) => {
    if (a.area !== draft.areas[i].area) errors.push(`areas[${i}]: area must be ${draft.areas[i].area}`);
    checkField(`areas[${i}]`, a.text, draft.areas[i].text, allowed, errors);
  });
  // The chain (17 Dec 2026): the part that holds the good hour keeps the day's area in the
  // template's words, and a hold-back area is never called good.
  const partsText = (out.parts ?? []).map((p) => String(p?.line ?? "")).join(" ").toLowerCase();
  for (const k of guard.must_keep) if (!partsText.includes(k.toLowerCase())) errors.push(`parts: keep the words "${k}" for the good hour`);
  if (Array.isArray(out.areas)) out.areas.forEach((a, i) => {
    if (guard.hold.includes(a?.area) && /\bgood (day|time|evening)\b/i.test(String(a?.text)) && !/\bgood (day|time|evening)\b/i.test(draft.areas[i]?.text ?? "")) {
      errors.push(`areas[${i}]: ${a.area} is a hold-back area today; do not call the day good for it`);
    }
  });
  // No sentence twice on one screen (voice guide).
  const sentences = [out.headline, out.under, ...(out.parts ?? []).map((p) => p.line), ...(out.areas ?? []).map((a) => a.text)]
    .join(" ").split(/(?<=[.!?])\s+/).map((s) => s.trim().toLowerCase()).filter((s) => s.length > 12);
  const seen = new Set<string>();
  for (const s of sentences) { if (seen.has(s)) errors.push(`repeated sentence: "${s}"`); seen.add(s); }
  return errors;
}
