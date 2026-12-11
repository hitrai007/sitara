// Two people's day side by side (5 Dec 2026): the parts of the day that are easy for both, and the
// one hour that suits both of them best. Used for "You and Riya" and the shared hours line on home.
// No English here; the app words it. Reusable: it only needs each person's DayBrief and DailyContext.

import { band, type Band, type DayBrief, horaScore, tuningFor } from "./rules.ts";

const T = (s: string) => Date.parse(s);
const overlaps = (a0: number, a1: number, b0: number, b1: number) => a0 < b1 && b0 < a1;
const RANK: Record<Band, number> = { rough: 0, careful: 1, steady: 2, good: 3, strong: 4 };

// deno-lint-ignore no-explicit-any
export interface Side { brief: DayBrief; daily: any }

export interface SharedPart {
  id: "morning" | "afternoon" | "evening";
  start: string; end: string;
  mine: Band; theirs: Band;
  /** Steady or better for both, and neither holds a stuck stretch. */
  easy: boolean;
}

export interface SharedDay {
  date: string;
  parts: SharedPart[];
  /** The best hour for both, in the first person's city time; null when nothing suits both
   *  (or `withHour` was false, for example when the second person's birth time is unknown). */
  hour: { start: string; end: string; lord?: string } | null;
}

const segAt = (b: DayBrief, t: number) => b.segs.find((s) => T(s.start) <= t && t < T(s.end))?.v ?? b.v_day;

// deno-lint-ignore no-explicit-any
function blocked(daily: any, a: number, b: number): boolean {
  const w = daily.windows ?? {};
  return ["rahu_kaal", "yamaganda", "gulika"].some((k) => w[k]?.start && overlaps(a, b, T(w[k].start), T(w[k].end)));
}

/** Score of a clock slot for one person, with that person's own hora lord and windows there. */
function scoreFor(side: Side, a: number, b: number, fallbackLord: string): { sc: number; seg: number } {
  const mid = (a + b) / 2;
  // deno-lint-ignore no-explicit-any
  const h = (side.daily.windows?.hora ?? []).find((x: any) => T(x.start) <= mid && mid < T(x.end));
  const seg = segAt(side.brief, a);
  const sc = horaScore(seg, h?.lord ?? fallbackLord, side.brief.ref_lord, side.brief.headline_area,
    side.daily.windows?.choghadiya ?? [], a, b, side.brief.hour_ctx);
  return { sc, seg };
}

/** `me` is the person asking (their city's horas are the slots); `them` is the other person.
 *  `after`: only slots ending after this time (an ISO string), so a passed hour is never offered. */
export function sharedDay(me: Side, them: Side, opts: { withHour?: boolean; after?: string } = {}): SharedDay {
  const parts: SharedPart[] = me.brief.parts.map((p) => {
    const q = them.brief.parts.find((x) => x.id === p.id)!;
    const easy = RANK[p.band] >= RANK.steady && RANK[q.band] >= RANK.steady && !(p.has_rk && !p.has_best) && !(q.has_rk && !q.has_best);
    return { id: p.id, start: p.start, end: p.end, mine: p.band, theirs: q.band, easy };
  });

  let hour: SharedDay["hour"] = null;
  if (opts.withHour !== false) {
    const off = me.brief.off, date = me.brief.date;
    const first = T(`${date}T07:30:00${off}`), last = T(`${date}T20:00:00${off}`);
    const after = opts.after ? T(opts.after) : -Infinity;
    let bestScore = -Infinity;
    for (const h of me.daily.windows?.hora ?? []) {
      const a = T(h.start), b = T(h.end);
      if (a < first || b > last || b <= after) continue;
      if (blocked(me.daily, a, b) || blocked(them.daily, a, b)) continue;
      const m = scoreFor(me, a, b, h.lord), t = scoreFor(them, a, b, h.lord);
      // Both must be in an easy stretch (not careful or rough) and the hour must suit both.
      if (m.seg < tuningFor(me.brief.rules).careful_below || t.seg < tuningFor(them.brief.rules).careful_below) continue;
      if (RANK[band(m.seg, me.brief.rules)] < RANK.steady || RANK[band(t.seg, them.brief.rules)] < RANK.steady) continue;
      const lo = Math.min(m.sc, t.sc);
      if (lo < 0) continue;
      const sc = lo + 0.01 * (m.sc + t.sc);
      if (sc > bestScore) { bestScore = sc; hour = { start: h.start, end: h.end, lord: h.lord }; }
    }
  }
  return { date: me.brief.date, parts, hour };
}
