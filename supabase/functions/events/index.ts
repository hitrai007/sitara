// events: usage events from the app (6 Dec 2026, docs/analytics.md). First party only, into our own
// table engine_events. The app queues events on the phone and sends them in batches (at most 50 a
// call). Only kinds and fields on the whitelist in engine/src/server/events.ts are kept, so names,
// birth details and free text can never be stored. `wish_shown` also adds the shown line ids to
// profiles.wish_seen, so the engine's no-repeat windows count only lines the person actually saw.
// Body (JSON): { events: [{ kind, props }] }. Deploy with JWT verification on (the default).

import { admin, callerId, json } from "../_shared/common.ts";
import { cleanEvents, UNLINKED_KINDS } from "../_shared/engine/server/events.ts";
import { addSeen } from "../_shared/engine/wish.ts";

Deno.serve(async (req) => {
  const db = admin();
  const uid = await callerId(req, db);
  if (!uid) return json({ error: "not signed in" }, 401);
  // deno-lint-ignore no-explicit-any
  let body: any = null;
  try { body = await req.json(); } catch { /* checked below */ }
  const events = cleanEvents(body?.events);
  if (!events.length) return json({ ok: true, kept: 0 });

  // Error reports (app_error) are not linked to the person (error plan decision 1, 6 Dec 2026):
  // they go to ops_events with no account id. Everything else is usage, in engine_events.
  const errs = events.filter((e) => UNLINKED_KINDS.has(e.kind)).map((e) => ({
    source: "app", code: e.props.code ?? "server_error", where_: e.props.where ?? null,
    version: e.props.version ?? null, platform: e.props.platform ?? null,
    os: e.props.os_major == null ? null : String(e.props.os_major), wait_s: e.props.wait_s ?? null,
  })).filter((r) => typeof r.code === "string");
  if (errs.length) {
    const r = await db.from("ops_events").insert(errs);
    if (r.error) console.error("ops_events", r.error.message);
  }
  const rows = events.filter((e) => !UNLINKED_KINDS.has(e.kind)).map((e) => ({ user_id: uid, kind: e.kind, props: e.props }));
  if (rows.length) {
    const ins = await db.from("engine_events").insert(rows);
    if (ins.error) return json({ error: ins.error.message }, 500);
  }

  const shown = events.filter((e) => e.kind === "wish_shown").flatMap((e) => (e.props.ids as string[] | undefined) ?? []);
  if (shown.length) {
    const { data: p } = await db.from("profiles").select("wish_seen").eq("user_id", uid).maybeSingle();
    if (p) {
      const u = await db.from("profiles").update({ wish_seen: addSeen(p.wish_seen ?? [], shown) }).eq("user_id", uid);
      if (u.error) console.error("wish_seen", u.error.message);
    }
  }
  return json({ ok: true, kept: rows.length + errs.length });
});
