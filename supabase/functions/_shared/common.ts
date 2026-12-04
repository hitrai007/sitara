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
  consent_at: string | null; natal: unknown | null;
}

/** The 7 days of memory before `date`, oldest first. */
export async function loadMemory(db: SupabaseClient, uid: string, date: string): Promise<DayMemory[]> {
  const { data, error } = await db.from("reading_memory").select("date, good_for, lines_used")
    .eq("user_id", uid).gte("date", addDays(date, -7)).lt("date", date).order("date");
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
  return makeReading(p.natal, p.city, date, p.first_name, memory, prev);
}

/** Saves a reading and its memory row. */
// deno-lint-ignore no-explicit-any
export async function save(db: SupabaseClient, uid: string, date: string, reading: any, status: "template" | "written", writer: unknown, memory?: DayMemory) {
  const r = await db.from("readings").upsert({ user_id: uid, date, reading, status, writer, updated_at: new Date().toISOString() });
  if (r.error) throw r.error;
  if (memory) {
    const m = await db.from("reading_memory").upsert({ user_id: uid, date, good_for: memory.good_for, lines_used: memory.lines_used });
    if (m.error) throw m.error;
  }
}

/** Writes one reading now with a live call (first reading, edits, batch retries). Always saves a
 *  reading: the AI version if it passes the validator, otherwise the template. */
export async function writeLive(db: SupabaseClient, client: Anthropic, p: ProfileRow, date: string) {
  const { reading, brief, memory } = await prepare(db, p, date);
  const res = await writeReading(client, brief, reading, p.first_name);
  await save(db, p.user_id, date, res.reading, res.meta.fallback ? "template" : "written", res.meta, memory);
  return res.meta;
}
