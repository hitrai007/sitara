// Ashtakoota (guna milan): the classical eight-part match of two people's birth Moons, out of 36.
//
// Status (7 Dec 2026): computed and tested, NOT wired into any reading. It exists so the paid
// "How you two really are together" reading (phase 2) can use it later. Product rules for when it is
// used: never show "doshas" (Nadi dosha, Bhakoot dosha and the like), never show a pass/fail verdict,
// never label the relationship. See docs/ENGINE.md, "Reusable layers".
//
// Inputs are only the two sidereal (Lahiri) Moon longitudes. Varna, Vashya, Graha Maitri and Bhakoot
// need just the Moon SIGN; Tara, Yoni, Gana and Nadi need the Moon NAKSHATRA, which is unknown when
// a birth time is unknown and the Moon changed nakshatra that day. Pass null for those and the
// result leaves them out (and says so), rather than guessing.
//
// Classical roles: the texts score "boy" and "girl" (here `first` and `second`), and Varna, Vashya,
// Tara and Gana are not symmetric. Sitara never asks anyone's gender or relationship, so
// `gunaMilanBothWays` averages the two orders; use that in product code.
//
// Sources: Brihat Parashara Hora Shastra and Muhurta Chintamani via the common tables used by
// Jagannatha Hora and Drik Panchang. Vashya point tables vary between sources; ours is the widely
// used one below. Totals: 1+2+3+4+5+6+7+8 = 36.

import { SIGN_LORDS, NAK } from "./constants.ts";
import { FRIENDS, ENEMIES } from "./rules.ts";

const norm = (x: number) => ((x % 360) + 360) % 360;

// --- Varna (1 point): by Moon sign. 3 = Brahmin, 2 = Kshatriya, 1 = Vaishya, 0 = Shudra.
const VARNA = [2, 1, 0, 3, 2, 1, 0, 3, 2, 1, 0, 3]; // Aries..Pisces (fire 2, earth 1, air 0, water 3)

// --- Vashya (2 points): by Moon sign, with Sagittarius and Capricorn split at 15 degrees.
export type VashyaGroup = "quadruped" | "human" | "water" | "wild" | "insect";
export function vashyaOf(moonLon: number): VashyaGroup {
  const L = norm(moonLon), s = Math.floor(L / 30), firstHalf = L % 30 < 15;
  switch (s) {
    case 0: case 1: return "quadruped"; // Aries, Taurus
    case 2: case 5: case 6: case 10: return "human"; // Gemini, Virgo, Libra, Aquarius
    case 3: case 11: return "water"; // Cancer, Pisces
    case 4: return "wild"; // Leo
    case 7: return "insect"; // Scorpio
    case 8: return firstHalf ? "human" : "quadruped"; // Sagittarius
    default: return firstHalf ? "quadruped" : "water"; // Capricorn
  }
}
const VASHYA_ORDER: VashyaGroup[] = ["quadruped", "human", "water", "wild", "insect"];
/** Rows = first person's group, columns = second's. */
const VASHYA_POINTS = [
  [2, 1, 1, 0.5, 1],
  [1, 2, 0.5, 0, 1],
  [1, 0.5, 2, 1, 1],
  [0.5, 0, 1, 2, 0],
  [1, 1, 1, 0, 2],
];

// --- Yoni (4 points): each nakshatra's animal; the matrix is symmetric.
export const YONI_ANIMALS = [
  "Horse", "Elephant", "Sheep", "Serpent", "Dog", "Cat", "Rat",
  "Cow", "Buffalo", "Tiger", "Deer", "Monkey", "Mongoose", "Lion",
] as const;
/** Animal index for each nakshatra, Ashwini first. */
export const NAK_YONI = [0, 1, 2, 3, 3, 4, 5, 2, 5, 6, 6, 7, 8, 9, 8, 9, 10, 10, 4, 11, 12, 11, 13, 0, 13, 7, 1];
export const YONI_POINTS = [
  [4, 2, 2, 3, 2, 2, 2, 1, 0, 1, 3, 3, 2, 1],
  [2, 4, 3, 3, 2, 2, 2, 2, 3, 1, 2, 3, 2, 0],
  [2, 3, 4, 2, 1, 2, 1, 3, 3, 1, 2, 0, 3, 1],
  [3, 3, 2, 4, 2, 1, 1, 1, 1, 2, 2, 2, 0, 2],
  [2, 2, 1, 2, 4, 2, 1, 2, 2, 1, 0, 2, 1, 1],
  [2, 2, 2, 1, 2, 4, 0, 2, 2, 1, 3, 3, 2, 1],
  [2, 2, 1, 1, 1, 0, 4, 2, 2, 2, 2, 2, 1, 2],
  [1, 2, 3, 1, 2, 2, 2, 4, 3, 0, 3, 2, 2, 1],
  [0, 3, 3, 1, 2, 2, 2, 3, 4, 1, 2, 2, 2, 1],
  [1, 1, 1, 2, 1, 1, 2, 0, 1, 4, 1, 1, 2, 1],
  [3, 2, 2, 2, 0, 3, 2, 3, 2, 1, 4, 2, 2, 1],
  [3, 3, 0, 2, 2, 3, 2, 2, 2, 1, 2, 4, 3, 2],
  [2, 2, 3, 0, 1, 2, 1, 2, 2, 2, 2, 3, 4, 2],
  [1, 0, 1, 2, 1, 1, 2, 1, 1, 1, 1, 2, 2, 4],
];

// --- Gana (6 points): 0 = Deva, 1 = Manushya, 2 = Rakshasa, Ashwini first.
export const NAK_GANA = [0, 1, 2, 1, 0, 1, 0, 0, 2, 2, 1, 1, 0, 2, 0, 2, 0, 2, 2, 1, 1, 0, 2, 2, 1, 1, 0];
/** Rows = first person's gana, columns = second's. */
const GANA_POINTS = [
  [6, 6, 1],
  [5, 6, 0],
  [1, 0, 6],
];

// --- Nadi (8 points): 0 = Adi, 1 = Madhya, 2 = Antya. The pattern repeats every 6 nakshatras.
export const NAK_NADI = Array.from({ length: 27 }, (_, i) => [0, 1, 2, 2, 1, 0][i % 6]);

export interface GunaPart { name: string; points: number | null; max: number }
export interface GunaResult {
  total: number;
  /** 36, or less when the nakshatra-based parts could not be scored. */
  max: number;
  parts: GunaPart[];
  /** True when one or both Moon nakshatras were unknown, so Tara, Yoni, Gana and Nadi are left out. */
  partial: boolean;
}

function maitriPoints(a: string, b: string): number {
  if (a === b) return 5;
  const rel = (x: string, y: string) => (FRIENDS[x].includes(y) ? "F" : ENEMIES[x].includes(y) ? "E" : "N");
  const pair = [rel(a, b), rel(b, a)].sort().join("");
  return ({ FF: 5, FN: 4, NN: 3, EF: 1, EN: 0.5, EE: 0 } as Record<string, number>)[pair];
}

function taraPoints(fromNak: number, toNak: number): number {
  const count = ((toNak - fromNak + 27) % 27) + 1;
  return [3, 5, 7].includes(count % 9) ? 0 : 1.5;
}

/** Classical order: `first` is the texts' "boy", `second` the "girl". A nakshatra flag of false means
 *  that person's Moon nakshatra is uncertain (unknown birth time). */
export function gunaMilan(
  first: { moonLon: number; nakKnown?: boolean },
  second: { moonLon: number; nakKnown?: boolean },
): GunaResult {
  const a = norm(first.moonLon), b = norm(second.moonLon);
  const sa = Math.floor(a / 30), sb = Math.floor(b / 30);
  const na = Math.floor(a / NAK), nb = Math.floor(b / NAK);
  const nakOk = first.nakKnown !== false && second.nakKnown !== false;

  const varna = VARNA[sa] >= VARNA[sb] ? 1 : 0;
  const vashya = VASHYA_POINTS[VASHYA_ORDER.indexOf(vashyaOf(a))][VASHYA_ORDER.indexOf(vashyaOf(b))];
  const tara = nakOk ? taraPoints(nb, na) + taraPoints(na, nb) : null;
  const yoni = nakOk ? YONI_POINTS[NAK_YONI[na]][NAK_YONI[nb]] : null;
  const maitri = maitriPoints(SIGN_LORDS[sa], SIGN_LORDS[sb]);
  const gana = nakOk ? GANA_POINTS[NAK_GANA[na]][NAK_GANA[nb]] : null;
  // Bhakoot: sign distance. 2/12, 5/9 and 6/8 score 0; 1/7, 3/11 and 4/10 score 7.
  const d = ((sa - sb + 12) % 12) + 1;
  const bhakoot = [2, 12, 5, 9, 6, 8].includes(d) ? 0 : 7;
  const nadi = nakOk ? (NAK_NADI[na] === NAK_NADI[nb] ? 0 : 8) : null;

  const parts: GunaPart[] = [
    { name: "Varna", points: varna, max: 1 },
    { name: "Vashya", points: vashya, max: 2 },
    { name: "Tara", points: tara, max: 3 },
    { name: "Yoni", points: yoni, max: 4 },
    { name: "Graha Maitri", points: maitri, max: 5 },
    { name: "Gana", points: gana, max: 6 },
    { name: "Bhakoot", points: bhakoot, max: 7 },
    { name: "Nadi", points: nadi, max: 8 },
  ];
  const scored = parts.filter((p) => p.points !== null);
  return {
    total: scored.reduce((s, p) => s + (p.points as number), 0),
    max: scored.reduce((s, p) => s + p.max, 0),
    parts,
    partial: !nakOk,
  };
}

/** The same match with no roles: the average of both orders. Use this in product code. */
export function gunaMilanBothWays(
  x: { moonLon: number; nakKnown?: boolean },
  y: { moonLon: number; nakKnown?: boolean },
): GunaResult {
  const p = gunaMilan(x, y), q = gunaMilan(y, x);
  return {
    total: (p.total + q.total) / 2,
    max: p.max,
    partial: p.partial,
    parts: p.parts.map((part, i) => ({
      ...part,
      points: part.points === null ? null : (part.points + (q.parts[i].points as number)) / 2,
    })),
  };
}
