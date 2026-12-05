// DailyContext (chart contract v1): one per person per local day, for their CURRENT city.
// Mirrors tools/api-eval/make_mocks.py so the engine's output can be diffed against the mocks.

import * as A from "astronomy-engine";
import { CHALDEAN, DASHA_LORDS, NAK, NAKSHATRAS, PLANETS, SIGNS, WEEKDAY_LORD } from "./constants.ts";
import { describe, isRetro, siderealLon } from "./astro.ts";
import { localToUtc, zoneOffsetMinutes } from "./time.ts";
import { currentDasha } from "./natal.ts";

export interface City { name: string; lat: number; lon: number; tz: string }

const TARA = ["Janma", "Sampat", "Vipat", "Kshema", "Pratyari", "Sadhaka", "Vadha", "Mitra", "Parama Mitra"];
const CHOG_NAMES = ["Udveg", "Char", "Labh", "Amrit", "Kaal", "Shubh", "Rog"];
const CHOG_QUALITY: Record<string, "good" | "neutral" | "bad"> = {
  Amrit: "good", Shubh: "good", Labh: "good", Char: "neutral", Udveg: "bad", Kaal: "bad", Rog: "bad",
};
// Keyed by Monday = 0 weekday.
const CHOG_DAY_START = [3, 6, 2, 5, 1, 4, 0];
const RAHU_SEG = [2, 7, 5, 6, 4, 3, 8]; // 1-based eighth of daytime
const YAMA_SEG = [4, 3, 2, 1, 7, 6, 5];
const GULIKA_SEG = [6, 5, 4, 3, 2, 1, 7];
const TITHIS = [
  ...["Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami", "Shashthi", "Saptami", "Ashtami", "Navami",
    "Dashami", "Ekadashi", "Dwadashi", "Trayodashi", "Chaturdashi"].map((n) => "Shukla " + n),
  "Purnima",
  ...["Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami", "Shashthi", "Saptami", "Ashtami", "Navami",
    "Dashami", "Ekadashi", "Dwadashi", "Trayodashi", "Chaturdashi"].map((n) => "Krishna " + n),
  "Amavasya",
];
const YOGAS = ["Vishkambha", "Priti", "Ayushman", "Saubhagya", "Shobhana", "Atiganda", "Sukarma", "Dhriti", "Shula",
  "Ganda", "Vriddhi", "Dhruva", "Vyaghata", "Harshana", "Vajra", "Siddhi", "Vyatipata", "Variyan", "Parigha",
  "Shiva", "Siddha", "Sadhya", "Shubha", "Shukla", "Brahma", "Indra", "Vaidhriti"];
const MOVABLE_KARANAS = ["Bava", "Balava", "Kaulava", "Taitila", "Garaja", "Vanija", "Vishti"];

/** ISO timestamp in the city's own zone, to the second, e.g. 2026-12-02T06:27:24+05:30. */
export function isoLocal(d: Date, tz: string): string {
  const off = zoneOffsetMinutes(tz, d);
  const t = new Date(Math.round(d.getTime() / 1000) * 1000 + off * 60000).toISOString().slice(0, 19);
  const sign = off < 0 ? "-" : "+";
  const a = Math.round(Math.abs(off));
  return `${t}${sign}${String(Math.floor(a / 60)).padStart(2, "0")}:${String(a % 60).padStart(2, "0")}`;
}

/** Sunrise or sunset: centre of the disc with standard refraction (the Hindu convention used by
 *  the baseline), i.e. the Sun's geometric centre at -34 arcminutes. */
function sunEvent(city: City, from: Date, dir: 1 | -1): Date | null {
  const obs = new A.Observer(city.lat, city.lon, 0);
  const r = A.SearchAltitude(A.Body.Sun, obs, dir, A.MakeTime(from), 1, -34 / 60);
  return r ? r.date : null;
}

function split(a: Date, b: Date, n: number): [Date, Date][] {
  const step = (b.getTime() - a.getTime()) / n;
  return Array.from({ length: n }, (_, i) => [new Date(a.getTime() + i * step), new Date(a.getTime() + (i + 1) * step)]);
}

/** First moment after `from` (within `hours`) when fn changes value, to about a second. */
function nextChange(fn: (d: Date) => number, from: Date, hours = 28.8): Date | null {
  const base = fn(from);
  const step = 15 * 60e3;
  for (let t = from.getTime(); t < from.getTime() + hours * 3600e3; t += step) {
    if (fn(new Date(t + step)) !== base) {
      let lo = t, hi = t + step;
      while (hi - lo > 500) {
        const m = (lo + hi) / 2;
        if (fn(new Date(m)) === base) lo = m; else hi = m;
      }
      return new Date(hi);
    }
  }
  return null;
}

function panchangAt(d: Date) {
  const sun = siderealLon("Sun", d), moon = siderealLon("Moon", d);
  const diff = (moon - sun + 360) % 360;
  const t = Math.floor(diff / 12);
  const y = Math.floor(((sun + moon) % 360) / NAK);
  const k = Math.floor(diff / 6);
  const karana = k === 0 ? "Kimstughna" : k >= 57 ? ["Shakuni", "Chatushpada", "Naga"][k - 57] : MOVABLE_KARANAS[(k - 1) % 7];
  return { tithi: TITHIS[t], tithi_index: t + 1, paksha: t < 15 ? "Shukla" : "Krishna", yoga: YOGAS[y], karana };
}

const moonNak = (d: Date) => Math.floor(siderealLon("Moon", d) / NAK);
const moonSign = (d: Date) => Math.floor(siderealLon("Moon", d) / 30);

// deno-lint-ignore no-explicit-any
export function buildDaily(natal: any, date: string, city: City) {
  const midnight = localToUtc({ date, time: "00:00", tz: city.tz, lat: city.lat, lon: city.lon, useOverrides: false }).utc;
  const [y, m, d] = date.split("-").map(Number);
  const wd = (new Date(Date.UTC(y, m - 1, d)).getUTCDay() + 6) % 7; // Monday = 0
  const iso = (x: Date) => isoLocal(x, city.tz);

  const rise = sunEvent(city, midnight, 1);
  const set = rise ? sunEvent(city, rise, -1) : null;
  const nextRise = set ? sunEvent(city, set, 1) : null;
  // Panchang and Moon facts at sunrise (or local noon in polar day or night).
  const ref = rise ?? new Date(midnight.getTime() + 12 * 3600e3);
  const pan = panchangAt(ref);
  const nakNow = moonNak(ref);
  const nakEnd = nextChange(moonNak, ref);
  const signChange = nextChange(moonSign, ref);

  let windows: Record<string, unknown> = {
    rahu_kaal: {}, yamaganda: {}, gulika: {}, abhijit: {}, hora: [], choghadiya: [],
  };
  if (rise && set && nextRise) {
    const eighths = split(rise, set, 8);
    const seg = (n: number) => ({ start: iso(eighths[n - 1][0]), end: iso(eighths[n - 1][1]) });
    const mu = (set.getTime() - rise.getTime()) / 15;
    const h0 = CHALDEAN.indexOf(WEEKDAY_LORD[wd]);
    const hora = [
      ...split(rise, set, 12).map(([a, b], i) => ({ start: iso(a), end: iso(b), lord: CHALDEAN[(h0 + i) % 7], part: "day" })),
      ...split(set, nextRise, 12).map(([a, b], i) => ({ start: iso(a), end: iso(b), lord: CHALDEAN[(h0 + 12 + i) % 7], part: "night" })),
    ];
    const c0 = CHOG_DAY_START[wd];
    const n0 = (c0 + 5) % 7;
    const chog = [
      ...split(rise, set, 8).map(([a, b], i) => {
        const name = CHOG_NAMES[(c0 + i) % 7];
        return { start: iso(a), end: iso(b), name, quality: CHOG_QUALITY[name], part: "day" };
      }),
      ...split(set, nextRise, 8).map(([a, b], i) => {
        const name = CHOG_NAMES[(((n0 - 2 * i) % 7) + 7) % 7];
        return { start: iso(a), end: iso(b), name, quality: CHOG_QUALITY[name], part: "night" };
      }),
    ];
    windows = {
      rahu_kaal: seg(RAHU_SEG[wd]), yamaganda: seg(YAMA_SEG[wd]), gulika: seg(GULIKA_SEG[wd]),
      abhijit: { start: iso(new Date(rise.getTime() + 7 * mu)), end: iso(new Date(rise.getTime() + 8 * mu)) },
      hora, choghadiya: chog,
    };
  }

  const transits: Record<string, unknown> = {};
  for (const p of [...PLANETS, "Rahu", "Ketu"]) {
    const { sign, lon, nakshatra } = describe(siderealLon(p, ref));
    transits[p] = { sign, lon, nakshatra, retro: isRetro(p, ref) };
  }

  let personal = null;
  const natalMoon = natal.moon;
  if (natalMoon) {
    const tMoon = siderealLon("Moon", ref);
    const nNak = NAKSHATRAS.indexOf(natalMoon.nakshatra);
    const taraI = (((nakNow - nNak) % 27) + 27) % 27 % 9;
    personal = {
      tara: { index: taraI + 1, name: TARA[taraI] },
      moon_house_from_natal_moon: ((Math.floor(tMoon / 30) - SIGNS.indexOf(natalMoon.sign) + 12) % 12) + 1,
    };
  }

  return {
    contract: "chart-contract/v1",
    user_id: natal.user_id,
    date,
    city,
    sun: rise && set
      ? { sunrise: iso(rise), sunset: iso(set), next_sunrise: nextRise ? iso(nextRise) : null }
      : { sunrise: null, sunset: null, next_sunrise: null },
    panchang: {
      vara: WEEKDAY_LORD[wd], ...pan,
      moon_nakshatra: NAKSHATRAS[nakNow], moon_nakshatra_lord: DASHA_LORDS[nakNow % 9],
      moon_nakshatra_ends: nakEnd ? iso(nakEnd) : null,
      moon_sign: SIGNS[moonSign(ref)],
      moon_sign_changes_at: signChange && (!nextRise || signChange < nextRise) ? iso(signChange) : null,
    },
    windows,
    transits,
    current_dasha: natal.dasha ? currentDasha(natal.dasha, date) : null,
    personal,
  };
}
