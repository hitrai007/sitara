// The good wish (6 Dec 2026, docs/good-wish.md): about once a week the app suggests sending someone a
// good wish in Jupiter's hour. In Vedic tradition each hour of the day (a hora) belongs to a planet,
// in a fixed order from sunrise, and Jupiter's is the hour of blessings and generosity.
//
// The engine's part, written into Today's reading once (it never changes):
//   - which of today's Jupiter horas can be suggested (waking hours, outside the three slow windows);
//   - the lines for the card and the writing sheet, picked from the bank in wishlines.ts, skipping
//     the ids the person was actually shown recently (profiles.wish_seen, filled by the events
//     function when the app reports `wish_shown`).
// The app's part: whether the card shows today (once a week at most, who to name, backing off), and
// filling in the name. Names never reach the server.
//
// Deterministic: the same person, day and history always give the same lines.

import { pickIndex } from "./rules.ts";
import { type Starter, type StarterTag, type WishLine, WISH_OPEN, WISH_PERSON, WISH_STARTERS, WISH_STORY, WISH_STORY_THURSDAY } from "./wishlines.ts";

/** How many recently shown ids each bank skips. About one card a week, so 16 cards between repeats is about
 *  four months for a story line (20 lines outside Thursdays). */
export const WISH_WINDOWS = { story: 16, person: 12, open: 8, starter: 15 } as const;
/** Earliest and latest local start of a hora the card may suggest (waking hours). */
export const WISH_FROM_HOUR = 9, WISH_UNTIL_HOUR = 21;

export interface WishHour { start: string; end: string }
export interface WishBlock {
  /** Today's suggestable Jupiter horas in the city's time, earliest first. The app shows the first
   *  one that has not ended; none left means no card today. */
  hours: WishHour[];
  /** Thursday is Jupiter's own day (vara). The app prefers Thursdays for the card that names nobody. */
  thursday: boolean;
  story: WishLine;
  /** Three choices; the app takes the first, or the next if the first was used for the same person. */
  persons: WishLine[];
  open: WishLine;
  /** Starters for the writing sheet: up to 6 "any" plus up to 3 of each timed tag. */
  starters: Starter[];
}

const T = (s: string) => Date.parse(s);
const localHour = (iso: string) => Number(iso.slice(11, 13)) + Number(iso.slice(14, 16)) / 60;

/** Jupiter horas that start between 9:00 and 21:00 local and do not touch Rahu kaal, Yamaganda or
 *  Gulika. Uses the hora list buildDaily already makes (DailyContext.windows.hora). */
// deno-lint-ignore no-explicit-any
export function jupiterHours(daily: any): WishHour[] {
  const w = daily?.windows ?? {};
  const blocked = ["rahu_kaal", "yamaganda", "gulika"].map((k) => w[k]).filter((x) => x && x.start);
  // deno-lint-ignore no-explicit-any
  return (w.hora ?? []).filter((h: any) => {
    if (h.lord !== "Jupiter") return false;
    // Only hours that start on this date (night horas run past midnight).
    if (!String(h.start).startsWith(daily.date)) return false;
    const hr = localHour(h.start);
    if (hr < WISH_FROM_HOUR || hr >= WISH_UNTIL_HOUR) return false;
    // deno-lint-ignore no-explicit-any
    return !blocked.some((b: any) => T(h.start) < T(b.end) && T(b.start) < T(h.end));
  }).map((h: { start: string; end: string }) => ({ start: h.start, end: h.end }));
}

/** Lines from `list`, in a fixed order per person and day, with recently seen ids last. */
function ordered<L extends WishLine>(list: L[], seen: string[], window: number, ...keys: unknown[]): L[] {
  if (!list.length) return [];
  // The window counts this bank's own ids only (the history mixes all banks).
  const mine = new Set(list.map((l) => l.id));
  const recent = new Set(seen.filter((id) => mine.has(id)).slice(-window));
  const start = pickIndex(list.length, ...keys);
  const rot = list.map((_, i) => list[(start + i) % list.length]);
  // Never seen recently first; if every line was, the one seen longest ago first.
  const fresh = rot.filter((l) => !recent.has(l.id));
  const stale = rot.filter((l) => recent.has(l.id)).sort((a, b) => seen.lastIndexOf(a.id) - seen.lastIndexOf(b.id));
  return [...fresh, ...stale];
}

/** The wish block for a person's day, or null when today has no suggestable Jupiter hour.
 *  `seen`: ids the person was shown, oldest first (profiles.wish_seen). */
// deno-lint-ignore no-explicit-any
export function wishBlock(uid: string, daily: any, seen: string[] = []): WishBlock | null {
  const hours = jupiterHours(daily);
  if (!hours.length) return null;
  const date: string = daily.date;
  const thursday = daily?.panchang?.vara === "Jupiter";
  const stories = thursday
    ? [...ordered(WISH_STORY_THURSDAY, seen, WISH_WINDOWS.story, uid, date, "wish-thu"), ...ordered(WISH_STORY, seen, WISH_WINDOWS.story, uid, date, "wish-story")]
    : ordered(WISH_STORY, seen, WISH_WINDOWS.story, uid, date, "wish-story");
  const starters: Starter[] = [];
  const quota: Record<StarterTag, number> = { any: 6, day: 3, afternoon: 3, evening: 3, night: 3 };
  for (const tag of Object.keys(quota) as StarterTag[]) {
    starters.push(...ordered(WISH_STARTERS.filter((s) => s.tag === tag), seen, WISH_WINDOWS.starter, uid, date, "wish-w", tag).slice(0, quota[tag]));
  }
  return {
    hours,
    thursday,
    story: stories[0],
    persons: ordered(WISH_PERSON, seen, WISH_WINDOWS.person, uid, date, "wish-p").slice(0, 3),
    open: ordered(WISH_OPEN, seen, WISH_WINDOWS.open, uid, date, "wish-o")[0],
    starters,
  };
}

/** All ids in the bank, for the events function to accept only real ones. */
export const WISH_IDS = new Set([...WISH_STORY, ...WISH_STORY_THURSDAY, ...WISH_PERSON, ...WISH_OPEN, ...WISH_STARTERS].map((l) => l.id));

/** Adds newly shown ids to the history, keeping the last `keep`. */
export function addSeen(seen: string[], ids: string[], keep = 120): string[] {
  const valid = ids.filter((id) => WISH_IDS.has(id));
  return [...seen.filter((id) => !valid.includes(id)), ...valid].slice(-keep);
}
