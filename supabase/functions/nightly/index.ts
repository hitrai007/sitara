// nightly: run by pg_cron at 5 minutes past every hour (supabase/0005_schedules.sql). Finds people
// whose city has just reached 6pm (or 9pm, if tomorrow's reading is still missing), saves tomorrow's
// template reading for each straight away so a reading always exists, then sends all of them to the
// AI writer in one Message Batch (half price). collect picks up the answers.
// Deploy with --no-verify-jwt: it checks the cron secret instead.

import { admin, anthropic, fromCron, json, prepare, type ProfileRow, save } from "../_shared/common.ts";
import { newRequestId, nightlyDue } from "../_shared/engine/server/day.ts";
import { writerParams } from "../_shared/engine/writer/writer.ts";
import { sendAlerts } from "../_shared/alert.ts";

Deno.serve(async (req) => {
  if (!fromCron(req)) return json({ error: "forbidden" }, 403);
  const db = admin();
  const now = new Date();
  const profiles: ProfileRow[] = [];
  for (let from = 0; ; from += 1000) {
    const { data, error } = await db.from("profiles").select("*").not("natal", "is", null).not("consent_at", "is", null)
      .range(from, from + 999);
    if (error) return json({ error: error.message }, 500);
    profiles.push(...(data as ProfileRow[]));
    if (!data || data.length < 1000) break;
  }
  // Who is due this hour; at 9pm only those still missing tomorrow.
  const due: { p: ProfileRow; date: string }[] = [];
  for (const p of profiles) {
    const date = nightlyDue(p.city.tz, now, false);
    if (!date) continue;
    if (new Intl.DateTimeFormat("en-GB", { timeZone: p.city.tz, hour: "2-digit", hourCycle: "h23" }).format(now) === "21") {
      const { data } = await db.from("readings").select("date").eq("user_id", p.user_id).eq("date", date).maybeSingle();
      if (data) continue;
    }
    due.push({ p, date });
  }
  if (!due.length) return json({ ok: true, due: 0 });

  const requests = [];
  const map: Record<string, [string, string]> = {};
  const failed: string[] = [];
  for (const { p, date } of due) {
    try {
      const { reading, brief, memory } = await prepare(db, p, date);
      await save(db, p.user_id, date, reading, "template", null, memory);
      // Plain JSON (the zod helper carries a parse function that must not be sent).
      const id = newRequestId();
      map[id] = [p.user_id, date];
      requests.push({ custom_id: id, params: JSON.parse(JSON.stringify(writerParams(brief, reading))) });
    } catch (e) {
      failed.push(`${p.user_id} ${date}: ${String(e)}`);
    }
  }
  let batchId: string | null = null;
  if (requests.length) {
    try {
      const batch = await anthropic().messages.batches.create({ requests });
      batchId = batch.id;
    } catch (e) {
      failed.push(`batch create: ${String(e)}`);
      await sendAlerts(db, [{ key: "batch_failed", text: `The nightly batch for ${requests.length} readings could not be sent: ${String(e)}. They keep the template reading. Check the Anthropic key and balance.` }]);
    }
  }
  await db.from("engine_runs").insert({
    kind: "nightly", batch_id: batchId, requested: requests.length, status: batchId ? "submitted" : "failed",
    notes: failed.length ? { map, failed } : { map },
  });
  return json({ ok: true, due: due.length, requested: requests.length, batch: batchId, failed: failed.length });
});
