// Server helpers for step 5: everything the Supabase functions need, kept free of Supabase and
// network code so it runs and is tested under Node as well as Deno. The functions in
// supabase/functions/ only load rows, call these, and save rows. See docs/ENGINE.md section 11.

import { buildNatal, type BirthInput } from "../natal.ts";
import { buildDaily, type City } from "../daily.ts";
import { buildReadings } from "../reading.ts";

/** What the server remembers about each day of a person, so nothing repeats within 7 days. */
export interface DayMemory {
  date: string;
  /** The "good hour for" line shown that day (DayBrief.suits), or null. */
  good_for: string | null;
  /** Rotating lines shown that day (reading.lines_used). */
  lines_used: string[];
}

export const addDays = (date: string, n: number) =>
  new Date(Date.parse(date + "T12:00:00Z") + n * 86400e3).toISOString().slice(0, 10);

/** Local date ("2026-12-04") and hour (0 to 23) in a time zone at a moment. */
export function localNow(tz: string, now = new Date()): { date: string; hour: number } {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat("en-GB", { timeZone: tz, year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", hourCycle: "h23" })
      .formatToParts(now).map((p) => [p.type, p.value]),
  );
  return { date: `${parts.year}-${parts.month}-${parts.day}`, hour: Number(parts.hour) };
}

/** The nightly run writes tomorrow's reading at 6pm local time, with a second chance at 9pm for
 *  anyone still missing it. Returns the date to write, or null if this person is not due this hour. */
export function nightlyDue(tz: string, now = new Date(), hasTomorrow = false): string | null {
  const { date, hour } = localNow(tz, now);
  if (hour === 18 || (hour === 21 && !hasTomorrow)) return addDays(date, 1);
  return null;
}

/** The birth chart (step 1), stored once per person and redone only when their details change. */
export function makeNatal(birth: BirthInput) {
  return buildNatal(birth);
}

/** One person's reading for one date: day facts for that date and the 6 after it (so a hard day can
 *  say when it lightens and the evening can show tomorrow's hour), rules, and the template reading.
 *  `memory`: the person's earlier days (any order; only the 7 before `date` are used).
 *  `prevReading`: the stored reading for the day before, if any (for callbacks and "hard yesterday").
 *  Returns the reading, its DayBrief (for the AI writer) and the memory row to store. */
// deno-lint-ignore no-explicit-any
export function makeReading(natal: any, city: City, date: string, firstName: string, memory: DayMemory[] = [], prevReading: any = null) {
  const recent = memory.filter((m) => m.date < date && m.date >= addDays(date, -7)).sort((a, b) => a.date.localeCompare(b.date));
  const dailies = Array.from({ length: 7 }, (_, k) => buildDaily(natal, addDays(date, k), city));
  const [reading] = buildReadings(
    natal, dailies, firstName, prevReading,
    recent.map((m) => m.good_for).filter((x): x is string => !!x),
    recent.map((m) => m.lines_used),
  );
  const brief = reading.brief;
  const mem: DayMemory = { date, good_for: brief.suits ?? null, lines_used: reading.lines_used };
  return { reading, brief, memory: mem };
}

/** Batch request id for a person and date. Allowed characters only, at most 64 (uuid 36 + 1 + 10). */
/** Batch request ids are random (5 Dec 2026), so no account id goes to Anthropic. The nightly run
 *  keeps the map from id to person and date in engine_runs.notes.map, on our side only. */
export const newRequestId = () => crypto.randomUUID().replace(/-/g, "");
/** Old format (account id + date), kept only to read batches sent before 5 Dec 2026. */
export const customId = (userId: string, date: string) => `${userId}_${date}`;
export const parseCustomId = (id: string) => ({ user_id: id.slice(0, id.lastIndexOf("_")), date: id.slice(id.lastIndexOf("_") + 1) });

/** US dollars for tokens, per model (prices 4 Dec 2026). The Batch API is half of these. */
export const PRICES: Record<string, { inPerM: number; outPerM: number }> = {
  "claude-sonnet-5-5": { inPerM: 2.0, outPerM: 10.0 },
  "claude-haiku-5-5": { inPerM: 0.10, outPerM: 0.50 },
};
export function usd(model: string, input: number, output: number, batch = false) {
  const p = PRICES[model] ?? PRICES["claude-sonnet-5-5"];
  return ((input * p.inPerM + output * p.outPerM) / 1e6) * (batch ? 0.5 : 1);
}
