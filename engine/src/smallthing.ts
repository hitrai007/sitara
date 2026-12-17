// "One small thing" (5 Dec 2026, replaces the remedies): one easy action a day, tied to a planet in
// today's sky, shown under the heading "One small thing" with "Suits today's <Planet>". Picks from
// SMALL_THINGS (content.ts) with these rules:
//   - candidate planets come from the rules (the Moon on a weaker day, else the headline area's
//     planet; then the lord of today's Moon nakshatra; then the weekday's planet), tried in that
//     order, and any other planet only if all of theirs were used in the last 14 days;
//   - nothing repeats within 14 days for a person;
//   - mantras only for people whose current city is in India, never in their first 14 days, and at
//     most once in 10 days;
//   - a daylight-only item comes with an `after_dark` alternative (same planet) that the app shows
//     after local sunset; with no sunset that day (polar), daylight items are skipped.
// Deterministic: the same person and day always give the same pick.

import { SMALL_THINGS, type SmallThing } from "./content.ts";
import { pickIndex } from "./rules.ts";

export const SMALL_PREFIX = "small:";
const BY_ID = new Map(Object.values(SMALL_THINGS).flat().map((t) => [t.id, t]));
export const isMantraId = (id: string) => BY_ID.get(id)?.kind === "mantra";

/** What came before: each earlier day's small thing ids (oldest first; any length, only the last
 *  14 days by date count). `india`: current city in India. `startedOn`: the person's first day (their
 *  local date of consent); null means unknown, so no mantras. */
export interface SmallContext {
  history?: { date: string; ids: string[] }[]; india?: boolean; startedOn?: string | null;
  /** Ids never picked today: small things that would pull against the day's direction (17 Dec 2026,
   *  SMALL_HOLD_BACK_SKIP in content.ts, set by buildReadings). */
  skip?: string[];
}

export interface SmallPick extends SmallThing { planet: string; until?: string }

const dayNum = (d: string) => Date.parse(`${d}T00:00:00Z`) / 86400e3;

export function pickSmallThing(
  uid: string, date: string, planets: string[], sunset: string | null, ctx: SmallContext = {},
): { small_thing: SmallPick; after_dark: SmallPick | null; ids: string[] } {
  const today = dayNum(date);
  const recent = (ctx.history ?? []).filter((h) => today - dayNum(h.date) >= 1 && today - dayNum(h.date) <= 14);
  const used = new Set(recent.flatMap((h) => h.ids));
  const mantraLately = recent.some((h) => today - dayNum(h.date) < 10 && h.ids.some(isMantraId));
  const mantraOk = !!ctx.india && !!ctx.startedOn && today - dayNum(ctx.startedOn) >= 14 && !mantraLately;
  const skip = new Set(ctx.skip ?? []);
  const allowed = (t: SmallThing) => (t.kind !== "mantra" || mantraOk) && (!t.day || !!sunset) && !skip.has(t.id);
  const order = (planet: string) => {
    const list = SMALL_THINGS[planet] ?? [];
    const start = pickIndex(list.length || 1, uid, date, planet, "small");
    return list.map((_, i) => list[(start + i) % list.length]);
  };
  // The rules' planets first; if all of theirs were used in the last 14 days (rare), any other
  // planet, in a fixed order per person and day, so the no-repeat always holds.
  const rest = Object.keys(SMALL_THINGS).filter((p) => !planets.includes(p))
    .sort((a, b) => pickIndex(1000, uid, date, a) - pickIndex(1000, uid, date, b));
  const tried = [...planets.filter((p) => SMALL_THINGS[p]), ...rest];
  let planet = tried[0], pick: SmallThing | undefined;
  for (const p of tried) {
    pick = order(p).find((t) => allowed(t) && !used.has(t.id));
    if (pick) { planet = p; break; }
  }
  // Only if all 90 were used in 14 days, which cannot happen: the one used longest ago.
  if (!pick) {
    const last = (id: string) => Math.max(-Infinity, ...recent.filter((h) => h.ids.includes(id)).map((h) => dayNum(h.date)));
    pick = order(planet).filter(allowed).sort((a, b) => last(a.id) - last(b.id))[0];
  }
  const small_thing: SmallPick = { ...pick!, planet };
  let after_dark: SmallPick | null = null;
  if (pick!.day) {
    small_thing.until = sunset!;
    // Same planet first; if all its after-dark items were used in the last 14 days, the next planet
    // in the order that has a fresh one (7 Dec 2026: the dasha planet goes first more often, which
    // ran some planets' few after-dark items dry), and only then a repeat.
    const fresh = (p: string) => order(p).find((t) => !t.day && allowed(t) && !used.has(t.id) && t.id !== pick!.id);
    let altPlanet = planet, alt = fresh(planet);
    for (const p of tried) {
      if (alt) break;
      alt = fresh(p);
      altPlanet = p;
    }
    if (!alt) { altPlanet = planet; alt = order(planet).find((t) => !t.day && allowed(t)); }
    after_dark = alt ? { ...alt, planet: altPlanet } : null;
  }
  return { small_thing, after_dark, ids: [pick!.id, ...(after_dark ? [after_dark.id] : [])] };
}

/** Small thing ids stored in a day's lines_used (memory), without the prefix. */
export const smallIdsOf = (lines: string[] = []) =>
  lines.filter((l) => l.startsWith(SMALL_PREFIX)).map((l) => l.slice(SMALL_PREFIX.length));
