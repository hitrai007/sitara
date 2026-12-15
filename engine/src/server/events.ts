// Usage events from the app (6 Dec 2026, docs/analytics.md). First party only: they go to our own
// Supabase table engine_events, never to an analytics company. This file is the whitelist: the
// `events` function keeps only known kinds and known fields with allowed values, so a name, a birth
// detail or free text can never be stored, whatever an app version sends.

import { WISH_IDS } from "../wish.ts";

type Rule = { type: "enum"; values: readonly string[] } | { type: "int"; min: number; max: number } | { type: "bool" } | { type: "ids" } | { type: "slug" };

const e = (...values: string[]) => ({ type: "enum", values }) as const;
const int = (min: number, max: number) => ({ type: "int", min, max }) as const;
const bool = { type: "bool" } as const;
// A channel label from an install link (utm_source and friends): lowercase letters, digits, dot,
// dash and underscore, at most 40. Short enough and plain enough that it cannot carry a name or a
// sentence; the app drops anything else before sending (app/lib/services/install_source.dart).
const slug = { type: "slug" } as const;
const SLUG = /^[a-z0-9._-]{1,40}$/;
const DAY = e("yesterday", "today", "tomorrow");

/** Where on the phone a fault happened (app_error.where). */
export const APP_ERROR_WHERE = [
  "today", "yesterday", "tomorrow", "onboarding", "save", "person", "invite", "join",
  "share_wish", "share_invite", "share_card", "share_pair", "card_upload", "note", "events", "version",
] as const;
/** What failed (app_error.code). */
export const APP_ERROR_CODES = [
  "timeout", "offline", "server_error", "bad_answer", "share_failed", "upload_failed", "save_failed", "version_blocked",
  // The daily note: the phone could not get a push token (iPhone: no APNs address in time).
  "no_push_token",
] as const;

/** Event kinds that must never be stored with the account id. */
export const UNLINKED_KINDS = new Set(["app_error"]);

/** Every event the app may send, with its allowed fields. Opens, note taps, tab taps and waits are
 *  logged by the refresh function itself (0008). */
export const EVENT_RULES: Record<string, Record<string, Rule>> = {
  // Once per app start: which build is in use.
  client: { platform: e("android", "ios"), version: e(...versionList()) },
  // Once per install (v0.9.7): where it came from. `via` is the kind of channel; the labels are the
  // ones our links and ads put in the install link (sitara.today/get, utm_* on Play). Never an
  // invite's code or sender. `gclid` only says a Google Ads click id was present, never its value.
  install: {
    platform: e("android", "ios"), via: e("invite", "link", "campaign", "store", "unknown"),
    source: slug, medium: slug, campaign: slug, content: slug, gclid: bool,
  },
  // Onboarding: the furthest step reached, and whether the birth time was known.
  onboard_step: { step: e("intro", "name", "dob", "time", "place", "city", "consent", "reveal", "home"), time: e("exact", "range", "unknown") },
  // How far down a day's reading the person scrolled, once per section per day.
  read_depth: { section: e("hours", "parts", "areas", "small", "why", "ask", "people", "end"), day: DAY },
  why_open: { day: DAY },
  planet_tap: { planet: e("Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu") },
  // People added on this phone: counts only, never who.
  people_count: { count: int(0, 50), with_time: int(0, 50), on_today: int(0, 2) },
  person_added: { time: e("exact", "range", "unknown") },
  person_removed: {},
  person_view: { day: DAY },
  person_today: { on: bool },
  // Sharing and invites.
  share_menu: {},
  // Today's card, or (1.0.3) the "You and Riya" card with its day.
  share_card: { what: e("today", "pair"), day: DAY },
  invite_sent: { story: e("birth_time", "new"), with_hour: bool },
  // The good wish. `ids` are line ids from the bank (wishlines.ts), never text.
  wish_shown: { mode: e("person", "open"), ids: { type: "ids" } },
  wish_remind: {},
  wish_skip: {},
  wish_compose: { from: e("card", "menu", "person") },
  wish_sent: { from: e("card", "menu", "person"), in_hour: bool, starter: bool, edited: bool },
  // Coming-soon doors: taps and the chosen answer (an option id, never typed text).
  fake_door: { door: e("muhurat", "pair_deep", "compatibility", "ask_sitara"), answer: e(...answerList()), notify: bool },
  ask_sent: {},
  // The daily note ask.
  // 1.0.5: "hour" (When my good hour starts) and "time" (At a time I pick) are the new card's yes.
  note_prompt: { result: e("yes", "hour", "time", "later", "granted", "denied") },
  // A fault on the phone (error plan, 6 Dec 2026). NOT linked to the person: the events function
  // stores these in ops_events without the account id (0010_errors.sql). Codes and places only.
  app_error: {
    where: e(...APP_ERROR_WHERE), code: e(...APP_ERROR_CODES),
    platform: e("android", "ios"), version: e(...versionList()), os_major: int(1, 99), wait_s: int(0, 600),
  },
};

function versionList(): string[] {
  // 0.9.0 to 0.19.99 and 1.0.0 to 1.9.99 written out as an allowlist, so the field stays an enum.
  const out: string[] = [];
  for (let minor = 9; minor <= 19; minor++) for (let p = 0; p <= 99; p++) out.push(`0.${minor}.${p}`);
  for (let minor = 0; minor <= 9; minor++) for (let p = 0; p <= 99; p++) out.push(`1.${minor}.${p}`);
  return out;
}

function answerList(): string[] {
  // Option ids of the coming-soon questions (home_widgets.dart, showFakeDoorSheet), plus "other".
  const out = ["other"];
  for (let i = 0; i < 12; i++) out.push(`opt${i}`);
  return out;
}

export interface CleanEvent { kind: string; props: Record<string, unknown> }

/** Keeps only valid events and fields. Unknown kinds are dropped; unknown or bad fields are dropped
 *  from an event that is otherwise kept. At most `max` events per call. */
export function cleanEvents(input: unknown, max = 50): CleanEvent[] {
  if (!Array.isArray(input)) return [];
  const out: CleanEvent[] = [];
  for (const raw of input.slice(0, max)) {
    if (!raw || typeof raw !== "object") continue;
    // deno-lint-ignore no-explicit-any
    const { kind, props } = raw as any;
    const rules = typeof kind === "string" ? EVENT_RULES[kind] : undefined;
    if (!rules) continue;
    const clean: Record<string, unknown> = {};
    for (const [k, rule] of Object.entries(rules)) {
      const v = props?.[k];
      if (v === undefined || v === null) continue;
      if (rule.type === "enum" && typeof v === "string" && rule.values.includes(v)) clean[k] = v;
      else if (rule.type === "int" && Number.isInteger(v) && v >= rule.min && v <= rule.max) clean[k] = v;
      else if (rule.type === "bool" && typeof v === "boolean") clean[k] = v;
      else if (rule.type === "slug" && typeof v === "string" && SLUG.test(v)) clean[k] = v;
      else if (rule.type === "ids" && Array.isArray(v)) {
        const ids = v.filter((x) => typeof x === "string" && WISH_IDS.has(x)).slice(0, 12);
        if (ids.length) clean[k] = ids;
      }
    }
    out.push({ kind, props: clean });
  }
  return out;
}
