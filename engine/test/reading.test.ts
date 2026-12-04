// Rules v1 + template writer against the approved reading mocks (mocks/readings, made by
// tools/make_readings.py from the same chart mocks). Identical output proves the TypeScript port.

import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { buildReadings } from "../src/reading.ts";

const dir = (d: string) => new URL(`./fixtures/${d}/`, import.meta.url);
const read = (d: string, f: string) => JSON.parse(readFileSync(new URL(f, dir(d)), "utf8"));
const NAMES: Record<string, string> = { u_asha: "Asha", u_rohan: "Rohan", u_meera: "Meera", u_james: "James", u_priya: "Priya" };

test("readings match the approved mocks for 5 people x 7 days", () => {
  let n = 0;
  for (const uid of Object.keys(NAMES)) {
    const natal = read("mocks", `natal_${uid}.json`);
    const files = readdirSync(dir("mocks")).filter((f) => f.startsWith(`daily_${uid}_`)).sort();
    const ours = buildReadings(natal, files.map((f) => read("mocks", f)), NAMES[uid]);
    ours.forEach((r) => {
      const want = read("readings", `reading_${uid}_${r.date}.json`);
      delete want.generator; delete r.generator;
      assert.deepEqual(JSON.parse(JSON.stringify(r)), want, `${uid} ${r.date}`);
      n++;
    });
  }
  assert.equal(n, 35);
});
