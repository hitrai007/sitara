// Health checks for the server (step 5): turn the state of the nightly runs into a short list of
// problems worth an email. Pure: no Supabase, no network, so it is tested under Node. The collect
// function runs these every 15 minutes and sends at most one email per problem per day.

export interface RunRow {
  status: "submitted" | "collected" | "failed" | "nothing_due";
  requested: number;
  kept_template: number;
  started_at: string;
  notes?: unknown;
}

export interface Problem {
  /** Stable key, used to send each problem at most once a day. */
  key: string;
  text: string;
}

const H = 3600e3;

/** `runs`: nightly runs from the last 30 hours. `people`: profiles with a chart. `lastWritten`: the
 *  latest time any reading was saved with status "written", or null. */
export function findProblems(runs: RunRow[], now: Date, people: number, lastWritten: string | null): Problem[] {
  const out: Problem[] = [];
  const t = now.getTime();
  const recent = runs.filter((r) => t - Date.parse(r.started_at) <= 24 * H);

  const failed = recent.filter((r) => r.status === "failed");
  if (failed.length) {
    out.push({ key: "batch_failed", text: `${failed.length} nightly run(s) in the last 24 hours could not send their batch to the AI writer. Everyone affected got the template reading. Check the Anthropic key and balance, then engine_runs.notes.` });
  }
  const slow = runs.filter((r) => r.status === "submitted" && t - Date.parse(r.started_at) > 6 * H);
  if (slow.length) {
    out.push({ key: "batch_slow", text: `${slow.length} batch(es) sent over 6 hours ago have not finished. Readings stay on the template until they do.` });
  }
  const done = recent.filter((r) => r.status === "collected" && r.requested > 0);
  const req = done.reduce((s, r) => s + r.requested, 0), kept = done.reduce((s, r) => s + r.kept_template, 0);
  if (req > 0 && kept > Math.max(1, req * 0.1)) {
    out.push({ key: "fallback_rate", text: `${kept} of ${req} readings in the last 24 hours (${Math.round((kept / req) * 100)}%) kept the template because the AI version failed the checks. Over 10% suggests a prompt or model problem.` });
  }
  if (people > 0 && (!lastWritten || t - Date.parse(lastWritten) > 26 * H)) {
    out.push({ key: "nothing_written", text: `No AI-written reading has been saved in the last 26 hours, though ${people} people have charts. Check that the pg_cron jobs and the nightly function are running.` });
  }
  return out;
}

/** A live writer call that failed on the API itself (key revoked, no credit, outage), from the
 *  writer's problems list ("API error 401" and the like). */
export function apiProblem(problems: string[][]): Problem | null {
  const msg = problems.flat().find((p) => /^API error/.test(p));
  return msg ? { key: "api_error", text: `A live AI writer call failed: ${msg}. 401 or 403 means the key is wrong or revoked; 402 or a billing message means the balance is empty; 5xx or 529 means Anthropic is having trouble. Readings fall back to the template meanwhile.` } : null;
}
