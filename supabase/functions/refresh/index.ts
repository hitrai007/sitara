// refresh: called by the app (signed in) on every open, on a daily note tap, when the Tomorrow tab
// is tapped and after the person edits their details or city. Write on open, never rewrite
// (Hitesh, 5 Dec 2026):
//   - It writes the asked-for day (today, or tomorrow from the Tomorrow tab) with a live AI call,
//     only if that day has no reading yet. First write wins; a reading never changes once written,
//     except after an edit, which deletes today's and later readings first.
//   - It records the open (profiles.last_open_at) and a usage event (engine_events). The nightly
//     batch writes tomorrow ahead only for people who opened recently.
//   - The engine's facts (good hour, feel labels, times; never changed by the writer) come back at
//     once with stream: true, as the first NDJSON line, so the app can show them while it waits.
//   - On a person's first call ever it also writes yesterday, in the background, so the Yesterday
//     tab and check-in work from the first open. Since 1.0.4 it does the same whenever today is opened
//     and yesterday has no reading (a skipped day), so Yesterday is never empty for a returning person.
// Body (JSON, every field optional): { day: "today"|"tomorrow", source: "open"|"note_tap"|"tab"|"edit",
//   wait_ms: number, stream: boolean }. Contract: docs/server-api.md.
// Failures are recorded in ops_events (0010_errors.sql), without the account id.
// Deploy with JWT verification on (the default).

declare const EdgeRuntime: { waitUntil(p: Promise<unknown>): void } | undefined;

import { admin, anthropic, callerId, clearFrom, json, opsEvent, type ProfileRow, WRITE_LIMIT_MS, writeLive } from "../_shared/common.ts";
import { addDays, factsOf, localNow, makeNatal } from "../_shared/engine/server/day.ts";
import { apiProblem } from "../_shared/engine/server/alerts.ts";
import { sendAlerts } from "../_shared/alert.ts";

const SOURCES = new Set(["open", "note_tap", "tab", "edit"]);
const DAY = 86400e3;

Deno.serve(async (req) => {
  const db = admin();
  const uid = await callerId(req, db);
  if (!uid) return json({ error: "not signed in" }, 401);
  // deno-lint-ignore no-explicit-any
  let body: any = {};
  try { body = req.method === "POST" ? await req.json() : {}; } catch { body = {}; }
  const want: "today" | "tomorrow" = body?.day === "tomorrow" ? "tomorrow" : "today";
  const source: string = SOURCES.has(body?.source) ? body.source : "open";
  const waitMs = Number.isFinite(body?.wait_ms) ? Math.max(0, Math.min(600000, Math.round(body.wait_ms))) : null;
  const stream = body?.stream === true;

  const { data: p, error } = await db.from("profiles").select("*").eq("user_id", uid).maybeSingle();
  if (error) return json({ error: error.message }, 500);
  if (!p) return json({ error: "no profile" }, 404);
  if (!p.consent_at) return json({ error: "no consent" }, 403);
  const profile = p as ProfileRow;
  let edited = source === "edit";
  if (!profile.natal) {
    // The chart is cleared when birth details change (0004 trigger), so a missing chart is an edit.
    // deno-lint-ignore no-explicit-any
    profile.natal = makeNatal({ ...(profile.birth as any), user_id: uid });
    const u = await db.from("profiles").update({ natal: profile.natal }).eq("user_id", uid);
    if (u.error) return json({ error: u.error.message }, 500);
    edited = true;
  }

  // Usage: the open itself, and the wait the app measured on its last waited open.
  const now = new Date();
  const events: Record<string, unknown>[] = [];
  if (source === "open" || source === "note_tap") {
    const last = profile.last_open_at ? Date.parse(profile.last_open_at) : null;
    events.push({ user_id: uid, kind: source, days_since_open: last === null ? null : Math.floor((now.getTime() - last) / DAY) });
    await db.from("profiles").update({ last_open_at: now.toISOString() }).eq("user_id", uid);
  } else events.push({ user_id: uid, kind: source });
  if (waitMs !== null) events.push({ user_id: uid, kind: "wait", wait_ms: waitMs });
  const ev = await db.from("engine_events").insert(events);
  if (ev.error) console.error("engine_events", ev.error.message);

  const today = localNow(profile.city.tz).date;
  const date = want === "tomorrow" ? addDays(today, 1) : today;
  // Counted before any clearing: a brand-new person also has no chart yet (so looks like an edit),
  // but has no readings, and gets yesterday backfilled.
  const { count } = await db.from("readings").select("date", { count: "exact", head: true }).eq("user_id", uid);
  const firstCall = !count;
  if (edited && count) {
    try { await clearFrom(db, uid, today); } catch (e) { return json({ error: String(e) }, 500); }
  }
  const client = anthropic();

  const work = async (send: (line: unknown) => void) => {
    // 10 seconds after the facts, the template is sent and kept (error plan, 6 Dec 2026).
    const res = await writeLive(db, client, profile, date, (template) => send({ type: "facts", date, facts: factsOf(template) }), WRITE_LIMIT_MS);
    if (res.meta) {
      const api = apiProblem(res.meta.problems);
      if (api) await sendAlerts(db, [api]);
    }
    const status = res.existed && !res.meta ? "existing" : res.status;
    send({ type: "reading", date, status, reading: res.reading });
    // Yesterday too, after the answer, so it never delays today: on the first call ever (D84), and
    // since 1.0.4 whenever an open of today finds yesterday missing (the person skipped a day, so it
    // was never written; Hitesh, 11 Dec 2026). Never rewrites one that exists (first write wins).
    let missed = false;
    if (!firstCall && want !== "tomorrow") {
      const y = await db.from("readings").select("date").eq("user_id", uid).eq("date", addDays(today, -1)).maybeSingle();
      missed = !y.error && !y.data;
    }
    if (firstCall || missed) {
      const later = writeLive(db, client, profile, addDays(today, -1)).catch((e) => console.error("yesterday backfill", e));
      if (typeof EdgeRuntime !== "undefined") EdgeRuntime.waitUntil(later);
      else await later;
    }
  };

  if (stream) {
    const enc = new TextEncoder();
    const body = new ReadableStream({
      async start(ctrl) {
        const send = (line: unknown) => ctrl.enqueue(enc.encode(JSON.stringify(line) + "\n"));
        try { await work(send); } catch (e) { await opsEvent(db, "refresh", "server_error", { detail: String(e) }); send({ type: "error", error: String(e) }); }
        ctrl.close();
      },
    });
    return new Response(body, { headers: { "Content-Type": "application/x-ndjson", "Cache-Control": "no-store" } });
  }

  // deno-lint-ignore no-explicit-any
  let facts: unknown = null, out: any = null;
  try {
    // deno-lint-ignore no-explicit-any
    await work((line: any) => { if (line.type === "facts") facts = line.facts; else out = line; });
  } catch (e) {
    await opsEvent(db, "refresh", "server_error", { detail: String(e) });
    return json({ error: String(e) }, 500);
  }
  return json({ ok: true, date, status: out.status, facts: facts ?? factsOf(out.reading), reading: out.reading, written: [date] });
});
