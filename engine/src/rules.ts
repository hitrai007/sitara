// Rules v1: turns a NatalChart and a DailyContext into a DayBrief, the facts and decisions a reading
// is written from. No English here: the words come from reading.ts (template) or the writer (step 4).
//
// Port of the scoring in tools/make_readings.py, so the engine reproduces the approved mock readings
// exactly (test/reading.test.ts). Scores are the rules layer doc's starting guesses
// (https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb), to be tuned by the backtest and real use.
// See docs/ENGINE.md section 11 for the reasoning behind every number.

import { createHash } from "node:crypto";
import { SIGNS, SIGN_LORDS } from "./constants.ts";
import { isoLocal } from "./daily.ts";
import { GOOD_DAY_SKIP, HOLD_BACK_SKIP, THEME_OFF, HOUR_LINES, type Line, lineText, lineWhen, SMALL_THINGS } from "./content.ts";
import { type Dignity, type Personal, personalFactors } from "./personal.ts";

/** Tara (count from birth nakshatra to today's, mod 9) to a score. 7 (low energy) is the worst. */
export const TARA_SCORE: Record<number, number> = { 1: -1, 2: 2, 3: -2, 4: 1, 5: -2, 6: 2, 7: -3, 8: 1, 9: 2 };
/** Today's Moon house counted from the birth Moon sign (chandra) to a score. 11th best, 8th worst. */
export const CHANDRA_SCORE: Record<number, number> = {
  1: 1, 2: -1, 3: 2, 4: -1, 5: -1, 6: 2, 7: 1, 8: -3, 9: -1, 10: 2, 11: 3, 12: -2,
};

/** Areas of life. "love" is shown as People; "health" and "mind" are merged into "feel" on screen. */
export const AREAS = ["mind", "health", "work", "money", "love"] as const; // order breaks ties, keep it
export type Area = typeof AREAS[number];
export type ShownArea = "work" | "money" | "love" | "feel";

/** House the transit Moon falls in (from lagna, else from the birth Moon) to the area it lights up. */
export const TOPIC_AREA: Record<number, Area> = {
  1: "health", 2: "money", 3: "work", 4: "love", 5: "love", 6: "work",
  7: "love", 8: "health", 9: "mind", 10: "work", 11: "money", 12: "money",
};
/** How strongly each area follows the overall day score. */
const COUPLING: Record<Area, number> = { mind: 1.0, health: 0.8, work: 0.7, money: 0.7, love: 0.7 };
/** Planets that naturally signify each area (karakas). */
export const KARAKA: Record<Area, string[]> = {
  work: ["Sun", "Saturn", "Mercury"], money: ["Mercury", "Jupiter", "Venus"], love: ["Venus", "Moon"],
  health: ["Sun", "Mars"], mind: ["Moon", "Jupiter"],
};
/** Classical planetary friendships (naisargika maitri). */
export const FRIENDS: Record<string, string[]> = {
  Sun: ["Moon", "Mars", "Jupiter"], Moon: ["Sun", "Mercury"], Mars: ["Sun", "Moon", "Jupiter"],
  Mercury: ["Sun", "Venus"], Jupiter: ["Sun", "Moon", "Mars"], Venus: ["Mercury", "Saturn"], Saturn: ["Mercury", "Venus"],
};
export const ENEMIES: Record<string, string[]> = {
  Sun: ["Venus", "Saturn"], Moon: [], Mars: ["Mercury"], Mercury: ["Moon"],
  Jupiter: ["Mercury", "Venus"], Venus: ["Sun", "Moon"], Saturn: ["Sun", "Moon", "Mars"],
};
/** Tithis traditionally poor for beginnings ("empty" tithis). */
const RIKTA = ["Chaturthi", "Navami", "Chaturdashi"];

/** Band cut-offs and the split-day jump. Tuned with scripts/backtest.ts; see docs/ENGINE.md section 11. */
/** Rules v2 (7 Dec 2026): the personal factors add small fractional terms, so days no longer sit
 *  exactly on the integer -2 that v1's cut-off was set against. Re-tuned with scripts/backtest.ts
 *  (300 people x 365 days): slower days 14.5% (v1: 14.0%), D80's "about 1 in 7". */
export const TUNING = { rough_at_or_below: -3.6, careful_below: -2.1, split_jump: 4, strong_from: 3, begin_from: 1 };
/** Rules v1 cut-offs, unchanged, so v1 still reproduces the approved mocks and the shadow score. */
export const TUNING_V1 = { rough_at_or_below: -3.5, careful_below: -2, split_jump: 4, strong_from: 3, begin_from: 1 };
export const tuningFor = (rules: RulesVersion = RULES_VERSION) => (rules === "v1" ? TUNING_V1 : TUNING);

/** Which rules a day is scored with. "v2" (7 Dec 2026) adds the personal factors in personal.ts: the
 *  hour tested against the Moon sign lord too, natal dignity, dasha, a fair tie-break, and transits
 *  from the birth Moon. "v1" is kept unchanged: it reproduces the approved mocks (test/reading.test.ts)
 *  and is scored in the shadow next to v2 so Yesterday check-ins can compare the two. */
export type RulesVersion = "v1" | "v2";
export const RULES_VERSION: RulesVersion = "v2";
/** Two horas whose scores are this close count as a tie (v2), broken by person and date. */
export const HOUR_TIE = 0.25;

export type Band = "rough" | "careful" | "steady" | "good" | "strong";
export function band(x: number, rules: RulesVersion = RULES_VERSION): Band {
  const t = tuningFor(rules);
  if (x <= t.rough_at_or_below) return "rough";
  if (x < t.careful_below) return "careful";
  if (x <= 1) return "steady";
  if (x < t.strong_from) return "good";
  return "strong";
}

const clip = (x: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, x));
const T = (s: string) => Date.parse(s);
const overlaps = (a0: number, a1: number, b0: number, b1: number) => a0 < b1 && b0 < a1;
const signLord = (sign: string) => SIGN_LORDS[SIGNS.indexOf(sign as typeof SIGNS[number])];

/** Deterministic choice from a list, same as the Python mocks (sha1 of the keys joined by "|"). */
export function pickIndex(n: number, ...keys: unknown[]): number {
  const h = createHash("sha1").update(keys.map(String).join("|")).digest("hex");
  return Number(BigInt("0x" + h) % BigInt(n));
}

export interface Segment { start: string; end: string; v: number; tara: number | null; house: number; hours: number }
interface Win { start: string; end: string }
export interface PartBrief { id: "morning" | "afternoon" | "evening"; start: string; end: string; band: Band; has_best: boolean; has_rk: boolean }
/** What the previous day's brief or reading said, for anti-repetition. */
export interface PrevDay {
  headline_area: string; hard: boolean; tone: string;
  /** "Good hour for" lines shown in the last 7 days, newest last, so none repeats within a week. */
  recent_suits?: string[];
}

export interface DayBrief {
  user_id: string; date: string; city: string;
  /** Rules the day was scored with. */
  rules: RulesVersion;
  known: boolean; natal_moon: string; lagna: string | null; ref_lord: string;
  /** v2: what the hour is scored against (pair.ts reuses it so the shared hour agrees). */
  hour_ctx?: HourCtx;
  /** v2: personal factors (transits from the birth Moon, dignities, dasha). */
  personal?: Personal;
  /** v2: which of the person's reference signs the good hour's planet is friendly to. */
  friendly_to?: ("moon" | "rising")[];
  /** v2: the current dasha (life chapter), exact birth times only; null otherwise. */
  chapter?: Personal["dasha"];
  /** v2: the dasha planet that was moved to the front of small_planets today, if any. */
  small_from_chapter?: string | null;
  /** "+05:30": the city's offset, used to build local clock times. */
  off: string;
  day_start: string; day_end: string;
  segs: Segment[]; v_day: number;
  tone: Band | "split"; split: boolean; before: Segment; after: Segment; hard: boolean;
  topic_house: number; topic_area: Area;
  scores: Record<Area, number>; shown: Record<ShownArea, number>;
  headline_area: Area; start_flag: "begin" | "maintain";
  best: { start: string; end: string; lord: string } | null;
  hour_start: string | null; hour_end: string | null;
  /** Hora lord is friendly to the person's reference lord, so the hour can be pointed at something. */
  friendly: boolean;
  /** What the hour is good for (reads after "a good hour for"), or null when the lord is not friendly. */
  suits: string | null;
  /** The good hour's use for the day's area (topic), already filtered by time and direction, or null. */
  theme_use?: string | null;
  /** The day's area points the good way (its row's score is above zero); false = hold-back. */
  theme_good?: boolean;
  /** The day before's headline as stored (set by buildReadings), so the writer never repeats it. */
  prev_headline?: string | null;
  part_of_day: "morning" | "afternoon" | "evening";
  rahu: Win | null; avoid: Win | null;
  night_event: string | null; next_sunrise: string;
  parts: PartBrief[];
  evening_band: Band; afternoon_band: Band;
  chapter_before_band: Band; chapter_after_band: Band; rest_band: Band;
  /** Planets for "one small thing", in the order to try them (smallthing.ts picks the item). */
  small_planets: string[];
  moon_house_first: number;
}

/** v2 hour context: the reference lords (lagna lord when the birth time is exact, and the birth Moon
 *  sign lord), the natal dignity of each planet, and the current dasha lords (exact times only). */
export interface HourCtx { refs: string[]; dignity: Record<string, Dignity>; dasha: string[] }

const isFriend = (ref: string, lord: string) => lord === ref || (FRIENDS[ref] ?? []).includes(lord);

/** Score of one hora for a person: the Moon segment's valence at that time, plus friendship of the
 *  hora lord with their reference lord, the headline area's karaka and a good choghadiya. Used for
 *  the good hour (scoreDay) and for the hour two people share (pair.ts). With `ctx` (rules v2) the
 *  friendship is tested against every reference lord (+/-0.5 each when there are two, +/-1 when
 *  one), and the hora lord's natal dignity (+/-0.5) and dasha (+0.5) count too. */
export function horaScore(
  segV: number, lord: string, refLord: string, headlineArea: Area,
  choghadiya: { start: string; end: string; quality: string }[], a: number, b: number, ctx?: HourCtx,
): number {
  let sc = segV;
  if (ctx) {
    const w = ctx.refs.length > 1 ? 0.5 : 1;
    for (const r of ctx.refs) {
      if (isFriend(r, lord)) sc += w;
      else if ((ENEMIES[r] ?? []).includes(lord)) sc -= w;
    }
    const d = ctx.dignity[lord];
    if (d === "exalted" || d === "own") sc += 0.5;
    if (d === "debilitated") sc -= 0.5;
    if (ctx.dasha.includes(lord)) sc += 0.5;
  } else {
    sc += FRIENDS[refLord]?.includes(lord) || lord === refLord ? 1 : 0;
    sc -= ENEMIES[refLord]?.includes(lord) ? 1 : 0;
  }
  sc += KARAKA[headlineArea].includes(lord) ? 0.5 : 0;
  if (choghadiya.some((c) => c.quality === "good" && overlaps(a, b, T(c.start), T(c.end)))) sc += 0.5;
  return sc;
}

// deno-lint-ignore no-explicit-any
export function scoreDay(natal: any, daily: any, prev: PrevDay | null = null, opts: { rules?: RulesVersion } = {}): DayBrief {
  const rules: RulesVersion = opts.rules ?? RULES_VERSION;
  const v2 = rules === "v2";
  const TU = tuningFor(rules);
  const bandR = (x: number) => band(x, rules);
  const uid: string = daily.user_id, date: string = daily.date;
  const pf: Personal | undefined = v2 ? personalFactors(natal, daily) : undefined;
  const known = natal.birth.time_precision === "exact";
  const natalMoon: string = natal.moon.sign;
  const lagna: string | null = natal.lagna ? natal.lagna.sign : null;
  const p = daily.panchang;
  const off: string = daily.sun.sunrise
    ? daily.sun.sunrise.slice(-6)
    : isoLocal(new Date(T(`${date}T12:00:00Z`)), daily.city.tz).slice(-6);
  const at = (hms: string) => `${date}T${hms}${off}`;
  const dayStart = at("06:00:00"), dayEnd = at("23:00:00");

  // 1. Segments of the waking day, cut where the Moon changes nakshatra (tara moves on) or sign
  //    (chandra house moves on). Each segment's valence = chandra score + tara score.
  const taraI: number | null = known && daily.personal ? daily.personal.tara.index : null;
  const house: number = daily.personal
    ? daily.personal.moon_house_from_natal_moon
    : ((SIGNS.indexOf(p.moon_sign as never) - SIGNS.indexOf(natalMoon as never) + 12) % 12) + 1;
  const cuts: { kind: string; s: string }[] = [];
  for (const [kind, key] of [["nak", "moon_nakshatra_ends"], ["sign", "moon_sign_changes_at"]]) {
    const v = p[key];
    if (v && T(dayStart) < T(v) && T(v) < T(dayEnd)) cuts.push({ kind, s: v });
  }
  cuts.sort((a, b) => T(a.s) - T(b.s));
  let segs: Segment[] = [];
  let sPrev = dayStart, ti = taraI, hs = house;
  for (const c of [...cuts, { kind: "end", s: dayEnd }]) {
    const v = CHANDRA_SCORE[hs] + (ti ? TARA_SCORE[ti] : 0);
    segs.push({ start: sPrev, end: c.s, v, tara: ti, house: hs, hours: (T(c.s) - T(sPrev)) / 3600e3 });
    if (c.kind === "nak" && ti) ti = (ti % 9) + 1;
    if (c.kind === "sign") hs = (hs % 12) + 1;
    sPrev = c.s;
  }
  // Unknown birth time: no tara and no split-day claims, one segment.
  if (!known) segs = [{ start: dayStart, end: dayEnd, v: CHANDRA_SCORE[house], tara: null, house, hours: 17 }];
  // v2: the transits from the birth Moon shift every segment alike. Jupiter and Saturn (slow) may
  // never on their own turn a steady segment into a slower one: "it's the sky, not you, and it passes"
  // must hold for people in a long Saturn stretch too.
  if (pf) {
    // One shift for the whole day, so the gaps between segments (split days) never change. A negative
    // Jupiter/Saturn term is limited so that no segment that was steady or better, and not the day as
    // a whole, drops below the "careful" line because of it.
    const base = segs.map((s) => ({ ...s, v: s.v + pf.fast }));
    const hrs = base.reduce((a, s) => a + s.hours, 0);
    const vBase = base.reduce((a, s) => a + s.v * s.hours, 0) / hrs;
    let slow = pf.slow;
    if (slow < 0 && vBase >= TU.careful_below) {
      const room = Math.max(TU.careful_below - vBase, ...base.filter((s) => s.v >= TU.careful_below).map((s) => TU.careful_below - s.v));
      slow = Math.max(slow, Math.min(0, room + 1e-9));
    }
    segs = base.map((s) => ({ ...s, v: s.v + slow }));
  }
  const totalH = segs.reduce((a, s) => a + s.hours, 0);
  const vDay = segs.reduce((a, s) => a + s.v * s.hours, 0) / totalH;

  // 2. Tone: a split day if neighbouring segments differ by 4 or more, else the band of the mean.
  let jumpI = 0, jumpD = -1;
  for (let i = 1; i < segs.length; i++) {
    const d = Math.abs(segs[i].v - segs[i - 1].v);
    if (d > jumpD) { jumpD = d; jumpI = i; }
  }
  let split = jumpI > 0 && Math.abs(segs[jumpI].v - segs[jumpI - 1].v) >= TU.split_jump;
  const [before, after] = split ? [segs[jumpI - 1], segs[jumpI]] : [segs[0], segs[segs.length - 1]];
  let tone: Band | "split" = split ? "split" : bandR(vDay);

  // 3. Areas: each follows the day score by its coupling, plus a nudge from the tara's meaning.
  const topicHouse = lagna ? ((SIGNS.indexOf(p.moon_sign as never) - SIGNS.indexOf(lagna as never) + 12) % 12) + 1 : house;
  const topicArea = TOPIC_AREA[topicHouse];
  const flavour: Record<Area, number> = { mind: 0, health: 0, work: 0, money: 0, love: 0 };
  if (taraI === 2) flavour.money += 1;
  if (taraI === 6) flavour.work += 1;
  if (taraI === 7) flavour.health -= 1;
  const scores = {} as Record<Area, number>;
  for (const a of AREAS) scores[a] = clip(clip(COUPLING[a] * vDay, -3, 3) + flavour[a] + (pf ? pf.area[a] : 0), -5, 5);
  // 4. Headline area: the topic plus whatever moved most, lightly avoiding yesterday's.
  const salience = {} as Record<Area, number>;
  for (const a of AREAS) salience[a] = 1.5 * (a === topicArea ? 1 : 0) + Math.abs(scores[a]);
  if (prev && prev.headline_area in salience) salience[prev.headline_area as Area] -= 1;
  let headlineArea: Area = AREAS[0];
  for (const a of AREAS) if (salience[a] > salience[headlineArea]) headlineArea = a;

  // 5. Good for beginnings? Needs a decent day and no empty tithi, new Moon or harsh yoga.
  const tithiName = p.tithi.split(" ").pop();
  const startFlag = vDay >= TU.begin_from && !RIKTA.includes(tithiName) && !p.tithi.includes("Amavasya") &&
      !["Vyatipata", "Vaidhriti"].includes(p.yoga) ? "begin" : "maintain";

  // 6. Best hour: a hora between 07:30 and 20:00 that avoids the three kaals, in the stronger part of
  //    a split day if possible, scored on segment valence, friendship with the reference lord (lagna
  //    lord, else Moon sign lord), karaka of the headline area and a good choghadiya.
  const w = daily.windows ?? {};
  const blocked: Win[] = ["rahu_kaal", "yamaganda", "gulika"].map((k) => w[k]).filter((x) => x && x.start);
  const refLord = signLord(lagna ?? natalMoon);
  const send = T(at("07:30:00")), latest = T(at("20:00:00"));
  const bestSegV = Math.max(...segs.map((s) => s.v));
  const segAt = (t: number, dflt: number) => segs.find((s) => T(s.start) <= t && t < T(s.end))?.v ?? dflt;
  const moonLord = signLord(natalMoon);
  const hourCtx: HourCtx | undefined = pf
    ? {
      refs: [...new Set([...(lagna && known ? [signLord(lagna)] : []), moonLord])],
      dignity: pf.dignity,
      dasha: pf.dasha ? [...new Set([pf.dasha.maha, pf.dasha.antar].filter((x): x is string => !!x))] : [],
    }
    : undefined;
  let best: { start: string; end: string; lord: string } | null = null;
  for (const strict of [true, false]) {
    if (best) break;
    const cands: { h: { start: string; end: string; lord: string }; sc: number }[] = [];
    for (const h of w.hora ?? []) {
      const a = T(h.start), b = T(h.end);
      if (a < send || b > latest) continue;
      if (blocked.some((x) => overlaps(a, b, T(x.start), T(x.end)))) continue;
      const segV = segAt(a, vDay);
      if (strict && split && segV < bestSegV) continue;
      const sc = horaScore(segV, h.lord, refLord, headlineArea, w.choghadiya ?? [], a, b, hourCtx);
      cands.push({ h: { start: h.start, end: h.end, lord: h.lord }, sc });
    }
    if (cands.length) {
      const top = Math.max(...cands.map((c) => c.sc));
      if (v2) {
        // A fair tie-break (v2): scores within HOUR_TIE of the best cannot be told apart by the
        // rules, so the person and date choose instead of always the earliest hour.
        const near = cands.filter((c) => c.sc >= top - HOUR_TIE);
        best = near[pickIndex(near.length, uid, date, "hour")].h;
      } else best = cands.find((c) => c.sc === top)!.h;
    }
    // The hour had to fall outside the stronger part, so do not tell a split-day story.
    if (best && !strict && split) { split = false; tone = bandR(vDay); }
  }
  const rk: Win | null = w.rahu_kaal?.start ? w.rahu_kaal : null;
  const friendlyTo: ("moon" | "rising")[] = [];
  if (best && hourCtx) {
    if (isFriend(moonLord, best.lord)) friendlyTo.push("moon");
    if (lagna && known && isFriend(signLord(lagna), best.lord)) friendlyTo.push("rising");
  }
  const friendly = hourCtx ? friendlyTo.length > 0 : !!best && isFriend(refLord, best.lord);
  // What the hour suits: the theme line unless it was shown in the last 7 days or does not fit the
  // time of the hour; else a general or life-situation line picked by person and date, skipping any
  // shown in the last 7 days. "day" lines need the hour to start before sunset, "evening" lines at
  // 16:00 or later.
  // Direction (17 Dec 2026, misread test): each shown area is good (score above zero) or hold-back
  // (zero or below). The day's area (topic) takes the direction of its own row, so the line under the
  // headline and the row can never point different ways. Hour uses that push a hold-back area forward
  // are skipped (HOLD_BACK_SKIP), so a go-easy money day never offers "choosing a gift".
  const feelV = scores.health < 0 && scores.mind < 0 ? Math.min(scores.health, scores.mind)
    : Math.abs(scores.health) >= Math.abs(scores.mind) ? scores.health : scores.mind;
  const rowOf = (a: Area): ShownArea => (a === "health" || a === "mind" ? "feel" : a);
  const rowV: Record<ShownArea, number> = { work: scores.work, money: scores.money, love: scores.love, feel: feelV };
  const themeGood = rowV[rowOf(topicArea)] > 0;
  const skip = new Set([
    ...(Object.keys(HOLD_BACK_SKIP) as ShownArea[]).filter((a) => rowV[a] <= 0).flatMap((a) => HOLD_BACK_SKIP[a]),
    ...(Object.keys(GOOD_DAY_SKIP) as ShownArea[]).filter((a) => rowV[a] > 0).flatMap((a) => GOOD_DAY_SKIP[a]),
  ]);
  const themeOff = new Set(THEME_OFF[topicArea]?.[themeGood ? "good" : "hold"] ?? []);
  let suits: string | null = null;
  // The day's area for the part that holds the good hour: the hour's own line for that area when it
  // fits the time and the day's direction, else null (reading.ts then uses AREA_USE).
  let themeUse: string | null = null;
  // Hold-back days (Hitesh, 17 Dec 2026): never the hour's own line. "Good for household bills and the
  // weekly budget" under "A day to spend only on what you need" read as a clash: bills are spending. On a
  // hold-back day the hour always gets a use written for that direction (AREA_USE hold in reading.ts).
  if (themeGood && best && HOUR_LINES[best.lord]) {
    const tl = HOUR_LINES[best.lord].theme[topicArea];
    const hStart = T(best.start);
    const sunset = daily.sun.sunset ? T(daily.sun.sunset) : -Infinity;
    const w = tl ? lineWhen(tl) : null;
    const fitsT = w === null || (w === "day" ? hStart < sunset : Number(best.start.slice(11, 13)) >= 16);
    // Never the same use within 7 days (as before for the hour's line): then reading.ts names the
    // area in plain words instead (AREA_USE).
    const week = new Set((prev?.recent_suits ?? []).slice(-7));
    if (tl && fitsT && !skip.has(lineText(tl)) && !themeOff.has(lineText(tl)) && !week.has(lineText(tl))) themeUse = lineText(tl);
  }
  if (friendly && best && HOUR_LINES[best.lord]) {
    const L = HOUR_LINES[best.lord];
    const recent = new Set((prev?.recent_suits ?? []).slice(-7));
    const hStart = T(best.start);
    const sunset = daily.sun.sunset ? T(daily.sun.sunset) : -Infinity;
    const fits = (l: Line) => {
      const w = lineWhen(l);
      return w === null || (w === "day" ? hStart < sunset : Number(best!.start.slice(11, 13)) >= 16);
    };
    const themeLine = L.theme[topicArea];
    if (themeLine && fits(themeLine) && !recent.has(lineText(themeLine)) && !skip.has(lineText(themeLine)) && !themeOff.has(lineText(themeLine))) suits = lineText(themeLine);
    else {
      const pool = [...L.general, ...L.situations].filter(fits).map(lineText).filter((x) => !skip.has(x));
      const fresh = pool.filter((x) => !recent.has(x));
      const from = fresh.length ? fresh : pool;
      suits = from.length ? from[pickIndex(from.length, uid, date, "suits")] : null;
    }
  }
  const hard = tone === "careful" || tone === "rough" || (split && after.v > before.v);

  // Unknown birth time: widen to a two-hour window on round hours.
  let hourStart: string | null = null, hourEnd: string | null = null;
  if (best) {
    hourStart = best.start; hourEnd = best.end;
    if (!known) {
      const sfx = best.start.slice(19);
      const hh = Number(best.start.slice(11, 13));
      // Rounded down to the hour, unless that would start before sunrise (a 7 to 9am window on an
      // 8am London sunrise, 7 Dec 2026 comparison): then the window starts at the next round hour.
      const sr: string | null = daily.sun.sunrise ?? null;
      const floorStart = `${best.start.slice(0, 13)}:00:00${sfx}`;
      const h0 = v2 && sr && T(floorStart) < T(sr) ? Math.min(hh + 1, 21) : hh;
      hourStart = `${best.start.slice(0, 11)}${String(h0).padStart(2, "0")}:00:00${sfx}`;
      hourEnd = `${best.start.slice(0, 11)}${String(Math.min(h0 + 2, 23)).padStart(2, "0")}:00:00${sfx}`;
      // A window never overlaps the slow patch (17 Dec 2026, Fable: by about an hour on 4 of 29
      // screens, and the slow patch row went missing). It then starts at the first round hour after it.
      if (v2 && rk && overlaps(T(rk.start), T(rk.end), T(hourStart), T(hourEnd))) {
        const re = rk.end, rh = Number(re.slice(11, 13)) + (re.slice(14, 19) === "00:00" ? 0 : 1);
        const h1 = Math.min(rh, 21);
        hourStart = `${best.start.slice(0, 11)}${String(h1).padStart(2, "0")}:00:00${sfx}`;
        hourEnd = `${best.start.slice(0, 11)}${String(Math.min(h1 + 2, 23)).padStart(2, "0")}:00:00${sfx}`;
      }
    }
  }
  const startHour = hourStart ? Number(hourStart.slice(11, 13)) : 99;
  const partOfDay = best && startHour < 12 ? "morning" : best && startHour < 17 ? "afternoon" : "evening";

  // Window to leave empty: Rahu Kaal, only after 07:30 and not overlapping the hour.
  const avoid = rk && T(rk.start) >= send &&
      !(hourStart && overlaps(T(rk.start), T(rk.end), T(hourStart), T(hourEnd!))) ? rk : null;

  // Night part: only when the Moon changes sign between 22:00 and the next sunrise (about 1 night in
  // 7). Nakshatra changes alone happen on over 40% of nights and are too small to mention (agreed
  // with Hitesh 4 Dec 2026).
  const ten = at("22:00:00");
  const nextSr: string = daily.sun.next_sunrise ?? at("23:59:00");
  const sc: string | null = p.moon_sign_changes_at;
  const nightEvent: string | null = sc && T(ten) <= T(sc) && T(sc) < T(nextSr) ? sc : null;

  // The day in parts (morning, afternoon, evening), each banded on three samples.
  const vAt = (t: number) => segs.find((s) => T(s.start) <= t && t < T(s.end))?.v ?? (t >= T(dayEnd) ? segs[segs.length - 1].v : segs[0].v);
  const noon = at("12:00:00"), five = at("17:00:00");
  const sunrise: string = daily.sun.sunrise ?? dayStart;
  const morningStart = T(sunrise) < T(noon) ? sunrise : noon;
  const part = (id: PartBrief["id"], s: string, e: string): PartBrief => {
    const S = T(s), E = T(e);
    const v = (vAt(S) + vAt(E - (E - S) / 2) + vAt(E - (E - S) / 10)) / 3;
    // The stuck stretch shows in every part it touches (6 Dec 2026: 4:33 to 5:56pm used to show only
    // under Evening, leaving an "Even" afternoon with no warning about its last half hour).
    const bS = hourStart ? T(hourStart) : null;
    const has_best = !!best && bS !== null && S <= bS && bS < E, has_rk = !!rk && T(rk.start) < E && T(rk.end) > S;
    // The label describes what is inside the part (Hitesh, 4 Dec 2026): the part holding the good
    // hour is at least "Easy", and a part holding only the stuck stretch is never above "Even".
    // Slower parts that hold the good hour keep their band and read "Clearer" (reading.ts).
    let bd = bandR(v);
    if (has_best && !has_rk && bd === "steady") bd = "good";
    if (has_rk && !has_best && (bd === "good" || bd === "strong")) bd = "steady";
    return { id, start: s, end: e, band: bd, has_best, has_rk };
  };
  const parts = [part("morning", morningStart, noon), part("afternoon", noon, five), part("evening", five, ten)];

  // Areas as shown: health and mind merge into "feel".
  const hv = scores.health, mv = scores.mind;
  const shown: Record<ShownArea, number> = {
    work: scores.work, money: scores.money, love: scores.love,
    feel: hv < 0 && mv < 0 ? Math.min(hv, mv) : Math.abs(hv) >= Math.abs(mv) ? hv : mv,
  };

  // One small thing: the Moon on a weaker day, else the headline area's first karaka; then the lord
  // of today's Moon nakshatra; then the weekday's planet. The item itself is picked in smallthing.ts (it needs the person's
  // last 14 days).
  const smallPlanets = vDay < 1 ? ["Moon"] : [[...KARAKA[headlineArea]].sort()[0]];
  if (!smallPlanets.includes(p.moon_nakshatra_lord)) smallPlanets.push(p.moon_nakshatra_lord);
  // Then the weekday's planet, a third sky reason, so the 14-day no-repeat rarely runs dry.
  if (p.vara && !smallPlanets.includes(p.vara)) smallPlanets.push(p.vara);
  // v2: the antar dasha planet (life chapter) goes first on days it is also active in today's sky (it rules
  // the weekday, the Moon's nakshatra or the good hour), so "Suits today's <Planet>" stays true and
  // the small thing does not get stuck on one planet for months.
  let smallFromChapter: string | null = null;
  if (pf?.dasha) {
    const active = new Set([p.vara, p.moon_nakshatra_lord, best?.lord].filter(Boolean));
    // Antar (the shorter chapter) only: with the maha too, the chapter planet led on 59% of days in a
    // 1,800-day check and the small thing leaned on one planet; antar alone keeps it to about a third.
    for (const L of [pf.dasha.antar]) {
      if (L && active.has(L) && SMALL_THINGS[L]) {
        const i = smallPlanets.indexOf(L);
        if (i >= 0) smallPlanets.splice(i, 1);
        smallPlanets.unshift(L);
        smallFromChapter = L;
        break;
      }
    }
  }

  const chapterAfterT = Math.min(hourEnd ? T(hourEnd) : Infinity, T(dayEnd) - (T(dayEnd) - T(dayStart)) / 1000);
  return {
    rules, user_id: uid, date, city: daily.city.name, known, natal_moon: natalMoon, lagna, ref_lord: refLord, off,
    ...(pf ? { hour_ctx: hourCtx, personal: pf, friendly_to: friendlyTo, chapter: pf.dasha, small_from_chapter: smallFromChapter } : {}),
    day_start: dayStart, day_end: dayEnd, segs, v_day: vDay, tone, split, before, after, hard,
    topic_house: topicHouse, topic_area: topicArea, scores, shown, headline_area: headlineArea, start_flag: startFlag,
    best, hour_start: hourStart, hour_end: hourEnd, friendly, suits, theme_use: themeUse, theme_good: themeGood, part_of_day: partOfDay,
    rahu: rk, avoid, night_event: nightEvent, next_sunrise: nextSr, parts,
    evening_band: bandR(vAt(T(five) + (T(ten) - T(five)) / 2)),
    afternoon_band: bandR(vAt(T(noon) + (T(five) - T(noon)) / 2)),
    chapter_before_band: bandR(segAt(T(dayStart), vDay)),
    chapter_after_band: bandR(segAt(chapterAfterT, vDay)),
    rest_band: bandR(hourEnd ? segAt(T(hourEnd), vDay) : vDay),
    small_planets: smallPlanets.slice(0, 3), moon_house_first: segs[0].house,
  };
}
