// Local birth time to UTC: IANA history (via Intl, same tzdata as Python's zoneinfo) plus a small
// override table for Indian local times that IANA does not model.
//
// Override values are from the 30 Nov 2026 test kit (Bombay Time +04:51 to 1955, Calcutta Time
// +05:53:20 to 1948). They are flagged "override_unconfirmed" until checked against a second
// reference. Wartime IST+1 (+06:30), which IANA does model, is left alone.

export type TzFlag =
  | "ambiguous_time"
  | "nonexistent_time"
  | "historical_local_time"
  | "override_unconfirmed"
  | "offset_override"
  | "time_unknown_noon_used"
  | "time_range_midpoint_used";

export interface UtcResult {
  utc: Date;
  /** Offset in minutes east of UTC that was applied. */
  offsetMinutes: number;
  /** What IANA alone would have given, for comparison. */
  ianaOffsetMinutes: number;
  flags: TzFlag[];
}

const fmtCache = new Map<string, Intl.DateTimeFormat>();

/** Offset (minutes east of UTC) of an IANA zone at an instant. */
export function zoneOffsetMinutes(tz: string, instant: Date): number {
  let f = fmtCache.get(tz);
  if (!f) {
    f = new Intl.DateTimeFormat("en-US", {
      timeZone: tz, hourCycle: "h23", year: "numeric", month: "2-digit", day: "2-digit",
      hour: "2-digit", minute: "2-digit", second: "2-digit",
    });
    fmtCache.set(tz, f);
  }
  const p = f.formatToParts(instant);
  const g = (k: string) => Number(p.find((x) => x.type === k)!.value);
  const wall = Date.UTC(g("year"), g("month") - 1, g("day"), g("hour"), g("minute"), g("second"));
  return (wall - Math.floor(instant.getTime() / 1000) * 1000) / 60000;
}

interface Override {
  name: string;
  lat: number;
  lon: number;
  radiusKm: number;
  before: string; // ISO date, exclusive
  offsetMinutes: number;
}

const OVERRIDES: Override[] = [
  { name: "Bombay Time", lat: 18.975, lon: 72.826, radiusKm: 80, before: "1955-01-01", offsetMinutes: 291 },
  { name: "Calcutta Time", lat: 22.573, lon: 88.364, radiusKm: 80, before: "1948-01-01", offsetMinutes: 353 + 1 / 3 },
];

function km(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const r = Math.PI / 180;
  const a = Math.sin(((lat2 - lat1) * r) / 2) ** 2 +
    Math.cos(lat1 * r) * Math.cos(lat2 * r) * Math.sin(((lon2 - lon1) * r) / 2) ** 2;
  return 12742 * Math.asin(Math.sqrt(a));
}

function findOverride(date: string, lat: number, lon: number, ianaOffset: number): Override | null {
  if (ianaOffset === 390) return null; // wartime IST+1 is already right in IANA
  for (const o of OVERRIDES) {
    if (date < o.before && km(lat, lon, o.lat, o.lon) <= o.radiusKm) return o;
  }
  return null;
}

/** Parse "+04:51" or "-05:00" into minutes. */
export function parseOffset(s: string): number {
  const sign = s.trim().startsWith("-") ? -1 : 1;
  const [h, m = "0", sec = "0"] = s.replace(/^[+-]/, "").split(":");
  return sign * (Number(h) * 60 + Number(m) + Number(sec) / 60);
}

export interface LocalInput {
  date: string; // YYYY-MM-DD
  time: string; // HH:MM or HH:MM:SS
  tz: string; // IANA
  lat: number;
  lon: number;
  /** 0 = first occurrence of a repeated hour (summer time), 1 = second. */
  fold?: 0 | 1;
  /** A fixed offset that wins over everything (e.g. a user correction). */
  offsetOverride?: string;
  /** Set false to get IANA only (used by tests that compare with IANA-only baselines). */
  useOverrides?: boolean;
}

export function localToUtc(inp: LocalInput): UtcResult {
  const [y, mo, d] = inp.date.split("-").map(Number);
  const [hh, mm, ss = 0] = inp.time.split(":").map(Number);
  const wall = Date.UTC(y, mo - 1, d, hh, mm, ss);
  const flags: TzFlag[] = [];

  // IANA: try the offsets in force a day either side; keep those that are self-consistent.
  const cands = [...new Set([
    zoneOffsetMinutes(inp.tz, new Date(wall - 86400e3)),
    zoneOffsetMinutes(inp.tz, new Date(wall + 86400e3)),
    zoneOffsetMinutes(inp.tz, new Date(wall)),
  ])];
  const valid = cands.filter((o) => zoneOffsetMinutes(inp.tz, new Date(wall - o * 60000)) === o);
  let iana: number;
  if (valid.length >= 2) {
    flags.push("ambiguous_time");
    valid.sort((a, b) => b - a); // larger offset = the earlier (summer-time) occurrence
    iana = (inp.fold ?? 0) === 0 ? valid[0] : valid[valid.length - 1];
  } else if (valid.length === 1) {
    iana = valid[0];
  } else {
    flags.push("nonexistent_time");
    iana = zoneOffsetMinutes(inp.tz, new Date(wall - 86400e3)); // offset before the jump, like Python fold=0
  }

  let offset = iana;
  if (inp.offsetOverride) {
    offset = parseOffset(inp.offsetOverride);
    flags.push("offset_override");
  } else if (inp.useOverrides !== false) {
    const o = findOverride(inp.date, inp.lat, inp.lon, iana);
    if (o) {
      offset = o.offsetMinutes;
      flags.push("historical_local_time", "override_unconfirmed");
    }
  }
  return { utc: new Date(wall - offset * 60000), offsetMinutes: offset, ianaOffsetMinutes: iana, flags };
}

/** "5:30:00" style, as the contract and baseline print offsets. */
export function formatOffset(min: number): string {
  const sign = min < 0 ? "-" : "";
  const totalSec = Math.round(Math.abs(min) * 60);
  const h = Math.floor(totalSec / 3600);
  const m = Math.floor((totalSec % 3600) / 60);
  const s = totalSec % 60;
  return `${sign}${h}:${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
}
