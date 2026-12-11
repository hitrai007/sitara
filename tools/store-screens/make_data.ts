// Writes the sample data the store screenshots show, with the live engine (no AI, no network):
// today's wording for the made-up people in mocks/, plus the "You and Riya" day for James.
// Run from engine/:  npx tsx ../tools/store-screens/make_data.ts <copy of app/>/assets/mocks
// Riya is mocks/natal_u_priya.json living in London, with a made-up birth time (a joined friend's own
// chart has one, and without it there is no exact hour together).
import { readFileSync, writeFileSync } from "node:fs";
import { addDays, type DayMemory, makeNatal, makeReading, pairDay } from "../../engine/src/server/day.ts";

const out = process.argv[2];
if (!out) throw new Error("usage: make_data.ts <assets/mocks folder of the app copy>");
const LONDON = { name: "London", lat: 51.5074, lon: -0.1278, tz: "Europe/London" };
const DELHI = { name: "Delhi", lat: 28.6139, lon: 77.209, tz: "Asia/Kolkata" };
const natalOf = (id: string, time?: string) => {
  const b = JSON.parse(readFileSync(new URL(`../../mocks/natal_${id}.json`, import.meta.url), "utf8")).birth;
  return makeNatal({ user_id: id, date: b.date, time: time ?? b.time, time_precision: time || b.time ? "exact" : "unknown", range: null, place: b.place });
};
const james = natalOf("u_james"), meera = natalOf("u_meera"), riya = natalOf("u_priya", "06:40");
for (const [id, natal, city, name] of [["u_james", james, LONDON, "James"], ["u_meera", meera, DELHI, "Meera"], ["u_priya", riya, LONDON, "Riya"]] as const) {
  const memory: DayMemory[] = [];
  let prev = null;
  for (let i = 0; i < 7; i++) {
    const date = addDays("2026-12-01", i);
    const r = makeReading(natal, city, date, name, memory, prev);
    memory.push(r.memory);
    prev = r.reading;
    writeFileSync(`${out}/readings/reading_${id}_${date}.json`, JSON.stringify(r.reading, null, 1) + "\n");
  }
}
for (let i = 0; i < 7; i++) {
  const date = addDays("2026-12-01", i);
  const day = (d: string) => { const x = pairDay(james, LONDON, riya, LONDON, d); return { ...x, hour_day: x.hour }; };
  writeFileSync(`${out}/pair_u_james_${date}.json`, JSON.stringify({ today: day(date), tomorrow: day(addDays(date, 1)), their_moon: riya.moon?.sign }, null, 1) + "\n");
}
console.log("wrote sample data to", out);
