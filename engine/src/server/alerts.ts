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

/** Counts the collect job reads from ops_events and ops_usage() every 15 minutes (error plan,
 *  6 Dec 2026). All optional, so a missing table or limit never stops the other checks. */
export interface OpsCounts {
  /** Server failures (source "server", not slow_write or writer fallbacks) in the last 15 minutes. */
  server15m?: number;
  /** The most frequent app error code in the last hour, and how many times it came. */
  topAppError?: { code: string; where: string | null; n: number } | null;
  /** Slow writes (template sent after 10 seconds) in the last hour. */
  slow1h?: number;
  db?: { used: number; limit: number } | null;
  storage?: { used: number; limit: number } | null;
}

export function opsProblems(c: OpsCounts): Problem[] {
  const out: Problem[] = [];
  if ((c.server15m ?? 0) >= 5) {
    out.push({ key: "server_errors", text: `${c.server15m} server errors in the last 15 minutes. People may be seeing "We could not open today's reading". Look at analytics.errors (source server) and the Edge Functions logs.` });
  }
  if (c.topAppError && c.topAppError.n >= 20) {
    const e = c.topAppError;
    out.push({ key: `app_error_${e.code}`, text: `The app reported "${e.code}"${e.where ? ` at ${e.where}` : ""} ${e.n} times in the last hour. Look at analytics.errors by version and platform to see which build.` });
  }
  if ((c.slow1h ?? 0) >= 5) {
    out.push({ key: "slow_write", text: `${c.slow1h} readings in the last hour waited 10 seconds for the AI writer and got the template instead. Anthropic may be slow or down (status.anthropic.com).` });
  }
  for (const [name, u] of [["database", c.db], ["storage", c.storage]] as const) {
    if (u && u.limit > 0 && u.used >= u.limit * 0.8) {
      out.push({ key: `usage_${name}`, text: `Supabase ${name} is at ${Math.round((u.used / u.limit) * 100)}% of its limit (${Math.round(u.used / 1048576)} of ${Math.round(u.limit / 1048576)} MB). Upgrade the plan or clean up before it fills. Limits live in app_config.` });
    }
  }
  return out;
}

/** Daily notes failing in one notify run: more than 10% of the notes it tried, and at least 2. */
export function noteProblem(sent: number, failed: number, firstError: string | undefined): Problem | null {
  const tried = sent + failed;
  if (failed < 2 || failed <= tried * 0.1) return null;
  return { key: "push_failed", text: `${failed} of ${tried} daily notes failed to send this run. First error: ${firstError ?? "unknown"}. Check the FCM_SERVICE_ACCOUNT secret and the Firebase project.` };
}
