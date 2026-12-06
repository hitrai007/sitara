// person: the day of someone a user added by hand (5 Dec 2026). Their details live only on the phone
// (D62); the app sends them here with no name, and this function works out that person's yesterday,
// today and tomorrow plus the hour they share with the caller, and stores nothing. Template wording
// only (no AI call, no cost per call), in third person with "{name}" for the app to fill in.
// Body (JSON): { birth: BirthInput without user_id, city?: {name, lat, lon, tz} }. city is where the
// person is now; it defaults to the caller's city. Contract: docs/server-api.md section 2b.
// Optional `link`: the invite code of a friend who joined from the caller's invite (6 Dec 2026). The
// friend's birth time never reaches the caller's phone ("Hitesh won't see your birth time"), so the
// app sends their details without a time; with `link`, the shared hour is worked out here from the
// friend's own saved chart (their profile row), and only the hour comes back. Their own days stay the
// version without a birth time.
// Deploy with JWT verification on (the default).

import { admin, callerId, json, type ProfileRow, opsEvent } from "../_shared/common.ts";
import { addDays, chartSummary, localNow, makeNatal, pairDay, personDays } from "../_shared/engine/server/day.ts";

// deno-lint-ignore no-explicit-any
const isPlace = (p: any) => p && typeof p.name === "string" && Number.isFinite(p.lat) && Number.isFinite(p.lon) &&
  Math.abs(p.lat) <= 90 && Math.abs(p.lon) <= 180 && typeof p.tz === "string" && p.tz.length < 64;
const isTz = (tz: string) => { try { new Intl.DateTimeFormat("en", { timeZone: tz }); return true; } catch { return false; } };

Deno.serve(async (req) => {
  const db = admin();
  const uid = await callerId(req, db);
  if (!uid) return json({ error: "not signed in" }, 401);
  // deno-lint-ignore no-explicit-any
  let body: any = null;
  try { body = await req.json(); } catch { /* checked below */ }
  const b = body?.birth;
  const precision = b?.time_precision;
  const okTime = precision === "unknown" || (precision === "exact" && /^\d{2}:\d{2}$/.test(b?.time ?? "")) ||
    (precision === "range" && /^\d{2}:\d{2}$/.test(b?.range?.from ?? "") && /^\d{2}:\d{2}$/.test(b?.range?.to ?? ""));
  if (!b || !/^\d{4}-\d{2}-\d{2}$/.test(b.date ?? "") || !okTime || !isPlace(b.place) || !isTz(b.place.tz)) {
    return json({ error: "bad birth details" }, 400);
  }
  if (body.city != null && (!isPlace(body.city) || !isTz(body.city.tz))) return json({ error: "bad city" }, 400);

  // The caller's own chart and city, for the shared hour. Read only.
  const { data: p, error } = await db.from("profiles").select("natal, city, consent_at").eq("user_id", uid).maybeSingle();
  if (error) return json({ error: error.message }, 500);
  const me = p as Pick<ProfileRow, "natal" | "city"> & { consent_at: string | null } | null;
  const city = body.city ?? me?.city;
  if (!city) return json({ error: "no city" }, 400);

  // A friend who joined from the caller's invite: their own chart, for the shared hour only.
  // deno-lint-ignore no-explicit-any
  let linked: any = null;
  if (typeof body.link === "string" && /^[a-z0-9]{8,32}$/.test(body.link)) {
    const { data: l } = await db.from("friend_links").select("invitee").eq("code", body.link).eq("inviter", uid).maybeSingle();
    if (l?.invitee) {
      const { data: f } = await db.from("profiles").select("natal, consent_at").eq("user_id", l.invitee).maybeSingle();
      if (f?.natal && f.consent_at) linked = f.natal;
    }
  }

  try {
    const natal = makeNatal({
      user_id: "added", date: b.date, time: precision === "exact" ? b.time : null, time_precision: precision,
      range: precision === "range" ? { from: b.range.from, to: b.range.to } : null,
      place: { name: String(b.place.name).slice(0, 80), lat: b.place.lat, lon: b.place.lon, tz: b.place.tz },
    });
    const today = localNow(city.tz).date;
    const days = personDays(natal, city, addDays(today, -1), 3);
    let shared = null;
    if (me?.natal && me.city && me.consent_at) {
      const myToday = localNow(me.city.tz).date;
      const them = linked ?? natal;
      shared = [
        { ...pairDay(me.natal, me.city, them, city, myToday, new Date().toISOString()), day: "today" },
        { ...pairDay(me.natal, me.city, them, city, addDays(myToday, 1)), day: "tomorrow" },
      ];
    }
    return json({
      ok: true,
      chart: chartSummary(natal),
      confidence: days[1].reading.confidence,
      time_known: precision !== "unknown",
      // The shared hour used the friend's own chart (birth time included) without revealing it.
      linked: linked !== null,
      days,
      shared,
    });
  } catch (e) {
    // No detail kept: an error here could quote the birth details sent (0010_errors.sql).
    await opsEvent(db, "person", "person_failed");
    return json({ error: String(e) }, 500);
  }
});
