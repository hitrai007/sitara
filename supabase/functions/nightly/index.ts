// nightly: run by pg_cron at 5 minutes past every hour (supabase/0005_schedules.sql). Finds people
// whose city has just reached 6pm and who opened the app recently (last 3 days, or last 7 with the
// daily note on; batchEligible), and sends tomorrow's reading for each to the AI writer in one
// Message Batch (half price). Nothing is saved yet: a reading is written once and never changed
// (Hitesh, 5 Dec 2026), so collect saves the AI version when it is ready, unless the person opened
// the Tomorrow tab first and got a live one. The template each request was built from is kept in
// pending_readings, so collect checks the answer against the same draft.
// Deploy with --no-verify-jwt: it checks the cron secret instead.

import { admin, anthropic, fromCron, json, prepare, type ProfileRow } from "../_shared/common.ts";
import { batchEligible, newRequestId, nightlyDue } from "../_shared/engine/server/day.ts";
import { writerParams } from "../_shared/engine/writer/writer.ts";
import { sendAlerts } from "../_shared/alert.ts";

Deno.serve(async (req) => {
  if (!fromCron(req)) return json({ error: "forbidden" }, 403);
  const db = admin();
  const now = new Date();
  const since = new Date(now.getTime() - 7 * 86400e3).toISOString();
  const profiles: ProfileRow[] = [];
  for (let from = 0; ; from += 1000) {
    const { data, error } = await db.from("profiles").select("*").not("natal", "is", null).not("consent_at", "is", null)
      .gte("last_open_at", since).range(from, from + 999);
    if (error) return json({ error: error.message }, 500);
    profiles.push(...(data as ProfileRow[]));
    if (!data || data.length < 1000) break;
  }
  // Due this hour (6pm in their city), recently active, and tomorrow not written yet.
  const due: { p: ProfileRow; date: string }[] = [];
  for (const p of profiles) {
    const date = nightlyDue(p.city.tz, now, true);
    if (!date || !batchEligible(p, now)) continue;
    const { data } = await db.from("readings").select("date").eq("user_id", p.user_id).eq("date", date).maybeSingle();
    if (data) continue;
    due.push({ p, date });
  }
  if (!due.length) return json({ ok: true, due: 0 });

  const { data: run, error: re } = await db.from("engine_runs").insert({ kind: "nightly", status: "submitted" }).select("id").single();
  if (re) return json({ error: re.message }, 500);
  const requests = [];
  const pending = [];
  const failed: string[] = [];
  for (const { p, date } of due) {
    try {
      const { reading, brief, memory } = await prepare(db, p, date);
      const id = newRequestId();
      pending.push({ request_id: id, run_id: run.id, user_id: p.user_id, date, reading, memory });
      // Plain JSON (the zod helper carries a parse function that must not be sent).
      requests.push({ custom_id: id, params: JSON.parse(JSON.stringify(writerParams(brief, reading))) });
    } catch (e) {
      failed.push(`${p.user_id} ${date}: ${String(e)}`);
    }
  }
  let batchId: string | null = null;
  if (requests.length) {
    const pe = await db.from("pending_readings").insert(pending);
    if (pe.error) failed.push(`pending: ${pe.error.message}`);
    else {
      try {
        const batch = await anthropic().messages.batches.create({ requests });
        batchId = batch.id;
      } catch (e) {
        failed.push(`batch create: ${String(e)}`);
        await db.from("pending_readings").delete().eq("run_id", run.id);
        await sendAlerts(db, [{ key: "batch_failed", text: `The nightly batch for ${requests.length} readings could not be sent: ${String(e)}. Those people get tomorrow written live when they open it instead. Check the Anthropic key and balance.` }]);
      }
    }
  }
  await db.from("engine_runs").update({
    batch_id: batchId, requested: requests.length, status: batchId ? "submitted" : "failed",
    notes: failed.length ? { failed } : null,
  }).eq("id", run.id);
  return json({ ok: true, due: due.length, requested: requests.length, batch: batchId, failed: failed.length });
});
