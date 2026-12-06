// Shared by the engine's Edge Functions (step 5, D83). Loads and saves rows; all engine logic lives
// in ./engine (a copy of engine/src made by engine/scripts/sync_supabase.sh before deploy).
//
// Secrets (Supabase dashboard, Edge Functions, Secrets): ANTHROPIC_API_KEY (production key, only
// here), CRON_SECRET (any long random string, also stored in the database vault for pg_cron).
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided by Supabase automatically.

import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import Anthropic from "@anthropic-ai/sdk";
import { addDays, type DayMemory, makeReading } from "./engine/server/day.ts";
import { writeReading } from "./engine/writer/writer.ts";

export const admin = () =>
  createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
export const anthropic = () => new Anthropic({ apiKey: Deno.env.get("ANTHROPIC_API_KEY") });

export const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

/** Scheduled functions accept only calls carrying the cron secret (pg_cron sends it). */
export const fromCron = (req: Request) => {
  const s = Deno.env.get("CRON_SECRET");
  return !!s && req.headers.get("x-cron-secret") === s;
};

/** The signed-in user calling a function, from the Authorization header. */
export async function callerId(req: Request, db: SupabaseClient): Promise<string | null> {
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!jwt) return null;
  const { data } = await db.auth.getUser(jwt);
  return data.user?.id ?? null;
}

export interface ProfileRow {
  user_id: string; first_name: string; birth: Record<string, unknown>; city: { name: string; lat: number; lon: number; tz: string };
  consent_at: string | null; natal: unknown | null; last_open_at?: string | null; notes_on?: boolean;
  /** Good wish line ids the person was shown, oldest first (0009, filled by the events function). */
  wish_seen?: string[] | null;
}

/** The 14 days of memory before `date`, oldest first (rotating lines use the last 7; "one small
 *  thing" uses all 14). */
export async function loadMemory(db: SupabaseClient, uid: string, date: string): Promise<DayMemory[]> {
  const { data, error } = await db.from("reading_memory").select("date, good_for, lines_used")
    .eq("user_id", uid).gte("date", addDays(date, -14)).lt("date", date).order("date");
  if (error) throw error;
  return (data ?? []) as DayMemory[];
}

/** The stored reading for the day before `date`, if any. */
export async function loadPrev(db: SupabaseClient, uid: string, date: string) {
  const { data } = await db.from("readings").select("reading").eq("user_id", uid).eq("date", addDays(date, -1)).maybeSingle();
  return data?.reading ?? null;
}

/** Makes one reading from stored rows. Returns the template reading, its DayBrief and the memory row. */
export async function prepare(db: SupabaseClient, p: ProfileRow, date: string) {
  const [memory, prev] = await Promise.all([loadMemory(db, p.user_id, date), loadPrev(db, p.user_id, date)]);
  return makeReading(p.natal, p.city, date, p.first_name, memory, prev, { consent_at: p.consent_at, wish_seen: p.wish_seen ?? [] });
}

/** Saves a reading and its memory row only if no reading exists for that person and date yet.
 *  First write wins: a reading is never changed once written (Hitesh, 5 Dec 2026). Returns true if
 *  this call saved it. The memory row is saved only with the reading that won. */
// deno-lint-ignore no-explicit-any
export async function saveIfAbsent(db: SupabaseClient, uid: string, date: string, reading: any, status: "template" | "written", writer: unknown, memory?: DayMemory) {
  const r = await db.from("readings")
    .upsert({ user_id: uid, date, reading, status, writer, updated_at: new Date().toISOString() }, { onConflict: "user_id,date", ignoreDuplicates: true })
    .select("date");
  if (r.error) throw r.error;
  const won = (r.data ?? []).length > 0;
  if (won && memory) {
    const m = await db.from("reading_memory").upsert({ user_id: uid, date, good_for: memory.good_for, lines_used: memory.lines_used });
    if (m.error) throw m.error;
  }
  return won;
}

/** The stored reading for a person and date, or null. */
export async function storedReading(db: SupabaseClient, uid: string, date: string) {
  const { data, error } = await db.from("readings").select("reading, status").eq("user_id", uid).eq("date", date).maybeSingle();
  if (error) throw error;
  return data as { reading: unknown; status: "template" | "written" } | null;
}

/** Deletes a person's readings and memory from `date` on, after they edit their birth details or
 *  city (the one case where a reading is written again). */
export async function clearFrom(db: SupabaseClient, uid: string, date: string) {
  const a = await db.from("readings").delete().eq("user_id", uid).gte("date", date);
  if (a.error) throw a.error;
  const b = await db.from("reading_memory").delete().eq("user_id", uid).gte("date", date);
  if (b.error) throw b.error;
}

/** How long the app may wait for the AI version after the facts are on screen (Hitesh, 6 Dec 2026,
 *  error plan decision 4). The writer answers in about 2.3 seconds (measured 6 Dec 2026: 1.9 to 2.6
 *  over 20 calls, a retry adds about 2.5), so 10 seconds trips only in an outage or a hang. */
export const WRITE_LIMIT_MS = 10_000;

/** One failure, recorded without any account id or personal detail (0010_errors.sql). Never
 *  throws: diagnostics must not break the thing they describe. */
export async function opsEvent(db: SupabaseClient, fn: string, code: string, extra: { where?: string; wait_s?: number; detail?: string } = {}) {
  try {
    const r = await db.from("ops_events").insert({ source: "server", fn, code, where_: extra.where ?? null, wait_s: extra.wait_s ?? null, detail: extra.detail?.slice(0, 200) ?? null });
    if (r.error) console.error("ops_events", r.error.message);
  } catch (e) {
    console.error("ops_events", String(e));
  }
}

/** Writes one reading now with a live call, unless one already exists. Saves the AI version if it
 *  passes the validator, otherwise the template, and never overwrites. Returns the reading that is
 *  stored afterwards (this one, or the one that got there first), its status and the writer record.
 *  With `limitMs` (the live open, v0.9.6): if the AI version is not ready that long after the
 *  facts, the template is saved and returned instead, and that day stays in template wording,
 *  because a reading never changes once seen. The late AI answer is thrown away. */
export async function writeLive(db: SupabaseClient, client: Anthropic, p: ProfileRow, date: string, onFacts?: (template: unknown) => void, limitMs?: number) {
  const existing = await storedReading(db, p.user_id, date);
  if (existing) return { ...existing, meta: null, existed: true };
  const { reading, brief, memory } = await prepare(db, p, date);
  onFacts?.(reading);
  const writing = writeReading(client, brief, reading);
  let res: Awaited<typeof writing>;
  if (limitMs) {
    let timer: number | undefined;
    const late = new Promise<null>((ok) => { timer = setTimeout(() => ok(null), limitMs); });
    const first = await Promise.race([writing, late]);
    clearTimeout(timer);
    if (first) res = first;
    else {
      writing.catch(() => {}); // finishes in the background; its answer is not used
      const meta = { fallback: true, reason: "slow_write", waited_ms: limitMs, problems: [[`no AI answer within ${limitMs / 1000} s`]] };
      // deno-lint-ignore no-explicit-any
      res = { reading: { ...(reading as any), writer: meta }, meta } as any;
      await opsEvent(db, "refresh", "slow_write", { wait_s: limitMs / 1000 });
    }
  } else res = await writing;
  if (res.meta.fallback && !(res.meta as { reason?: string }).reason) {
    const api = res.meta.problems.flat().some((m) => /^API error/.test(m));
    await opsEvent(db, "writer", api ? "writer_api_error" : "writer_failed_checks", { detail: res.meta.problems.flat().slice(-1)[0] });
  }
  const status = res.meta.fallback ? "template" : "written";
  const won = await saveIfAbsent(db, p.user_id, date, res.reading, status, res.meta, memory);
  if (won) return { reading: res.reading, status, meta: res.meta, existed: false };
  const now = await storedReading(db, p.user_id, date);
  return { ...(now ?? { reading: res.reading, status }), meta: res.meta, existed: true };
}
