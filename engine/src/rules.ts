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
import { HOUR_LINES, type Line, lineText, lineWhen } from "./content.ts";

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
export const TUNING = { rough_at_or_below: -3.5, careful_below: -2, split_jump: 4 };

export type Band = "rough" | "careful" | "steady" | "good" | "strong";
export function band(x: number): Band {
  if (x <= TUNING.rough_at_or_below) return "rough";
  if (x < TUNING.careful_below) return "careful";
  if (x <= 1) return "steady";
  if (x < 3) return "good";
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
  known: boolean; natal_moon: string; lagna: string | null; ref_lord: string;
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

/** Score of one hora for a person: the Moon segment's valence at that time, plus friendship of the
 *  hora lord with their reference lord, the headline area's karaka and a good choghadiya. Used for
 *  the good hour (scoreDay) and for the hour two people share (pair.ts). */
export function horaScore(
  segV: number, lord: string, refLord: string, headlineArea: Area,
  choghadiya: { start: string; end: string; quality: string }[], a: number, b: number,
): number {
  let sc = segV;
  sc += FRIENDS[refLord]?.includes(lord) || lord === refLord ? 1 : 0;
  sc -= ENEMIES[refLord]?.includes(lord) ? 1 : 0;
  sc += KARAKA[headlineArea].includes(lord) ? 0.5 : 0;
  if (choghadiya.some((c) => c.quality === "good" && overlaps(a, b, T(c.start), T(c.end)))) sc += 0.5;
  return sc;
}

// deno-lint-ignore no-explicit-any
export function scoreDay(natal: any, daily: any, prev: PrevDay | null = null): DayBrief {
  const uid: string = daily.user_id, date: string = daily.date;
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
  const totalH = segs.reduce((a, s) => a + s.hours, 0);
  const vDay = segs.reduce((a, s) => a + s.v * s.hours, 0) / totalH;

  // 2. Tone: a split day if neighbouring segments differ by 4 or more, else the band of the mean.
  let jumpI = 0, jumpD = -1;
  for (let i = 1; i < segs.length; i++) {
    const d = Math.abs(segs[i].v - segs[i - 1].v);
    if (d > jumpD) { jumpD = d; jumpI = i; }
  }
  let split = jumpI > 0 && Math.abs(segs[jumpI].v - segs[jumpI - 1].v) >= TUNING.split_jump;
  const [before, after] = split ? [segs[jumpI - 1], segs[jumpI]] : [segs[0], segs[segs.length - 1]];
  let tone: Band | "split" = split ? "split" : band(vDay);

  // 3. Areas: each follows the day score by its coupling, plus a nudge from the tara's meaning.
  const topicHouse = lagna ? ((SIGNS.indexOf(p.moon_sign as never) - SIGNS.indexOf(lagna as never) + 12) % 12) + 1 : house;
  const topicArea = TOPIC_AREA[topicHouse];
  const flavour: Record<Area, number> = { mind: 0, health: 0, work: 0, money: 0, love: 0 };
  if (taraI === 2) flavour.money += 1;
  if (taraI === 6) flavour.work += 1;
  if (taraI === 7) flavour.health -= 1;
  const scores = {} as Record<Area, number>;
  for (const a of AREAS) scores[a] = clip(clip(COUPLING[a] * vDay, -3, 3) + flavour[a], -5, 5);
  // 4. Headline area: the topic plus whatever moved most, lightly avoiding yesterday's.
  const salience = {} as Record<Area, number>;
  for (const a of AREAS) salience[a] = 1.5 * (a === topicArea ? 1 : 0) + Math.abs(scores[a]);
  if (prev && prev.headline_area in salience) salience[prev.headline_area as Area] -= 1;
  let headlineArea: Area = AREAS[0];
  for (const a of AREAS) if (salience[a] > salience[headlineArea]) headlineArea = a;

  // 5. Good for beginnings? Needs a decent day and no empty tithi, new Moon or harsh yoga.
  const tithiName = p.tithi.split(" ").pop();
  const startFlag = vDay >= 1 && !RIKTA.includes(tithiName) && !p.tithi.includes("Amavasya") &&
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
  let best: { start: string; end: string; lord: string } | null = null, bestScore = -99;
  for (const strict of [true, false]) {
    if (best) break;
    for (const h of w.hora ?? []) {
      const a = T(h.start), b = T(h.end);
      if (a < send || b > latest) continue;
      if (blocked.some((x) => overlaps(a, b, T(x.start), T(x.end)))) continue;
      const segV = segAt(a, vDay);
      if (strict && split && segV < bestSegV) continue;
      const lord: string = h.lord;
      const sc = horaScore(segV, lord, refLord, headlineArea, w.choghadiya ?? [], a, b);
      if (sc > bestScore) { best = { start: h.start, end: h.end, lord }; bestScore = sc; }
    }
    // The hour had to fall outside the stronger part, so do not tell a split-day story.
    if (best && !strict && split) { split = false; tone = band(vDay); }
  }
  const rk: Win | null = w.rahu_kaal?.start ? w.rahu_kaal : null;
  const friendly = !!best && (best.lord === refLord || (FRIENDS[refLord] ?? []).includes(best.lord));
  // What the hour suits: the theme line unless it was shown in the last 7 days or does not fit the
  // time of the hour; else a general or life-situation line picked by person and date, skipping any
  // shown in the last 7 days. "day" lines need the hour to start before sunset, "evening" lines at
  // 16:00 or later.
  let suits: string | null = null;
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
    if (themeLine && fits(themeLine) && !recent.has(lineText(themeLine))) suits = lineText(themeLine);
    else {
      const pool = [...L.general, ...L.situations].filter(fits).map(lineText);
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
      hourStart = `${best.start.slice(0, 13)}:00:00${sfx}`;
      hourEnd = `${best.start.slice(0, 11)}${String(Math.min(hh + 2, 23)).padStart(2, "0")}:00:00${sfx}`;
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
    let bd = band(v);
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

  const chapterAfterT = Math.min(hourEnd ? T(hourEnd) : Infinity, T(dayEnd) - (T(dayEnd) - T(dayStart)) / 1000);
  return {
    user_id: uid, date, city: daily.city.name, known, natal_moon: natalMoon, lagna, ref_lord: refLord, off,
    day_start: dayStart, day_end: dayEnd, segs, v_day: vDay, tone, split, before, after, hard,
    topic_house: topicHouse, topic_area: topicArea, scores, shown, headline_area: headlineArea, start_flag: startFlag,
    best, hour_start: hourStart, hour_end: hourEnd, friendly, suits, part_of_day: partOfDay,
    rahu: rk, avoid, night_event: nightEvent, next_sunrise: nextSr, parts,
    evening_band: band(vAt(T(five) + (T(ten) - T(five)) / 2)),
    afternoon_band: band(vAt(T(noon) + (T(five) - T(noon)) / 2)),
    chapter_before_band: band(segAt(T(dayStart), vDay)),
    chapter_after_band: band(segAt(chapterAfterT, vDay)),
    rest_band: band(hourEnd ? segAt(T(hourEnd), vDay) : vDay),
    small_planets: smallPlanets.slice(0, 3), moon_house_first: segs[0].house,
  };
}
