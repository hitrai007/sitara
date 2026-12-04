// Blind test: the same 35 mock days written by Claude Haiku 5.5 and Claude Sonnet 5.5. Writes a page
// that shows each day's two versions as A and B in random order, plus a separate key and a stats
// file (rules broken, fallbacks, tokens, cost). Hitesh picks the better version per day without
// knowing which model wrote it; the key is opened only afterwards.
//
// Needs ANTHROPIC_API_KEY. Cost: about 35 x 2 calls, well under US$1 in total.
// Run: node scripts/blindtest.ts [outDir=/mnt/project-files/engine/blindtest]

import Anthropic from "@anthropic-ai/sdk";
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { scoreDay, type PrevDay } from "../src/rules.ts";
import { renderReading } from "../src/reading.ts";
import { writeReading } from "../src/writer/writer.ts";
import { pickIndex } from "../src/rules.ts";

const MODELS = [
  { id: "claude-haiku-5-5", inPerM: 0.10, outPerM: 0.50 },
  { id: "claude-sonnet-5-5", inPerM: 2.00, outPerM: 10.00 },
];
const out = process.argv[2] ?? "/mnt/project-files/engine/blindtest";
const src = new URL("../test/fixtures/mocks/", import.meta.url);
const read = (f: string) => JSON.parse(readFileSync(new URL(f, src), "utf8"));
const NAMES: Record<string, string> = { u_asha: "Asha", u_rohan: "Rohan", u_meera: "Meera", u_james: "James", u_priya: "Priya" };

if (!process.env.ANTHROPIC_API_KEY && !process.env.ANTHROPIC_AUTH_TOKEN) {
  console.error("No ANTHROPIC_API_KEY set. Add it to the environment first (docs/ENGINE.md section 11, step 4).");
  process.exit(1);
}
const client = new Anthropic();
// deno-lint-ignore no-explicit-any
const rows: any[] = [];
const stats = Object.fromEntries(MODELS.map((m) => [m.id, { calls: 0, retries: 0, fallbacks: 0, input: 0, output: 0, problems: [] as string[] }]));

for (const uid of Object.keys(NAMES)) {
  const natal = read(`natal_${uid}.json`);
  const files = readdirSync(src).filter((f) => f.startsWith(`daily_${uid}_`)).sort();
  let prev: PrevDay | null = null, prevReading = null;
  const recent: string[] = [];
  const recentLines: string[][] = [];
  for (const f of files) {
    const daily = read(f);
    const brief = scoreDay(natal, daily, prev);
    if (brief.suits) recent.push(brief.suits);
    const template = renderReading(brief, NAMES[uid], prevReading, { recent: recentLines.slice(-7).flat() });
    recentLines.push(template.lines_used);
    const versions = await Promise.all(MODELS.map((m) => writeReading(client, brief, template, NAMES[uid], m.id)));
    versions.forEach((v, i) => {
      const s = stats[MODELS[i].id];
      s.calls += v.meta.attempts; s.retries += v.meta.attempts - 1; s.fallbacks += v.meta.fallback ? 1 : 0;
      s.input += v.meta.input_tokens; s.output += v.meta.output_tokens;
      s.problems.push(...v.meta.problems.flat().map((p) => `${uid} ${daily.date}: ${p}`));
    });
    const flip = pickIndex(2, "blind", uid, daily.date) === 1;
    rows.push({ uid, date: daily.date, template, a: versions[flip ? 1 : 0], b: versions[flip ? 0 : 1], a_model: MODELS[flip ? 1 : 0].id });
    prev = { headline_area: brief.headline_area, hard: brief.hard, tone: brief.tone, recent_suits: recent.slice(-7) };
    prevReading = template;
    console.log(`${uid} ${daily.date} done`);
  }
}

const esc = (s: string) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;");
// deno-lint-ignore no-explicit-any
const block = (r: any) => {
  const h = r.home;
  return `<p class="h">${esc(h.headline)}</p><p>${esc(h.summary)}</p><p class="n">Push: ${esc(r.notification)}</p>` +
    `<p class="s">During: ${esc(h.headlines.during)}<br>After: ${esc(h.headlines.after)}</p>` +
    h.parts.map((p: { name: string; line: string }) => `<p class="s"><b>${esc(p.name)}</b> ${esc(p.line)}</p>`).join("") +
    h.areas_now.map((a: { name: string; text: string }) => `<p class="s"><b>${esc(a.name)}</b> ${esc(a.text)}</p>`).join("");
};
const page = `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Writer blind test</title><style>body{font:16px/1.5 system-ui;margin:16px;max-width:900px}section{border-top:1px solid #ccc;padding:12px 0}
.g{display:grid;grid-template-columns:1fr 1fr;gap:16px}@media(max-width:640px){.g{grid-template-columns:1fr}}.h{font-size:19px;font-weight:600}.n{color:#555}.s{font-size:14px;margin:4px 0}</style>
<h1>Writer blind test</h1><p>For each day, note A or B for the version that sounds more like Sitara. The key is in key.json; open it only after you have picked.</p>
${rows.map((r, i) => `<section><h2>${i + 1}. ${NAMES[r.uid]}, ${r.date}</h2><div class="g"><div><h3>A</h3>${block(r.a.reading)}</div><div><h3>B</h3>${block(r.b.reading)}</div></div></section>`).join("\n")}`;

mkdirSync(out, { recursive: true });
writeFileSync(`${out}/blindtest.html`, page);
writeFileSync(`${out}/key.json`, JSON.stringify(rows.map((r, i) => ({ n: i + 1, user: r.uid, date: r.date, A: r.a_model })), null, 1));
const cost = Object.fromEntries(MODELS.map((m) => {
  const s = stats[m.id];
  const usd = (s.input * m.inPerM + s.output * m.outPerM) / 1e6;
  return [m.id, { ...s, usd_total: +usd.toFixed(4), usd_per_reading: +(usd / rows.length).toFixed(5), problems: s.problems }];
}));
writeFileSync(`${out}/stats.json`, JSON.stringify(cost, null, 1));
console.log(JSON.stringify(Object.fromEntries(Object.entries(cost).map(([k, v]) => [k, { fallbacks: v.fallbacks, retries: v.retries, usd_per_reading: v.usd_per_reading }]))));
