// The install event (v0.9.7): where an install came from, labels only.
import { test } from "node:test";
import assert from "node:assert/strict";
import { cleanEvents, UNLINKED_KINDS } from "../src/server/events.ts";

test("install keeps channel labels and drops anything that could be a name or a sentence", () => {
  const [e] = cleanEvents([{ kind: "install", props: {
    platform: "android", via: "campaign", source: "instagram", medium: "paid_social", campaign: "dec-launch",
    content: "reel-1", gclid: true, from: "Riya", code: "abcd2345efgh",
  } }]);
  assert.deepEqual(e.props, {
    platform: "android", via: "campaign", source: "instagram", medium: "paid_social", campaign: "dec-launch",
    content: "reel-1", gclid: true,
  });
  const [bad] = cleanEvents([{ kind: "install", props: {
    via: "friend", source: "Riya Sharma", medium: "x".repeat(41), campaign: "{\"a\":1}", content: "ok.label",
  } }]);
  assert.deepEqual(bad.props, { content: "ok.label" });
  assert.ok(!UNLINKED_KINDS.has("install")); // counted per person, so sources can be compared by who stays
});
