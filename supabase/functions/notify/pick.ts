// Pure helpers for the daily note (no network, no database), so they can be tested on their own:
//   node --test --experimental-strip-types supabase/functions/notify/pick.test.ts

/** How long after the chosen time a note may still go out, in case a 15 minute run was missed. */
export const GRACE_MINUTES = 30;

/** The city's date (YYYY-MM-DD) and minutes after midnight at `now`, in IANA zone `tz`. */
export function cityClock(tz: string, now: Date): { date: string; minutes: number } {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat("en-GB", {
      timeZone: tz, year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", minute: "2-digit", hourCycle: "h23",
    }).formatToParts(now).map((p) => [p.type, p.value]),
  );
  return { date: `${parts.year}-${parts.month}-${parts.day}`, minutes: Number(parts.hour) * 60 + Number(parts.minute) };
}

export interface DeviceRow {
  token: string; user_id: string; platform: "android" | "ios"; note_minutes: number; paused: boolean; last_sent_date: string | null;
  /** 'time': at note_minutes. 'hour' (1.0.5): as the day's good hour starts (see hourMinutes). */
  note_mode?: "time" | "hour";
}

/** The good-hour note's earliest and latest start, in minutes after midnight in the city (1.0.5,
 *  Hitesh 15 Dec 2026): a good hour that starts before 7am or at 9pm or later would wake people or
 *  arrive at bedtime, so the note comes at 7am instead, with the day's usual morning line. */
export const HOUR_EARLIEST = 7 * 60;
export const HOUR_LATEST = 21 * 60;

/** When a 'hour' phone's note is due today: the minute the reading's good hour starts in the city,
 *  read straight from its ISO time (always written in the city's own zone), or 7am when the hour
 *  starts outside 7am to 9pm or the reading has no hour. */
// deno-lint-ignore no-explicit-any
export function hourMinutes(reading: any): number {
  const start = reading?.home?.window_lines?.best?.start;
  const m = typeof start === "string" ? /T(\d{2}):(\d{2})/.exec(start) : null;
  if (!m) return HOUR_EARLIEST;
  const minutes = Number(m[1]) * 60 + Number(m[2]);
  return minutes >= HOUR_EARLIEST && minutes < HOUR_LATEST ? minutes : HOUR_EARLIEST;
}

/** The city date to send for, or null when this phone is not due now. Due means: not paused, the
 *  chosen time (`at`, default the phone's note_minutes; for a 'hour' phone, hourMinutes() of that
 *  day's reading) has arrived in the city within the grace window, and nothing was sent today. */
export function dueDate(d: DeviceRow, tz: string, now: Date, at: number = d.note_minutes): string | null {
  if (d.paused) return null;
  const { date, minutes } = cityClock(tz, now);
  if (minutes < at || minutes >= at + GRACE_MINUTES) return null;
  if (d.last_sent_date === date) return null;
  return date;
}

/** The note's text for a reading (reading contract v0) at `now`. One story per day: the same hour
 *  as the home screen. Before the good hour: the reading's `notification` line. During it: the
 *  "you're in your good hour now" line. After it: the "your good hour was at" line, so a note that
 *  arrives late never points at an hour that has passed. All three are written by the engine and
 *  checked by its validator. */
// deno-lint-ignore no-explicit-any
export function noteText(reading: any, now: Date): string | null {
  const home = reading?.home ?? {};
  const best = home.window_lines?.best;
  const fallback = reading?.notification ?? home.headline ?? null;
  if (!best?.start || !best?.end) return fallback;
  const t = now.getTime();
  if (t < Date.parse(best.start)) return fallback;
  if (t < Date.parse(best.end)) return home.during ?? fallback;
  return home.later?.headline ?? home.summary ?? fallback;
}
