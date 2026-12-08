// Regenerates reading fixtures from the chart mocks with the TypeScript engine.
// Use after an intentional rules or copy change: review the diff, then commit the new fixtures.
// Run: node scripts/make_readings.ts [out=test/fixtures/readings]

import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { buildReadings } from "../src/reading.ts";

const src = new URL("../test/fixtures/mocks/", import.meta.url);
const out = process.argv[2] ?? new URL("../test/fixtures/readings/", import.meta.url).pathname;
const NAMES: Record<string, string> = { u_asha: "Asha", u_rohan: "Rohan", u_meera: "Meera", u_james: "James", u_priya: "Priya" };
const read = (f: string) => JSON.parse(readFileSync(new URL(f, src), "utf8"));
mkdirSync(out, { recursive: true });
let n = 0;
for (const uid of Object.keys(NAMES)) {
  const files = readdirSync(src).filter((f) => f.startsWith(`daily_${uid}_`)).sort();
  // The fixtures freeze rules v1 (the approved mocks); v2 output is compared in scripts/compare_engines.ts.
  for (const r of buildReadings(read(`natal_${uid}.json`), files.map(read), NAMES[uid], null, [], [], {}, { rules: "v1" })) {
    writeFileSync(`${out}/reading_${uid}_${r.date}.json`, JSON.stringify(r, null, 1) + "\n");
    n++;
  }
}
console.log(`wrote ${n} readings to ${out}`);
