// NatalChart (chart contract v1) from birth details. Computed once at signup, again on Edit.

import { DASHA_LORDS, DASHA_YEARS, DASHA_YEAR_DAYS, ENGINE_INFO, NAK, PLANETS, SIGNS } from "./constants.ts";
import { describe, isRetro, norm, siderealLagna, siderealLon, signOf, tropicalSunSign } from "./astro.ts";
import { formatOffset, localToUtc, type TzFlag } from "./time.ts";

export type TimePrecision = "exact" | "range" | "unknown";

export interface BirthInput {
  user_id: string;
  date: string; // YYYY-MM-DD
  /** HH:MM for exact. Ignored otherwise. */
  time?: string | null;
  time_precision: TimePrecision;
  /** For "range": local clock bounds, e.g. {from: "06:00", to: "12:00"}. The D43 answer
   *  ("closer to morning or night") arrives as a range too: 00:00-11:59 or 12:00-23:59. */
  range?: { from: string; to: string } | null;
  place: { name: string; lat: number; lon: number; tz: string };
  fold?: 0 | 1;
  offset_override?: string | null;
  use_overrides?: boolean;
}

const DAY = 86400e3;
const isoDate = (d: Date) => d.toISOString().slice(0, 10);

export function vimshottari(moonLon: number, birthUtc: Date) {
  const n = Math.floor(norm(moonLon) / NAK);
  const lordI = n % 9;
  const fracLeft = 1 - (norm(moonLon) % NAK) / NAK;
  const first = DASHA_LORDS[lordI];
  let t = birthUtc.getTime() - DASHA_YEARS[first] * DASHA_YEAR_DAYS * (1 - fracLeft) * DAY;
  const maha = [];
  for (let k = 0; k < 9; k++) {
    const L = DASHA_LORDS[(lordI + k) % 9];
    const len = DASHA_YEARS[L] * DASHA_YEAR_DAYS * DAY;
    const antar = [];
    let ta = t;
    for (let j = 0; j < 9; j++) {
      const AL = DASHA_LORDS[(lordI + k + j) % 9];
      const alen = (len * DASHA_YEARS[AL]) / 120;
      antar.push({ lord: AL, start: isoDate(new Date(ta)), end: isoDate(new Date(ta + alen)) });
      ta += alen;
    }
    maha.push({ lord: L, start: isoDate(new Date(t)), end: isoDate(new Date(t + len)), antar });
    t += len;
  }
  return {
    system: "vimshottari",
    balance_at_birth_years: Math.round(DASHA_YEARS[first] * fracLeft * 1e4) / 1e4,
    maha,
  };
}

/** Current maha and antar lords on a date, or null if outside the table. */
export function currentDasha(dasha: ReturnType<typeof vimshottari>, onDate: string) {
  for (const m of dasha.maha) {
    if (m.start <= onDate && onDate < m.end) {
      const a = m.antar.find((x) => x.start <= onDate && onDate < x.end);
      return { maha: m.lord, maha_ends: m.end, antar: a?.lord ?? null, antar_ends: a?.end ?? null };
    }
  }
  return null;
}

export function buildNatal(b: BirthInput, computedAt = new Date()) {
  const { lat, lon, tz } = b.place;
  const toUtc = (time: string) =>
    localToUtc({
      date: b.date, time, tz, lat, lon, fold: b.fold,
      offsetOverride: b.offset_override ?? undefined, useOverrides: b.use_overrides,
    });

  const flags: TzFlag[] = [];
  let ref; // the moment used for planets
  let lagnaLon: number | null = null;
  let moonKnown = true;

  if (b.time_precision === "exact" && b.time) {
    ref = toUtc(b.time);
    lagnaLon = siderealLagna(ref.utc, lat, lon);
  } else if (b.time_precision === "range" && b.range) {
    const a = toUtc(b.range.from), z = toUtc(b.range.to);
    ref = { ...a, utc: new Date((a.utc.getTime() + z.utc.getTime()) / 2) };
    flags.push("time_range_midpoint_used");
    const la = siderealLagna(a.utc, lat, lon), lz = siderealLagna(z.utc, lat, lon);
    // Keep the lagna only if the whole range agrees on its sign (rare for ranges over ~2 hours).
    if (signOf(la) === signOf(lz) && norm(lz - la) < 30) lagnaLon = norm(la + norm(lz - la) / 2);
    const ma = siderealLon("Moon", a.utc), mz = siderealLon("Moon", z.utc);
    moonKnown = Math.floor(ma / NAK) === Math.floor(mz / NAK);
  } else {
    ref = toUtc("12:00");
    flags.push("time_unknown_noon_used");
    moonKnown = false;
  }
  flags.push(...ref.flags.filter((f) => !flags.includes(f)));

  // Moon sign across the possible window (whole local day if unknown, the range if a range).
  let moonSignOptions: string[] | null = null;
  if (b.time_precision !== "exact") {
    const from = b.time_precision === "range" && b.range ? toUtc(b.range.from).utc : toUtc("00:00").utc;
    const to = b.time_precision === "range" && b.range ? toUtc(b.range.to).utc : toUtc("23:59:59").utc;
    const s0 = signOf(siderealLon("Moon", from)), s1 = signOf(siderealLon("Moon", to));
    moonSignOptions = s0 === s1 ? [s0] : [s0, s1];
  }

  const planets: Record<string, unknown> = {};
  const lagnaSignIdx = lagnaLon === null ? null : Math.floor(lagnaLon / 30);
  for (const p of [...PLANETS, "Rahu", "Ketu"]) {
    const L = siderealLon(p, ref.utc);
    const d: Record<string, unknown> = { ...describe(L), retro: isRetro(p, ref.utc) };
    if (lagnaSignIdx !== null) d.house = ((Math.floor(L / 30) - lagnaSignIdx + 12) % 12) + 1;
    planets[p] = d;
  }
  const moonLon = siderealLon("Moon", ref.utc);
  if (!moonKnown) planets.Moon = null;

  return {
    contract: "chart-contract/v1",
    user_id: b.user_id,
    computed_at: computedAt.toISOString(),
    engine: { ...ENGINE_INFO },
    birth: {
      date: b.date,
      time: b.time_precision === "exact" ? b.time ?? null : null,
      time_precision: b.time_precision,
      range: b.time_precision === "range" ? b.range ?? null : null,
      place: b.place,
      utc: b.time_precision === "exact" ? ref.utc.toISOString() : null,
      utc_offset_used: formatOffset(ref.offsetMinutes),
      tz_flags: flags,
    },
    sun_sign_tropical: tropicalSunSign(ref.utc),
    // For unknown or wide-range times this is the midpoint Moon: the sign is a best guess and
    // moon_sign_options says whether it is certain.
    moon: describe(moonLon),
    moon_sign_options: moonSignOptions,
    lagna: lagnaLon === null ? null : { sign: SIGNS[Math.floor(lagnaLon / 30)], lon: Math.round(lagnaLon * 1e5) / 1e5 },
    planets,
    // Dasha needs the Moon to within a few minutes of arc. Unreliable unless the time is exact or
    // the range keeps the Moon in one nakshatra; the rules layer ignores it when reliable is false.
    dasha: { ...vimshottari(moonLon, ref.utc), reliable: b.time_precision === "exact" || moonKnown },
  };
}
