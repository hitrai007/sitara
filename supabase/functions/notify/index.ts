// notify: run by pg_cron every 15 minutes (supabase/0007_push.sql). Sends each phone its daily note
// when the time the person chose arrives in their profile city, or (note_mode 'hour', 1.0.5,
// supabase/0012_build_105.sql) as that day's good hour starts. The text comes from that day's
// stored reading (pick.ts, noteText), so nothing is written here and no AI is called.
// Deploy with --no-verify-jwt: it checks the cron secret instead.

import { admin, fromCron, json, opsEvent } from "../_shared/common.ts";
import { noteProblem } from "../_shared/engine/server/alerts.ts";
import { sendAlerts } from "../_shared/alert.ts";
import { cityClock, type DeviceRow, dueDate, hourMinutes, noteText } from "./pick.ts";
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
  // Counts per platform for the daily note open rate (v0.9.7, SQL 0011 note_stats). Totals only,
  // never who: one row per UTC day and platform.
  const tally: Record<string, { sent: number; failed: number; gone: number; no_reading: number }> = {};
  const t = (p: string) => (tally[p] ??= { sent: 0, failed: 0, gone: 0, no_reading: 0 });
  for (const d of devices) {
    const tz = zones.get(d.user_id);
    if (!tz) continue; // no profile yet: nothing to say
    let date: string | null;
    // deno-lint-ignore no-explicit-any
    let row: { reading: any } | null = null;
    if (d.note_mode === "hour") {
      // "When my good hour starts" (1.0.5): the time comes from today's reading, so read it first.
      // Skipped quickly when today's note already went or the phone is paused.
      const today = cityClock(tz, now).date;
      if (d.paused || d.last_sent_date === today) continue;
      ({ data: row } = await db.from("readings").select("reading").eq("user_id", d.user_id).eq("date", today).maybeSingle());
      date = dueDate(d, tz, now, hourMinutes(row?.reading));
      if (!date) continue;
    } else {
      date = dueDate(d, tz, now);
      if (!date) continue;
      ({ data: row } = await db.from("readings").select("reading").eq("user_id", d.user_id).eq("date", date).maybeSingle());
    }
    const text = row ? noteText(row.reading, now) : null;
    if (!text) { noReading++; t(d.platform).no_reading++; continue; }
    // Mark first, so an error or a slow run can never send the same note twice.
    await db.from("push_devices").update({ last_sent_date: date }).eq("token", d.token);
    const r = await sendNote(sa, d.token, text, date);
    if (r.result === "sent") { sent++; t(d.platform).sent++; }
    else if (r.result === "gone") {
      gone++; t(d.platform).gone++;
      await db.from("push_devices").delete().eq("token", d.token);
      // The app is gone from that phone. If it was this person's last phone, their note is no longer
      // on: clear notes_on so the counts are true and the nightly batch stops writing tomorrow for
      // them (13 Dec 2026). If they reinstall and say yes again, the app sets it back.
      const { count } = await db.from("push_devices").select("token", { count: "exact", head: true }).eq("user_id", d.user_id);
      if (count === 0) await db.from("profiles").update({ notes_on: false }).eq("user_id", d.user_id);
    }
    else { failed.push(String(r.detail ?? "unknown").slice(0, 120)); t(d.platform).failed++; } // no account id in alerts or ops_events
  }

  for (const [platform, c] of Object.entries(tally)) {
    const { error } = await db.rpc("count_notes", {
      p_platform: platform, p_sent: c.sent, p_failed: c.failed, p_gone: c.gone, p_no_reading: c.no_reading,
    });
    if (error) console.error("note_stats", error.message); // counting never stops a send
  }

  if (failed.length) await opsEvent(db, "notify", "note_failed", { detail: `${failed.length} of ${sent + failed.length}: ${failed[0]}` });
  const p = noteProblem(sent, failed.length, failed[0]);
  if (p) await sendAlerts(db, [p]);
  if (noReading) console.log(`notify: ${noReading} due with no reading for their date`);
  return json({ ok: true, sent, gone, failed: failed.length, no_reading: noReading });
});
