// Error plan (6 Dec 2026): app error reports and the new alert checks, without Supabase.

import { test } from "node:test";
import assert from "node:assert/strict";
import { cleanEvents, UNLINKED_KINDS } from "../src/server/events.ts";
import { noteProblem, opsProblems } from "../src/server/alerts.ts";

test("app_error keeps only fixed codes and places, never free text, and is unlinked", () => {
  const [e] = cleanEvents([{ kind: "app_error", props: {
    where: "today", code: "timeout", platform: "ios", version: "0.9.6", os_major: 26, wait_s: 20,
    message: "Riya born 1990-01-01", name: "Riya",
  } }]);
  assert.deepEqual(e.props, { where: "today", code: "timeout", platform: "ios", version: "0.9.6", os_major: 26, wait_s: 20 });
  const [bad] = cleanEvents([{ kind: "app_error", props: { where: "Riya's day", code: "SocketException: host x" } }]);
  assert.deepEqual(bad.props, {});
  assert.ok(UNLINKED_KINDS.has("app_error"));
});

test("ops alerts fire only past their thresholds", () => {
  assert.deepEqual(opsProblems({}), []);
  assert.deepEqual(opsProblems({ server15m: 4, slow1h: 4, topAppError: { code: "offline", where: "today", n: 19 } }), []);
  const keys = opsProblems({
    server15m: 5, slow1h: 5, topAppError: { code: "timeout", where: "person", n: 20 },
    db: { used: 420e6, limit: 500e6 }, storage: { used: 100, limit: 1000 },
  }).map((p) => p.key);
  assert.deepEqual(keys, ["server_errors", "app_error_timeout", "slow_write", "usage_database"]);
});

test("daily note alert: more than 10% of a run and at least 2", () => {
  assert.equal(noteProblem(100, 1, "x"), null);
  assert.equal(noteProblem(100, 10, "x"), null);
  assert.equal(noteProblem(100, 12, "x")?.key, "push_failed");
  assert.equal(noteProblem(0, 2, "x")?.key, "push_failed");
});
