// Email alerts for silent failures (approved by Hitesh 4 Dec 2026). Sent through Resend
// (resend.com, free tier) from alerts@sitara.today to ALERT_EMAIL (hello@sitara.today, which
// forwards to the project Gmail). Each problem key is sent at most once per UTC day.
// Secrets: RESEND_API_KEY, ALERT_EMAIL. Without RESEND_API_KEY alerts are only logged.

import type { SupabaseClient } from "@supabase/supabase-js";
import type { Problem } from "./engine/server/alerts.ts";

export async function sendAlerts(db: SupabaseClient, problems: Problem[]) {
  const key = Deno.env.get("RESEND_API_KEY");
  const to = Deno.env.get("ALERT_EMAIL") ?? "hello@sitara.today";
  const day = new Date().toISOString().slice(0, 10);
  for (const p of problems) {
    // Claim the (key, day) row first; if it already exists, this problem was sent today.
    const { error } = await db.from("alerts_sent").insert({ key: p.key, day });
    if (error) continue;
    console.log(`ALERT ${p.key}: ${p.text}`);
    if (!key) continue;
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        from: "Sitara alerts <alerts@sitara.today>", to: [to],
        subject: `Sitara engine: ${p.key.replace(/_/g, " ")}`,
        text: `${p.text}\n\nWhere to look: Supabase, Table Editor, engine_runs (and Edge Functions logs). Guide: docs/ENGINE.md section 11, step 5.`,
      }),
    });
    if (!res.ok) console.log(`alert email failed: ${res.status} ${await res.text()}`);
  }
}
