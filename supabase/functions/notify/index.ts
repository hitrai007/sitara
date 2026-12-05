// notify: run by pg_cron every 15 minutes (supabase/0007_push.sql). Sends each phone its daily note
// when the time the person chose arrives in their profile city. The text comes from that day's
// stored reading (pick.ts, noteText), so nothing is written here and no AI is called.
// Deploy with --no-verify-jwt: it checks the cron secret instead.

import { admin, fromCron, json } from "../_shared/common.ts";
import { sendAlerts } from "../_shared/alert.ts";
import { type DeviceRow, dueDate, noteText } from "./pick.ts";
import { sendNote, serviceAccount } from "./fcm.ts";

Deno.serve(async (req) => {
  if (!fromCron(req)) return json({ error: "forbidden" }, 403);
  const sa = serviceAccount();
  if (!sa) return json({ ok: true, skipped: "FCM_SERVICE_ACCOUNT not set" });
  const db = admin();
  const now = new Date();

  const devices: DeviceRow[] = [];
  for (let from = 0; ; from += 1000) {
    const { data, error } = await db.from("push_devices").select("*").eq("paused", false).range(from, from + 999);
    if (error) return json({ error: error.message }, 500);
    devices.push(...(data as DeviceRow[]));
    if (!data || data.length < 1000) break;
  }
  if (!devices.length) return json({ ok: true, due: 0 });

  // Each person's city zone, from their profile (the same zone their readings use).
  const ids = [...new Set(devices.map((d) => d.user_id))];
  const zones = new Map<string, string>();
  for (let i = 0; i < ids.length; i += 500) {
    const { data, error } = await db.from("profiles").select("user_id, city").in("user_id", ids.slice(i, i + 500));
    if (error) return json({ error: error.message }, 500);
    for (const p of data ?? []) if (p.city?.tz) zones.set(p.user_id, p.city.tz);
  }

  let sent = 0, gone = 0, noReading = 0;
  const failed: string[] = [];
  for (const d of devices) {
    const tz = zones.get(d.user_id);
    if (!tz) continue; // no profile yet: nothing to say
    const date = dueDate(d, tz, now);
    if (!date) continue;
    const { data: row } = await db.from("readings").select("reading").eq("user_id", d.user_id).eq("date", date).maybeSingle();
    const text = row ? noteText(row.reading, now) : null;
    if (!text) { noReading++; continue; }
    // Mark first, so an error or a slow run can never send the same note twice.
    await db.from("push_devices").update({ last_sent_date: date }).eq("token", d.token);
    const r = await sendNote(sa, d.token, text, date);
    if (r.result === "sent") sent++;
    else if (r.result === "gone") { gone++; await db.from("push_devices").delete().eq("token", d.token); }
    else failed.push(`${d.user_id.slice(0, 8)}: ${r.detail}`);
  }

  if (failed.length && failed.length >= Math.max(3, sent)) {
    await sendAlerts(db, [{ key: "push_failed", text: `${failed.length} daily notes failed to send this run (${sent} sent). First error: ${failed[0]}. Check the FCM_SERVICE_ACCOUNT secret and the Firebase project.` }]);
  }
  if (noReading) console.log(`notify: ${noReading} due with no reading for their date`);
  return json({ ok: true, sent, gone, failed: failed.length, no_reading: noReading });
});
