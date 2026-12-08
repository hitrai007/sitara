// Reusable layers that are computed but not wired into readings yet: guna milan and Ashtakavarga.
import { test } from "node:test";
import assert from "node:assert/strict";
import { buildNatal } from "../src/natal.ts";
import { NAK } from "../src/constants.ts";
import { gunaMilan, gunaMilanBothWays, NAK_GANA, NAK_NADI, NAK_YONI, YONI_POINTS, vashyaOf } from "../src/guna.ts";
import { ashtakavargaFromSigns, ashtakavargaOf, BAV, BAV_TOTALS, CONTRIBUTORS, SAV_TOTAL } from "../src/ashtakavarga.ts";

const mid = (nak: number) => nak * NAK + NAK / 2; // middle of a nakshatra, degrees

test("guna tables: yoni symmetric with the seven enemy pairs at 0; 9 nakshatras per gana and per nadi", () => {
  for (let i = 0; i < 14; i++) for (let j = 0; j < 14; j++) assert.equal(YONI_POINTS[i][j], YONI_POINTS[j][i]);
  for (let i = 0; i < 14; i++) assert.equal(YONI_POINTS[i][i], 4);
  const zeros = new Set<string>();
  for (let i = 0; i < 14; i++) for (let j = i + 1; j < 14; j++) if (YONI_POINTS[i][j] === 0) zeros.add(`${i}-${j}`);
  assert.equal(zeros.size, 7); // horse-buffalo, elephant-lion, sheep-monkey, serpent-mongoose, dog-deer, cat-rat, cow-tiger
  assert.equal(NAK_YONI.length, 27);
  for (const g of [0, 1, 2]) assert.equal(NAK_GANA.filter((x) => x === g).length, 9);
  for (const n of [0, 1, 2]) assert.equal(NAK_NADI.filter((x) => x === n).length, 9);
  assert.equal(NAK_NADI[23], 0); // Shatabhisha is Adi
  assert.equal(NAK_NADI[26], 2); // Revati is Antya
});

test("guna: same nakshatra scores the classical 28 of 36 (everything but Nadi)", () => {
  for (const nak of [0, 7, 13, 26]) {
    const r = gunaMilan({ moonLon: mid(nak) }, { moonLon: mid(nak) });
    assert.equal(r.max, 36);
    assert.equal(r.total, 28, `nakshatra ${nak}`);
    assert.equal(r.parts.find((p) => p.name === "Nadi")!.points, 0);
  }
});

test("guna: every pair is within 0..36, parts within their max; both-ways is symmetric", () => {
  for (let a = 0; a < 27; a++) for (let b = 0; b < 27; b++) {
    const r = gunaMilan({ moonLon: mid(a) }, { moonLon: mid(b) });
    assert.ok(r.total >= 0 && r.total <= 36);
    for (const p of r.parts) assert.ok((p.points as number) >= 0 && (p.points as number) <= p.max, p.name);
    assert.equal(gunaMilanBothWays({ moonLon: mid(a) }, { moonLon: mid(b) }).total,
      gunaMilanBothWays({ moonLon: mid(b) }, { moonLon: mid(a) }).total);
  }
  // Bhakoot: Moons 6 signs apart (1/7) score 7; 2 signs apart (3/11) score 7; next sign (2/12) scores 0.
  const bh = (x: number, y: number) => gunaMilan({ moonLon: x }, { moonLon: y }).parts.find((p) => p.name === "Bhakoot")!.points;
  assert.equal(bh(5, 185), 7);
  assert.equal(bh(5, 65), 7);
  assert.equal(bh(5, 35), 0);
});

test("guna: unknown nakshatra leaves out Tara, Yoni, Gana and Nadi instead of guessing", () => {
  const r = gunaMilan({ moonLon: 10 }, { moonLon: 200, nakKnown: false });
  assert.equal(r.partial, true);
  assert.equal(r.max, 1 + 2 + 5 + 7);
  for (const n of ["Tara", "Yoni", "Gana", "Nadi"]) assert.equal(r.parts.find((p) => p.name === n)!.points, null);
  assert.equal(vashyaOf(245), "human"); // Sagittarius first half
  assert.equal(vashyaOf(260), "quadruped"); // Sagittarius second half
  assert.equal(vashyaOf(285), "water"); // Capricorn second half
});

test("ashtakavarga: BAV totals 48/49/39/54/56/52/39 and SAV 337 for any chart", () => {
  for (const [p, total] of Object.entries(BAV_TOTALS)) {
    assert.equal(CONTRIBUTORS.reduce((s, c) => s + BAV[p][c].length, 0), total, p);
    for (const c of CONTRIBUTORS) assert.ok(BAV[p][c].every((h) => h >= 1 && h <= 12), `${p} from ${c}`);
    for (const c of CONTRIBUTORS) assert.equal(new Set(BAV[p][c]).size, BAV[p][c].length, `${p} from ${c} repeats a house`);
  }
  let seed = 3;
  const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
  for (let k = 0; k < 50; k++) {
    const signs = Object.fromEntries(CONTRIBUTORS.map((c) => [c, Math.floor(rnd() * 12)])) as Parameters<typeof ashtakavargaFromSigns>[0];
    const a = ashtakavargaFromSigns(signs);
    assert.equal(a.sav.reduce((s, n) => s + n, 0), SAV_TOTAL);
    for (const [p, total] of Object.entries(BAV_TOTALS)) {
      assert.equal(a.bav[p].reduce((s, n) => s + n, 0), total);
      assert.ok(a.bav[p].every((n) => n >= 0 && n <= 8));
    }
  }
});

test("ashtakavarga: exact time only; a real chart gives a 12-sign table", () => {
  const place = { name: "Mumbai", lat: 19.076, lon: 72.8777, tz: "Asia/Kolkata" };
  const exact = buildNatal({ user_id: "a", place, time_precision: "exact", date: "1990-05-14", time: "06:30" });
  const unknown = buildNatal({ user_id: "b", place, time_precision: "unknown", date: "1990-05-14", time: null });
  const a = ashtakavargaOf(exact as never);
  assert.ok(a);
  assert.equal(a!.sav.length, 12);
  assert.equal(a!.sav.reduce((s, n) => s + n, 0), 337);
  assert.equal(ashtakavargaOf(unknown as never), null);
});
