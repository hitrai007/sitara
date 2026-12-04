// Day facts against the Swiss-generated mocks (5 people x 7 days, 1 to 7 Dec 2026).

import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { buildDaily } from "../src/daily.ts";

const dir = new URL("./fixtures/mocks/", import.meta.url);
const read = (f: string) => JSON.parse(readFileSync(new URL(f, dir), "utf8"));
const dailies = readdirSync(dir).filter((f) => f.startsWith("daily_"));
const secs = (a: string, b: string) => Math.abs(Date.parse(a) - Date.parse(b)) / 1000;

const worst: Record<string, number> = {};
const note = (k: string, v: number) => (worst[k] = Math.max(worst[k] ?? 0, v));

test("day facts match the Swiss mocks", () => {
  assert.equal(dailies.length, 35);
  for (const f of dailies) {
    const mock = read(f);
    const natal = read(`natal_${mock.user_id}.json`);
    const ours: any = buildDaily(natal, mock.date, mock.city);
    const id = `${mock.user_id} ${mock.date}`;

    for (const k of ["sunrise", "sunset", "next_sunrise"]) {
      const s = secs(ours.sun[k], mock.sun[k]); note(k, s);
      assert.ok(s <= 60, `${id} ${k} off by ${s}s`);
    }
    for (const k of ["vara", "tithi", "tithi_index", "paksha", "yoga", "karana", "moon_nakshatra", "moon_nakshatra_lord", "moon_sign"]) {
      assert.equal(ours.panchang[k], mock.panchang[k], `${id} ${k}`);
    }
    for (const k of ["moon_nakshatra_ends", "moon_sign_changes_at"]) {
      if (mock.panchang[k] === null) { assert.equal(ours.panchang[k], null, `${id} ${k}`); continue; }
      const s = secs(ours.panchang[k], mock.panchang[k]); note(k, s);
      assert.ok(s <= 30, `${id} ${k} off by ${s}s`);
    }
    for (const k of ["rahu_kaal", "yamaganda", "gulika", "abhijit"]) {
      const s = Math.max(secs(ours.windows[k].start, mock.windows[k].start), secs(ours.windows[k].end, mock.windows[k].end));
      note(k, s);
      assert.ok(s <= 60, `${id} ${k} off by ${s}s`);
    }
    for (const k of ["hora", "choghadiya"]) {
      assert.equal(ours.windows[k].length, mock.windows[k].length);
      ours.windows[k].forEach((w: any, i: number) => {
        const mw = mock.windows[k][i];
        assert.equal(w.lord ?? w.name, mw.lord ?? mw.name, `${id} ${k} ${i}`);
        assert.ok(secs(w.start, mw.start) <= 60, `${id} ${k} ${i} start`);
      });
    }
    for (const [p, t] of Object.entries<any>(mock.transits)) {
      assert.equal(ours.transits[p].sign, t.sign, `${id} ${p}`);
      assert.equal(ours.transits[p].nakshatra, t.nakshatra, `${id} ${p}`);
      assert.equal(ours.transits[p].retro, t.retro, `${id} ${p} retro`);
    }
    assert.deepEqual(ours.current_dasha, mock.current_dasha, `${id} dasha`);
    assert.deepEqual(ours.personal, mock.personal, `${id} personal`);
  }
  console.log("worst differences (seconds):", JSON.stringify(worst));
});
