// refresh: called by the app (signed in) after it saves or edits the person's details or city.
// Recomputes the birth chart if it was cleared, then writes today's reading live, and tomorrow's too
// if it is already past 6pm in the person's city (the nightly run for tomorrow has passed).
// On the very first call (no readings yet) it also writes yesterday, so a new person's Yesterday tab
// and "how did yesterday feel" check-in work from the first open (Hitesh, 4 Dec 2026): the template
// version is saved at once (free, keeps the 7-day no-repeat memory in order), then the AI version
// replaces it in the background after the response (about US$0.009, once per person).
// Deploy with JWT verification on (the default).

declare const EdgeRuntime: { waitUntil(p: Promise<unknown>): void } | undefined;

import { admin, anthropic, callerId, json, prepare, type ProfileRow, save, writeLive } from "../_shared/common.ts";
import { addDays, localNow, makeNatal } from "../_shared/engine/server/day.ts";
import { apiProblem } from "../_shared/engine/server/alerts.ts";
import { sendAlerts } from "../_shared/alert.ts";

Deno.serve(async (req) => {
  const db = admin();
  const uid = await callerId(req, db);
  if (!uid) return json({ error: "not signed in" }, 401);
  const { data: p, error } = await db.from("profiles").select("*").eq("user_id", uid).maybeSingle();
  if (error) return json({ error: error.message }, 500);
  if (!p) return json({ error: "no profile" }, 404);
  if (!p.consent_at) return json({ error: "no consent" }, 403);
  const profile = p as ProfileRow;
  if (!profile.natal) {
    // deno-lint-ignore no-explicit-any
    profile.natal = makeNatal({ ...(profile.birth as any), user_id: uid });
    const u = await db.from("profiles").update({ natal: profile.natal }).eq("user_id", uid);
    if (u.error) return json({ error: u.error.message }, 500);
  }
  const client = anthropic();
  const { date, hour } = localNow(profile.city.tz);
  const yday = addDays(date, -1);
  const { count, error: ce } = await db.from("readings").select("date", { count: "exact", head: true }).eq("user_id", uid);
  if (ce) return json({ error: ce.message }, 500);
  const firstCall = !count;
  if (firstCall) {
    const { reading, memory } = await prepare(db, profile, yday);
    await save(db, uid, yday, reading, "template", { model: null, fallback: true, backfill: true }, memory);
  }
  const done: Record<string, unknown> = { [date]: await writeLive(db, client, profile, date) };
  if (hour >= 18) done[addDays(date, 1)] = await writeLive(db, client, profile, addDays(date, 1));
  // deno-lint-ignore no-explicit-any
  const api = Object.values(done).map((m: any) => apiProblem(m.problems)).find(Boolean);
  if (api) await sendAlerts(db, [api]);
  if (firstCall) {
    const later = writeLive(db, client, profile, yday).catch((e) => console.error("yesterday backfill", e));
    if (typeof EdgeRuntime !== "undefined") EdgeRuntime.waitUntil(later);
    else await later;
  }
  return json({ ok: true, written: firstCall ? [yday, ...Object.keys(done)] : Object.keys(done) });
});
