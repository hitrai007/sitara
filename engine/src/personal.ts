// Personal factors (rules v2, 7 Dec 2026): what makes one person's day differ from another's in the
// same city, beyond the Moon. Read by rules.ts; no English here.
//
//   1. Gochara: where Sun, Mercury, Venus, Mars, Jupiter and Saturn are today, counted from the
//      person's birth Moon sign, with vedha (obstruction). Tables from Phaladeepika (Mantreswara)
//      ch. 26 v. 2 to 8, checked against the translation at https://www.siva.sh/phaladeepika/26/ .
//   2. Natal dignity of each planet (exalted, own sign, debilitated), BPHS ch. 3.
//   3. The current Vimshottari dasha lords (maha and antar), only when the chart says the dasha is
//      reliable (exact birth time, or a range that keeps the Moon in one nakshatra) AND the time is exact.
//
// Birth-time robustness: everything here needs only the birth Moon sign, the planets' signs and,
// for dasha, an exact time. When the Moon sign is uncertain (moon_sign_options holds two signs), the
// gochara terms are off.

import { PLANETS, SIGNS } from "./constants.ts";

/** Houses from the birth Moon where a transit is good, each with its vedha house (a planet there,
 *  other than the exempt partner, cancels the good result). Phaladeepika 26.3 to 26.8. */
export const GOCHARA_GOOD: Record<string, Record<number, number>> = {
  Sun: { 3: 9, 6: 12, 10: 4, 11: 5 },
  Moon: { 1: 5, 3: 9, 6: 12, 7: 2, 10: 4, 11: 8 },
  Mars: { 3: 12, 6: 9, 11: 5 },
  Mercury: { 2: 5, 4: 3, 6: 9, 8: 1, 10: 8, 11: 12 },
  Jupiter: { 2: 12, 5: 4, 7: 3, 9: 10, 11: 8 },
  Venus: { 1: 8, 2: 7, 3: 1, 4: 10, 5: 9, 8: 5, 9: 11, 11: 3, 12: 6 },
  Saturn: { 3: 12, 6: 9, 11: 5 },
};
/** No vedha between father and son: Sun and Saturn, Moon and Mercury (Phaladeepika 26.5, 26.6). */
const VEDHA_EXEMPT: Record<string, string> = { Sun: "Saturn", Saturn: "Sun", Moon: "Mercury", Mercury: "Moon" };

/** Exaltation, debilitation and own signs (BPHS ch. 3). */
export const EXALT: Record<string, string> = {
  Sun: "Aries", Moon: "Taurus", Mars: "Capricorn", Mercury: "Virgo", Jupiter: "Cancer", Venus: "Pisces", Saturn: "Libra",
};
export const DEBIL: Record<string, string> = {
  Sun: "Libra", Moon: "Scorpio", Mars: "Cancer", Mercury: "Pisces", Jupiter: "Capricorn", Venus: "Virgo", Saturn: "Aries",
};
export const OWN: Record<string, string[]> = {
  Sun: ["Leo"], Moon: ["Cancer"], Mars: ["Aries", "Scorpio"], Mercury: ["Gemini", "Virgo"],
  Jupiter: ["Sagittarius", "Pisces"], Venus: ["Taurus", "Libra"], Saturn: ["Capricorn", "Aquarius"],
};

/** Which areas each transiting planet colours (its karaka areas, as in rules.ts KARAKA). */
export const TRANSIT_AREAS: Record<string, ("work" | "money" | "love" | "health" | "mind")[]> = {
  Sun: ["work", "health"], Mercury: ["work", "money"], Venus: ["love", "money"], Mars: ["health", "work"],
};

/** How often each planet's transit is good once vedha is applied, measured over 4,800 random
 *  chart-days (200 charts x 24 dates, 2026 to 2035; scripts noted in docs/ENGINE.md). Slightly below
 *  good houses / 12 because vedha cancels some good placements. Used to centre the terms at zero. */
export const P_GOOD: Record<string, number> = { Sun: 0.27, Mercury: 0.32, Venus: 0.53, Mars: 0.17, Jupiter: 0.26, Saturn: 0.16 };

/** Weights. Starting guesses, tuned with scripts/backtest.ts; see docs/ENGINE.md section 11. */
export const PERSONAL_TUNING = {
  /** Each fast planet (Sun, Mercury, Venus, Mars) adds this times its centred result (between -2 and
   *  +2, average 0) to the day. */
  fast_each: 0.25,
  /** The four fast planets together move the day score by at most this much. */
  fast_cap: 0.75,
  /** Jupiter and Saturn each add this times their centred result. */
  slow_each: 0.25,
  /** Jupiter and Saturn together move the day score by at most this much. They can never on their
   *  own turn a steady day into a slower one (rules.ts applies that). */
  slow_cap: 0.5,
  /** Per-area nudge from a fast planet's placement. */
  area_each: 0.5,
};

export type Dignity = "exalted" | "own" | "debilitated" | null;

export interface Personal {
  /** House from the birth Moon and the result, per planet. Empty when the Moon sign is uncertain. */
  gochara: Record<string, { house: number; good: boolean; obstructed: boolean }>;
  /** Day-score terms, already capped. */
  fast: number; slow: number;
  /** Per-area nudges from the fast planets. */
  area: Record<string, number>;
  /** Natal dignity per planet (null when its sign is unknown, e.g. the Moon with no birth time). */
  dignity: Record<string, Dignity>;
  /** Current dasha lords, or null when the birth time is not exact or the dasha is unreliable. */
  dasha: { maha: string; maha_ends: string; antar: string | null; antar_ends: string | null } | null;
}

const clip = (x: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, x));

export function dignityOf(planet: string, sign: string | null | undefined): Dignity {
  if (!sign) return null;
  if (EXALT[planet] === sign) return "exalted";
  if (OWN[planet]?.includes(sign)) return "own";
  if (DEBIL[planet] === sign) return "debilitated";
  return null;
}

/** House (1 to 12) of a sign counted from another, whole signs. */
export const houseFrom = (sign: string, from: string) =>
  ((SIGNS.indexOf(sign as never) - SIGNS.indexOf(from as never) + 12) % 12) + 1;

/** Gochara result of one planet: good if in a good house and no other planet (except its exempt
 *  partner) sits in the matching vedha house. `houses` maps every classical planet to its house. */
export function gocharaOf(planet: string, houses: Record<string, number>) {
  const house = houses[planet];
  const vedha = GOCHARA_GOOD[planet]?.[house];
  if (vedha === undefined) return { house, good: false, obstructed: false };
  const obstructed = Object.entries(houses).some(([p, h]) => p !== planet && p !== VEDHA_EXEMPT[planet] && h === vedha);
  return { house, good: !obstructed, obstructed };
}

// deno-lint-ignore no-explicit-any
export function personalFactors(natal: any, daily: any): Personal {
  const known = natal.birth?.time_precision === "exact";
  const opts: string[] | null = natal.moon_sign_options ?? null;
  const moonSure = known || !opts || opts.length === 1;
  const moonSign: string = natal.moon.sign;

  const gochara: Personal["gochara"] = {};
  let fast = 0, slow = 0;
  const area: Record<string, number> = { work: 0, money: 0, love: 0, health: 0, mind: 0 };
  if (moonSure && daily.transits) {
    const houses: Record<string, number> = {};
    for (const p of PLANETS) if (daily.transits[p]) houses[p] = houseFrom(daily.transits[p].sign, moonSign);
    for (const p of ["Sun", "Mercury", "Venus", "Mars", "Jupiter", "Saturn"]) {
      if (!houses[p]) continue;
      const g = gocharaOf(p, houses);
      gochara[p] = g;
      // Centred on how often the planet is good in practice (P_GOOD), so the
      // transits make people differ without making the average day slower: Saturn is good in only
      // 3 of 12 houses, and an uncentred +1/-1 would pull most people down most of the time.
      const pGood = P_GOOD[p];
      const s = 2 * ((g.good ? 1 : 0) - pGood);
      if (p === "Jupiter" || p === "Saturn") slow += s * PERSONAL_TUNING.slow_each;
      else {
        fast += s * PERSONAL_TUNING.fast_each;
        for (const a of TRANSIT_AREAS[p]) area[a] += s * PERSONAL_TUNING.area_each;
      }
    }
    fast = clip(fast, -PERSONAL_TUNING.fast_cap, PERSONAL_TUNING.fast_cap);
    slow = clip(slow, -PERSONAL_TUNING.slow_cap, PERSONAL_TUNING.slow_cap);
  }

  const dignity: Record<string, Dignity> = {};
  for (const p of PLANETS) dignity[p] = dignityOf(p, natal.planets?.[p]?.sign);

  const cd = daily.current_dasha;
  const dasha = known && natal.dasha?.reliable !== false && cd?.maha
    ? { maha: cd.maha, maha_ends: cd.maha_ends, antar: cd.antar ?? null, antar_ends: cd.antar_ends ?? null }
    : null;
  return { gochara, fast, slow, area, dignity, dasha };
}
