// Ashtakavarga: for each of the seven planets, which of the 12 signs are "supported" (get a bindu,
// a point) by the eight reference points of the birth chart (the seven planets and the lagna).
//
// Status (7 Dec 2026): computed and tested, NOT wired into any reading. A later version may use a
// transit planet's bindus in the sign it is crossing as a finer gochara (transit) score than the
// house-from-Moon rules in personal.ts. Needs the lagna, so exact birth times only: returns null
// otherwise.
//
// How it works: BAV[planet][contributor] lists the houses, counted from the contributor's own sign
// (1 = that sign), where the planet gets a bindu. Bhinnashtakavarga (BAV) = one planet's 12-sign
// table; Sarvashtakavarga (SAV) = the seven BAVs added up. Totals are fixed whatever the chart:
// Sun 48, Moon 49, Mars 39, Mercury 54, Jupiter 56, Venus 52, Saturn 39, SAV 337. The tests check
// those totals; any typo in a table breaks them.
//
// Source: Brihat Parashara Hora Shastra ch. 66 (Ashtakavarga), as tabulated by Jagannatha Hora.

import { PLANETS, SIGNS } from "./constants.ts";

type Contributor = (typeof PLANETS)[number] | "Lagna";
export const CONTRIBUTORS: Contributor[] = [...PLANETS, "Lagna"];

export const BAV: Record<string, Record<Contributor, number[]>> = {
  Sun: {
    Sun: [1, 2, 4, 7, 8, 9, 10, 11], Moon: [3, 6, 10, 11], Mars: [1, 2, 4, 7, 8, 9, 10, 11],
    Mercury: [3, 5, 6, 9, 10, 11, 12], Jupiter: [5, 6, 9, 11], Venus: [6, 7, 12],
    Saturn: [1, 2, 4, 7, 8, 9, 10, 11], Lagna: [3, 4, 6, 10, 11, 12],
  },
  Moon: {
    Sun: [3, 6, 7, 8, 10, 11], Moon: [1, 3, 6, 7, 10, 11], Mars: [2, 3, 5, 6, 9, 10, 11],
    Mercury: [1, 3, 4, 5, 7, 8, 10, 11], Jupiter: [1, 4, 7, 8, 10, 11, 12], Venus: [3, 4, 5, 7, 9, 10, 11],
    Saturn: [3, 5, 6, 11], Lagna: [3, 6, 10, 11],
  },
  Mars: {
    Sun: [3, 5, 6, 10, 11], Moon: [3, 6, 11], Mars: [1, 2, 4, 7, 8, 10, 11],
    Mercury: [3, 5, 6, 11], Jupiter: [6, 10, 11, 12], Venus: [6, 8, 11, 12],
    Saturn: [1, 4, 7, 8, 9, 10, 11], Lagna: [1, 3, 6, 10, 11],
  },
  Mercury: {
    Sun: [5, 6, 9, 11, 12], Moon: [2, 4, 6, 8, 10, 11], Mars: [1, 2, 4, 7, 8, 9, 10, 11],
    Mercury: [1, 3, 5, 6, 9, 10, 11, 12], Jupiter: [6, 8, 11, 12], Venus: [1, 2, 3, 4, 5, 8, 9, 11],
    Saturn: [1, 2, 4, 7, 8, 9, 10, 11], Lagna: [1, 2, 4, 6, 8, 10, 11],
  },
  Jupiter: {
    Sun: [1, 2, 3, 4, 7, 8, 9, 10, 11], Moon: [2, 5, 7, 9, 11], Mars: [1, 2, 4, 7, 8, 10, 11],
    Mercury: [1, 2, 4, 5, 6, 9, 10, 11], Jupiter: [1, 2, 3, 4, 7, 8, 10, 11], Venus: [2, 5, 6, 9, 10, 11],
    Saturn: [3, 5, 6, 12], Lagna: [1, 2, 4, 5, 6, 7, 9, 10, 11],
  },
  Venus: {
    Sun: [8, 11, 12], Moon: [1, 2, 3, 4, 5, 8, 9, 11, 12], Mars: [3, 5, 6, 9, 11, 12],
    Mercury: [3, 5, 6, 9, 11], Jupiter: [5, 8, 9, 10, 11], Venus: [1, 2, 3, 4, 5, 8, 9, 10, 11],
    Saturn: [3, 4, 5, 8, 9, 10, 11], Lagna: [1, 2, 3, 4, 5, 8, 9, 11],
  },
  Saturn: {
    Sun: [1, 2, 4, 7, 8, 10, 11], Moon: [3, 6, 11], Mars: [3, 5, 6, 10, 11, 12],
    Mercury: [6, 8, 9, 10, 11, 12], Jupiter: [5, 6, 11, 12], Venus: [6, 11, 12],
    Saturn: [3, 5, 6, 11], Lagna: [1, 3, 4, 6, 10, 11],
  },
};

export const BAV_TOTALS: Record<string, number> = {
  Sun: 48, Moon: 49, Mars: 39, Mercury: 54, Jupiter: 56, Venus: 52, Saturn: 39,
};
export const SAV_TOTAL = 337;

export interface Ashtakavarga {
  /** bav[planet][signIndex], Aries = 0. */
  bav: Record<string, number[]>;
  /** sav[signIndex]: all seven planets' bindus in that sign. */
  sav: number[];
}

/** From sign indexes (Aries = 0) for the seven planets and the lagna. */
export function ashtakavargaFromSigns(signs: Record<Contributor, number>): Ashtakavarga {
  const bav: Record<string, number[]> = {};
  const sav = Array(12).fill(0);
  for (const p of PLANETS) {
    const row = Array(12).fill(0);
    for (const c of CONTRIBUTORS) for (const h of BAV[p][c]) row[(signs[c] + h - 1) % 12]++;
    bav[p] = row;
    row.forEach((n, i) => (sav[i] += n));
  }
  return { bav, sav };
}

/** From a chart-contract natal chart. Null unless the lagna and the Moon are known (exact time). */
export function ashtakavargaOf(natal: {
  lagna?: { sign: string } | null;
  planets?: Record<string, { sign: string } | null | undefined>;
}): Ashtakavarga | null {
  if (!natal.lagna) return null;
  const idx = (s: string) => SIGNS.indexOf(s as (typeof SIGNS)[number]);
  const signs = { Lagna: idx(natal.lagna.sign) } as Record<Contributor, number>;
  for (const p of PLANETS) {
    const pl = natal.planets?.[p];
    if (!pl) return null;
    signs[p] = idx(pl.sign);
  }
  if (Object.values(signs).some((i) => i < 0)) return null;
  return ashtakavargaFromSigns(signs);
}
