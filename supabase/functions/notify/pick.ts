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
}

/** The city date to send for, or null when this phone is not due now. Due means: not paused, the
 *  chosen time has arrived in the city within the grace window, and nothing was sent today. */
export function dueDate(d: DeviceRow, tz: string, now: Date): string | null {
  if (d.paused) return null;
  const { date, minutes } = cityClock(tz, now);
  if (minutes < d.note_minutes || minutes >= d.note_minutes + GRACE_MINUTES) return null;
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
