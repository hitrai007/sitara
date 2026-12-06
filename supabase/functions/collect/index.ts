// collect: run by pg_cron every 15 minutes. For each submitted batch that has finished, checks every
// AI reading against the template it was built from (pending_readings) with the validator. A reading
// is written once and never changed (Hitesh, 5 Dec 2026): if the person already got that day live
// (they opened the Tomorrow tab first), the batch answer is dropped. A passing answer is saved; a
// failing or missing one gets a live retry (at most 10 per run, to stay inside the function's time
// limit), otherwise the template is saved as the final reading. Records counts, tokens and cost.
// Deploy with --no-verify-jwt: it checks the cron secret instead.

import { admin, anthropic, fromCron, json, type ProfileRow, saveIfAbsent, storedReading, writeLive } from "../_shared/common.ts";
import { usd } from "../_shared/engine/server/day.ts";
import { apiProblem, findProblems, opsProblems, type Problem } from "../_shared/engine/server/alerts.ts";
import { sendAlerts } from "../_shared/alert.ts";
import { checkOutput, DEFAULT_MODEL } from "../_shared/engine/writer/writer.ts";
import { WRITER_PROMPT_VERSION } from "../_shared/engine/writer/prompt.ts";

const LIVE_RETRIES_PER_RUN = 10;

Deno.serve(async (req) => {
  if (!fromCron(req)) return json({ error: "forbidden" }, 403);
  const db = admin();
  const client = anthropic();
  const { data: runs, error } = await db.from("engine_runs").select("*").eq("status", "submitted").not("batch_id", "is", null);
  if (error) return json({ error: error.message }, 500);
  const report = [];
  let retriesLeft = LIVE_RETRIES_PER_RUN;
  const alerts: Problem[] = [];
  for (const run of runs ?? []) {
    const batch = await client.messages.batches.retrieve(run.batch_id);
    if (batch.processing_status !== "ended") continue;
    let written = 0, kept = 0, skipped = 0, input = 0, output = 0, cacheRead = 0, cacheWrite = 0, liveUsd = 0;
    for await (const r of await client.messages.batches.results(run.batch_id)) {
      const { data: pend } = await db.from("pending_readings").select("*").eq("request_id", r.custom_id).maybeSingle();
      if (r.result.type === "succeeded") {
        const u = r.result.message.usage;
        input += u.input_tokens; output += u.output_tokens;
        cacheRead += u.cache_read_input_tokens ?? 0; cacheWrite += u.cache_creation_input_tokens ?? 0;
      }
      // No pending row: the person deleted their data, or the batch predates this version.
      if (!pend) { skipped++; continue; }
      const { user_id, date, reading: template, memory } = pend;
      // Already written live (the Tomorrow tab was opened first): first write wins.
      if (await storedReading(db, user_id, date)) { skipped++; continue; }
      let problems: string[] = [`batch result ${r.result.type}`];
      if (r.result.type === "succeeded") {
        const m = r.result.message;
        const text = m.content.find((c) => c.type === "text");
        const res = checkOutput(text && "text" in text ? text.text : "", template);
        if (res.reading) {
          const meta = {
            model: DEFAULT_MODEL, prompt: WRITER_PROMPT_VERSION, attempts: 1, fallback: false, problems: [[]],
            input_tokens: m.usage.input_tokens, output_tokens: m.usage.output_tokens,
            cache_read_tokens: m.usage.cache_read_input_tokens ?? 0, cache_write_tokens: m.usage.cache_creation_input_tokens ?? 0, batch: true,
          };
          if (await saveIfAbsent(db, user_id, date, { ...res.reading, writer: meta }, "written", meta, memory)) written++;
          else skipped++;
          continue;
        }
        problems = res.problems;
      }
      // Failed the validator, errored or expired: one live retry while the budget lasts.
      if (retriesLeft > 0) {
        retriesLeft--;
        const { data: p } = await db.from("profiles").select("*").eq("user_id", user_id).maybeSingle();
        if (p) {
          const res = await writeLive(db, client, p as ProfileRow, date);
          if (res.meta) {
            const api = apiProblem(res.meta.problems);
            if (api) alerts.push(api);
            liveUsd += usd(DEFAULT_MODEL, res.meta.input_tokens, res.meta.output_tokens, false, res.meta.cache_read_tokens, res.meta.cache_write_tokens);
            if (res.meta.fallback) kept++; else written++;
          } else skipped++;
          continue;
        }
      }
      // Out of retries: the template becomes the final reading for that day.
      if (await saveIfAbsent(db, user_id, date, { ...template, writer: { fallback: true, problems: [problems] } }, "template", { fallback: true, problems: [problems] }, memory)) kept++;
      console.log(`kept template for ${user_id} ${date}: ${problems.join("; ")}`);
    }
    const cost = usd(DEFAULT_MODEL, input, output, true, cacheRead, cacheWrite) + liveUsd;
    await db.from("pending_readings").delete().eq("run_id", run.id);
    await db.from("engine_runs").update({
      status: "collected", written, kept_template: kept, input_tokens: input, output_tokens: output,
      usd: cost, finished_at: new Date().toISOString(),
      notes: { ...(run.notes ?? {}), skipped, cache_read_tokens: cacheRead, cache_write_tokens: cacheWrite },
    }).eq("id", run.id);
    report.push({ batch: run.batch_id, written, kept, skipped });
  }
  // Health checks every run (every 15 minutes); each problem is emailed at most once a day.
  // "People" means recently active ones: inactive people get no readings by design.
  const since = new Date(Date.now() - 30 * 3600e3).toISOString();
  const active = new Date(Date.now() - 3 * 86400e3).toISOString();
  const [{ data: recentRuns }, { count: people }, { data: last }] = await Promise.all([
    db.from("engine_runs").select("status, requested, kept_template, started_at").eq("kind", "nightly").gte("started_at", since),
    db.from("profiles").select("user_id", { count: "exact", head: true }).not("natal", "is", null).gte("last_open_at", active),
    db.from("readings").select("updated_at").eq("status", "written").order("updated_at", { ascending: false }).limit(1),
  ]);
  alerts.push(...findProblems(recentRuns ?? [], new Date(), people ?? 0, last?.[0]?.updated_at ?? null));
  try { alerts.push(...opsProblems(await opsCounts(db))); } catch (e) { console.error("ops checks", String(e)); }
  await sendAlerts(db, alerts);
  return json({ ok: true, collected: report, alerts: alerts.map((p) => p.key) });
});

/** What the error checks need (error plan, 6 Dec 2026): recent failures from ops_events, and
 *  database and storage size against the limits in app_config (0010_errors.sql). */
// deno-lint-ignore no-explicit-any
async function opsCounts(db: any) {
  const t = Date.now();
  const m15 = new Date(t - 15 * 60e3).toISOString(), h1 = new Date(t - 3600e3).toISOString();
  const [srv, slow, app, usage, cfg] = await Promise.all([
    db.from("ops_events").select("id", { count: "exact", head: true }).eq("source", "server")
      .not("code", "in", "(slow_write,writer_failed_checks,note_failed)").gte("at", m15),
    db.from("ops_events").select("id", { count: "exact", head: true }).eq("code", "slow_write").gte("at", h1),
    db.from("ops_events").select("code, where_").eq("source", "app").gte("at", h1).limit(5000),
    db.rpc("ops_usage"),
    db.from("app_config").select("key, value").in("key", ["limit_db_bytes", "limit_storage_bytes"]),
  ]);
  const tally = new Map<string, { code: string; where: string | null; n: number }>();
  for (const r of app.data ?? []) {
    const k = `${r.code}|${r.where_ ?? ""}`;
    const v = tally.get(k) ?? { code: r.code, where: r.where_ ?? null, n: 0 };
    v.n++; tally.set(k, v);
  }
  const top = [...tally.values()].sort((a, b) => b.n - a.n)[0] ?? null;
  const lim = Object.fromEntries((cfg.data ?? []).map((r: { key: string; value: string }) => [r.key, Number(r.value)]));
  const u = Array.isArray(usage.data) ? usage.data[0] : usage.data;
  return {
    server15m: srv.count ?? 0, slow1h: slow.count ?? 0, topAppError: top,
    db: u ? { used: Number(u.db_bytes), limit: lim.limit_db_bytes ?? 0 } : null,
    storage: u ? { used: Number(u.storage_bytes), limit: lim.limit_storage_bytes ?? 0 } : null,
  };
}
