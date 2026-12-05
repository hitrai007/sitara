import { test } from "node:test";
import assert from "node:assert/strict";
import { cityClock, type DeviceRow, dueDate, noteText } from "./pick.ts";

const dev = (o: Partial<DeviceRow> = {}): DeviceRow =>
  ({ token: "t", user_id: "u", platform: "android", note_minutes: 420, paused: false, last_sent_date: null, ...o });

test("cityClock uses the city zone, including half-hour offsets", () => {
  assert.deepEqual(cityClock("Asia/Kolkata", new Date("2026-12-04T01:30:00Z")), { date: "2026-12-04", minutes: 420 });
  assert.deepEqual(cityClock("America/New_York", new Date("2026-12-04T01:30:00Z")), { date: "2026-12-03", minutes: 20 * 60 + 30 });
  assert.deepEqual(cityClock("Asia/Kathmandu", new Date("2026-12-04T01:15:00Z")), { date: "2026-12-04", minutes: 420 });
});

test("dueDate: on time, within grace, late, paused, already sent", () => {
  const at = (iso: string) => new Date(iso);
  assert.equal(dueDate(dev(), "Asia/Kolkata", at("2026-12-04T01:30:00Z")), "2026-12-04"); // 7:00
  assert.equal(dueDate(dev(), "Asia/Kolkata", at("2026-12-04T01:45:00Z")), "2026-12-04"); // 7:15, missed run
  assert.equal(dueDate(dev(), "Asia/Kolkata", at("2026-12-04T02:00:00Z")), null); // 7:30, too late
  assert.equal(dueDate(dev(), "Asia/Kolkata", at("2026-12-04T01:15:00Z")), null); // 6:45, too early
  assert.equal(dueDate(dev({ paused: true }), "Asia/Kolkata", at("2026-12-04T01:30:00Z")), null);
  assert.equal(dueDate(dev({ last_sent_date: "2026-12-04" }), "Asia/Kolkata", at("2026-12-04T01:30:00Z")), null);
  assert.equal(dueDate(dev({ last_sent_date: "2026-12-03" }), "Asia/Kolkata", at("2026-12-04T01:30:00Z")), "2026-12-04");
});

test("noteText follows the good hour", () => {
  const r = {
    notification: "An ordinary day. 9:18am is a good hour for getting moving on something.",
    home: {
      headline: "An ordinary day, with a better hour at 9:18am.",
      window_lines: { best: { start: "2026-12-04T09:18:00+05:30", end: "2026-12-04T10:10:00+05:30" } },
      during: "You're in your good hour now, until 10:10am.",
      later: { headline: "Your good hour was at 9:18am. The rest of the day runs steady.", summary: "x" },
    },
  };
  assert.equal(noteText(r, new Date("2026-12-04T07:00:00+05:30")), r.notification);
  assert.equal(noteText(r, new Date("2026-12-04T09:30:00+05:30")), r.home.during);
  assert.equal(noteText(r, new Date("2026-12-04T10:15:00+05:30")), r.home.later.headline);
  assert.equal(noteText({ notification: "n", home: {} }, new Date()), "n");
  assert.equal(noteText(null, new Date()), null);
});
