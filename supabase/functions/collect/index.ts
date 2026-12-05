// collect: run by pg_cron every 15 minutes. For each submitted batch that has finished, checks every
// AI reading with the validator. A passing one replaces the template; a failing or missing one gets
// a live retry (at most 10 per run, to stay inside the function's time limit), otherwise the
// template stays. Records counts, tokens and cost on the run.
// Deploy with --no-verify-jwt: it checks the cron secret instead.

import { admin, anthropic, fromCron, json, type ProfileRow, save, writeLive } from "../_shared/common.ts";
import { parseCustomId, usd } from "../_shared/engine/server/day.ts";
import { apiProblem, findProblems, type Problem } from "../_shared/engine/server/alerts.ts";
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
    let written = 0, kept = 0, input = 0, output = 0;
    for await (const r of await client.messages.batches.results(run.batch_id)) {
      const m0 = run.notes?.map?.[r.custom_id] as [string, string] | undefined;
      const { user_id, date } = m0 ? { user_id: m0[0], date: m0[1] } : parseCustomId(r.custom_id);
      const { data: row } = await db.from("readings").select("reading").eq("user_id", user_id).eq("date", date).maybeSingle();
      if (!row) continue; // the person deleted their data in the meantime
      let problems: string[] = [`batch result ${r.result.type}`];
      if (r.result.type === "succeeded") {
        const m = r.result.message;
        input += m.usage.input_tokens;
        output += m.usage.output_tokens;
        const text = m.content.find((c) => c.type === "text");
        const res = checkOutput(text && "text" in text ? text.text : "", row.reading);
        if (res.reading) {
          const meta = { model: DEFAULT_MODEL, prompt: WRITER_PROMPT_VERSION, attempts: 1, fallback: false, problems: [[]], input_tokens: m.usage.input_tokens, output_tokens: m.usage.output_tokens, batch: true };
          await save(db, user_id, date, { ...res.reading, writer: meta }, "written", meta);
          written++;
          continue;
        }
        problems = res.problems;
      }
      // Failed the validator, errored or expired: one live retry while the budget lasts.
      if (retriesLeft > 0) {
        retriesLeft--;
        const { data: p } = await db.from("profiles").select("*").eq("user_id", user_id).maybeSingle();
        if (p) {
          const meta = await writeLive(db, client, p as ProfileRow, date);
          const api = apiProblem(meta.problems);
          if (api) alerts.push(api);
          input += meta.input_tokens;
          output += meta.output_tokens;
          if (meta.fallback) kept++; else written++;
          continue;
        }
      }
      kept++;
      console.log(`kept template for ${user_id} ${date}: ${problems.join("; ")}`);
    }
    const cost = usd(DEFAULT_MODEL, input, output, true);
    await db.from("engine_runs").update({
      status: "collected", written, kept_template: kept, input_tokens: input, output_tokens: output,
      usd: cost, finished_at: new Date().toISOString(),
    }).eq("id", run.id);
    report.push({ batch: run.batch_id, written, kept });
  }
  // Health checks every run (every 15 minutes); each problem is emailed at most once a day.
  const since = new Date(Date.now() - 30 * 3600e3).toISOString();
  const [{ data: recentRuns }, { count: people }, { data: last }] = await Promise.all([
    db.from("engine_runs").select("status, requested, kept_template, started_at").eq("kind", "nightly").gte("started_at", since),
    db.from("profiles").select("user_id", { count: "exact", head: true }).not("natal", "is", null),
    db.from("readings").select("updated_at").eq("status", "written").order("updated_at", { ascending: false }).limit(1),
  ]);
  alerts.push(...findProblems(recentRuns ?? [], new Date(), people ?? 0, last?.[0]?.updated_at ?? null));
  await sendAlerts(db, alerts);
  return json({ ok: true, collected: report, alerts: alerts.map((p) => p.key) });
});
