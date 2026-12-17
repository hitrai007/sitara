// Server helpers for step 5: everything the Supabase functions need, kept free of Supabase and
// network code so it runs and is tested under Node as well as Deno. The functions in
// supabase/functions/ only load rows, call these, and save rows. See docs/ENGINE.md section 11.

import { buildNatal, type BirthInput } from "../natal.ts";
import { buildDaily, isoLocal, type City } from "../daily.ts";
import { pairWords } from "../paircontent.ts";
import { buildReadings } from "../reading.ts";
import { scoreDay } from "../rules.ts";
import { SMALL_PREFIX, smallIdsOf } from "../smallthing.ts";
import { wishBlock } from "../wish.ts";

/** Mantras in "one small thing" are shown only to people whose current city is in India. */
export const inIndia = (city: City) => city.tz === "Asia/Kolkata" || city.tz === "Asia/Calcutta";
import { sharedDay } from "../pair.ts";

/** What the server remembers about each day of a person, so nothing repeats within 7 days (14 for
 *  "one small thing", whose ids ride in lines_used with the "small:" prefix). */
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

/** Whether the nightly batch should write tomorrow ahead for this person (Hitesh, 5 Dec 2026):
 *  opened the app in the last 3 days, or has the daily note on and opened in the last 7. Everyone
 *  else gets nothing until they open the app again (then today is written live). */
export function batchEligible(p: { last_open_at?: string | null; notes_on?: boolean }, now = new Date()): boolean {
  if (!p.last_open_at) return false;
  const days = (now.getTime() - Date.parse(p.last_open_at)) / 86400e3;
  return days <= 3 || (!!p.notes_on && days <= 7);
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
export function makeReading(
  natal: any, city: City, date: string, firstName: string, memory: DayMemory[] = [], prevReading: any = null,
  person: { consent_at?: string | null; wish_seen?: string[] | null } = {},
) {
  const sorted = [...memory].filter((m) => m.date < date).sort((a, b) => a.date.localeCompare(b.date));
  const recent = sorted.filter((m) => m.date >= addDays(date, -7));
  const small = {
    history: sorted.filter((m) => m.date >= addDays(date, -14)).map((m) => ({ date: m.date, ids: smallIdsOf(m.lines_used) })),
    india: inIndia(city),
    startedOn: person.consent_at ? localNow(city.tz, new Date(person.consent_at)).date : null,
  };
  const dailies = Array.from({ length: 7 }, (_, k) => buildDaily(natal, addDays(date, k), city));
  const [reading] = buildReadings(
    natal, dailies, firstName, prevReading,
    recent.map((m) => m.good_for ?? ""),
    recent.map((m) => m.lines_used.filter((l) => !l.startsWith(SMALL_PREFIX))), small,
  );
  // The good wish (6 Dec 2026): Jupiter's hours today and the card's lines, written once with the
  // reading. The app decides whether the card shows; names never reach the server.
  reading.home.wish = wishBlock(natal.user_id ?? "", dailies[0], person.wish_seen ?? []);
  const brief = reading.brief;
  const mem: DayMemory = { date, good_for: brief.theme_use ?? brief.suits ?? null, lines_used: reading.lines_used };
  return { reading, brief, memory: mem };
}

/** The engine's facts for a reading: everything the AI writer never touches, so it can be shown at
 *  once while the written reading is on its way, and never changes (5 Dec 2026). No headline, no
 *  written lines. */
// deno-lint-ignore no-explicit-any
export function factsOf(reading: any) {
  const h = reading.home ?? {};
  const wl = h.window_lines ?? {};
  // deno-lint-ignore no-explicit-any
  const parts = (h.parts ?? []).filter((p: any) => p.id !== "night")
    // deno-lint-ignore no-explicit-any
    .map((p: any) => ({ id: p.id, name: p.name, range: p.range, start: p.start, end: p.end, feel: p.feel, band: p.band }));
  // deno-lint-ignore no-explicit-any
  const n = (h.parts ?? []).find((p: any) => p.id === "night");
  // The night line is written by the AI too, so only its times and label are facts.
  const night = n ? { start: n.start, end: n.end, feel: n.feel } : null;
  return {
    date: reading.date, tone: reading.tone, confidence: reading.confidence, hard: reading.hard,
    good_hour: wl.best ?? null, avoid: wl.avoid ?? null, parts, parts_summary: h.parts_summary ?? null, night,
    wish: h.wish ?? null,
  };
}

/** Batch request id for a person and date. Allowed characters only, at most 64 (uuid 36 + 1 + 10). */
/** Batch request ids are random (5 Dec 2026), so no account id goes to Anthropic. The nightly run
 *  keeps the map from id to person and date in engine_runs.notes.map, on our side only. */
export const newRequestId = () => crypto.randomUUID().replace(/-/g, "");
/** Old format (account id + date), kept only to read batches sent before 5 Dec 2026. */
export const customId = (userId: string, date: string) => `${userId}_${date}`;
export const parseCustomId = (id: string) => ({ user_id: id.slice(0, id.lastIndexOf("_")), date: id.slice(id.lastIndexOf("_") + 1) });

/** US dollars for tokens, per model (prices 4 Dec 2026). The Batch API is half of these. */
export const PRICES: Record<string, { inPerM: number; outPerM: number; readX?: number }> = {
  "claude-sonnet-5-5": { inPerM: 2.0, outPerM: 10.0, readX: 0.05 },
  "claude-haiku-5-5": { inPerM: 0.10, outPerM: 0.50 },
};
/** Cache writes cost 1.25x input (5-minute cache); cache reads 0.05x on Sonnet 5.5 ($0.10/M). The
 *  API's input_tokens excludes cached tokens, so the three are added. */
export function usd(model: string, input: number, output: number, batch = false, cacheRead = 0, cacheWrite = 0) {
  const p = PRICES[model] ?? PRICES["claude-sonnet-5-5"];
  const inTok = input + cacheWrite * 1.25 + cacheRead * (p.readX ?? 0.1);
  return ((inTok * p.inPerM + output * p.outPerM) / 1e6) * (batch ? 0.5 : 1);
}

// ---- Someone a user added by hand (5 Dec 2026) ----------------------------------------------------
// Their details stay on the phone; the app sends them (no name) to the `person` function, which
// computes their days and the shared hour and stores nothing. Template wording only (no AI call).

/** Placeholder the app swaps for the person's name in the third-person lines (home_third). */
export const NAME = "{name}";

/** An added person's readings for `from` and the next `days - 1` days, in third person, with the
 *  engine facts. No small thing (it is for the person themselves), no account or name fields. */
// deno-lint-ignore no-explicit-any
export function personDays(natal: any, city: City, from: string, days = 3) {
  const dailies = Array.from({ length: days + 6 }, (_, k) => buildDaily(natal, addDays(from, k), city));
  return buildReadings(natal, dailies, NAME).slice(0, days).map((r) => {
    const { home: _h, home_third, user_id: _u, first_name: _f, lines_used: _l, notification: _n, ...rest } = r;
    const reading = { ...rest, home: home_third };
    return { date: r.date as string, facts: factsOf(reading), reading };
  });
}

/** What the app needs to label someone's chart: Moon sign (or the two it could be), Sun sign. */
// deno-lint-ignore no-explicit-any
export function chartSummary(natal: any) {
  return {
    time_precision: natal.birth.time_precision as string,
    // With two possible Moon signs, never state one as if sure (chart contract v1).
    moon_sign: ((natal.moon_sign_options?.length ?? 0) > 1 ? null : natal.moon?.sign ?? null) as string | null,
    moon_sign_options: (natal.moon_sign_options ?? null) as string[] | null,
    sun_sign_tropical: natal.sun_sign_tropical as string,
  };
}

/** The shared day of the caller (`me`) and an added person (`them`) on `date`, each in their own city.
 *  The exact hour needs the other person's birth time (D62); without it only the parts come back.
 *  `after`: an ISO time; hours ending before it are not offered. */
// deno-lint-ignore no-explicit-any
export function pairDay(meNatal: any, meCity: City, themNatal: any, themCity: City, date: string, after?: string) {
  const side = (natal: any, city: City) => {
    const daily = buildDaily(natal, date, city);
    return { brief: scoreDay(natal, daily, null), daily };
  };
  const withHour = themNatal.birth.time_precision !== "unknown";
  const me = side(meNatal, meCity), them = side(themNatal, themCity);
  const day = sharedDay(me, them, { withHour, after });
  // Same city now (same zone and within ~50 km): the hour suits time together; otherwise a call.
  const near = meCity.tz === themCity.tz && Math.hypot(meCity.lat - themCity.lat, meCity.lon - themCity.lon) < 0.5;
  const words = pairWords(day, { near, sunset: me.daily.sun?.sunset ?? null, shown: [me.brief.shown, them.brief.shown] });
  // The same hour on the other person's clock, for the card when they live elsewhere.
  const theirs = day.hour && themCity.tz !== meCity.tz
    ? { start: isoLocal(new Date(day.hour.start), themCity.tz), end: isoLocal(new Date(day.hour.end), themCity.tz), city: themCity.name }
    : null;
  return { ...day, near, words, hour_theirs: theirs };
}
