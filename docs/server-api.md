# Sitara server API for the app (engine step 5, live 4 Dec 2026; write on open from 5 Dec 2026)

How the Flutter app talks to the engine server on Supabase (project `kjnpvzagetqrtottsiql`).
Design background: `docs/ENGINE.md` section 11. Decision D83: birth details and chart are stored in
each person's own row, readable only by them.

## Rule zero: no real user's details before launch conditions

The app may write a `profiles` row only when all three are live: the consent line at onboarding,
"Delete my data" in Settings, and the updated privacy policy on sitara.today. Until then, sync only
behind a debug flag for test accounts.

## 1. Save the person's details (direct table write, anonymous session is enough)

`upsert` into `public.profiles` with the signed-in user's session (RLS allows only their own row):

| Column | Type | Notes |
| --- | --- | --- |
| `user_id` | uuid | Defaults to `auth.uid()`; may be omitted on insert |
| `first_name` | text | Required |
| `birth` | jsonb | BirthInput, below |
| `city` | jsonb | Where they are now: `{name, lat, lon, tz}`. Readings use this zone |
| `consent_at` | timestamptz | When they agreed to the consent line. Required; `refresh` refuses without it |

The app can also set `notes_on` (boolean, default false): true while the daily note is turned on
and allowed, false otherwise. The nightly batch uses it (section 2). `last_open_at` is set by the
server only.

The app can insert or update only those columns. `natal` (the birth chart) is written by the
server only; a database trigger clears it whenever `birth` changes, and `refresh` recomputes it.

`birth` (BirthInput, `engine/src/natal.ts`):

```json
{
  "date": "1990-01-15",
  "time": "10:30",
  "time_precision": "exact",
  "range": null,
  "place": { "name": "Mumbai", "lat": 19.076, "lon": 72.8777, "tz": "Asia/Kolkata" }
}
```

- `time_precision`: `"exact"` (use `time`), `"range"` (use `range: {from: "HH:MM", to: "HH:MM"}`,
  local clock; the D43 morning or night answer is `00:00`-`11:59` or `12:00`-`23:59`), or
  `"unknown"` (`time` and `range` null). Unknown time is first class: `lagna` and `planets.Moon`
  come back null and `moon_sign_options` may hold two signs.
- `tz` is an IANA zone name from `cities.tsv`, never the phone's offset.

## 2. Ask for a reading: `refresh` Edge Function

**The rules (Hitesh, 5 Dec 2026).** A reading is written once and never changed. Nothing is written
for people who do not open the app. Today is written live on the first open of the day; tomorrow is
written live when the Tomorrow tab is tapped, unless the nightly batch already wrote it (the batch
writes tomorrow at 6pm city time, half price, only for people who opened in the last 3 days, or the
last 7 with the daily note on). The one exception to "never changed": after the person edits their
birth details or city, today's and later readings are deleted and written again.

Call it as a POST with a JSON body; every field is optional:

| Field | Values | Meaning |
| --- | --- | --- |
| `day` | `"today"` (default), `"tomorrow"` | Which day to make sure exists |
| `source` | `"open"` (default), `"note_tap"`, `"tab"`, `"edit"` | Why the app is calling. `open` and `note_tap` record the open (the activity the batch uses); `edit` deletes today's and later readings first |
| `wait_ms` | integer | How long the previous waited open took until the written reading showed. Logged only |
| `stream` | `true` / `false` (default) | NDJSON stream with the facts first (below) |

When to call:
- every app open: `{source: "open"}` (cheap when today exists: no AI call);
- the daily note opened the app: `{source: "note_tap"}`;
- the Tomorrow tab was tapped and tomorrow is not on the phone: `{day: "tomorrow", source: "tab"}`;
- after saving edited birth details or city: `{source: "edit"}`.
A call with no body (v0.9.x builds) means today plus open.

**Plain response** (`stream` false), once the reading exists:
`200 {ok: true, date, status: "existing" | "written" | "template", facts, reading}`. Writing takes
roughly 3 to 10 seconds; an existing reading comes back at once. `status` is for debugging only.

**Streamed response** (`stream: true`): `Content-Type: application/x-ndjson`, one JSON object per
line. If the day has to be written: first `{"type": "facts", "date", "facts"}` straight away, then
`{"type": "reading", "date", "status", "reading"}` when it is ready. If it already existed: only the
reading line. On a failure: `{"type": "error", "error"}`. (supabase_flutter's `functions.invoke`
buffers the body; to read the facts line early, call the function URL with the session's access
token and read the stream.)

**`facts`**: the engine's part of the reading, which the AI writer never touches, so it is safe to
show while waiting and never changes:
`{date, tone, confidence, hard, good_hour: {start, end, text} | null, avoid: {start, end, text} | null,
parts: [{id, name, range, start, end, feel, band}], parts_summary, night: {start, end, feel} | null}`.
No headline and no written lines: those arrive with the reading. Facts are not stored; the
`readings` table only ever holds finished readings, so nothing needs polling or Realtime.

Errors: `401` not signed in; `404 {error: "no profile"}`; `403 {error: "no consent"}`; `500 {error}`.
If the AI writer fails twice, the template version is saved as the final reading (rare).
**10-second limit (v0.9.6):** if the AI version is not ready 10 seconds after the facts line, the
server sends and saves the template version as the final reading for that day. Failures are recorded
in `ops_events` without the account id (`supabase/0010_errors.sql`).

**`app_config` (v0.9.6):** the app reads `min_version_android` / `min_version_ios` from this table
(select is open to the app) and shows the Update card when its own version is lower.

On a person's very first call, yesterday is also written in the background after the answer, so
the Yesterday tab and check-in work from the first open; the usual pull picks it up. Since 1.0.4 the
same happens on any open of today when yesterday has no reading (the person skipped a day), so a
returning person always finds a Yesterday.

The server also logs usage in `engine_events` (opens with days since the last open, note taps,
Tomorrow tab taps, wait times), server only and deleted with the account, to tune the batch windows.

## 3. Read readings: direct table select

```dart
supabase.from('readings').select('date, reading, status')
  .gte('date', yesterday).lte('date', tomorrow).order('date');
```

- `reading` is reading contract v0 JSON (`docs/reading-contract-v0.md`), the same shape as
  `mocks/readings/`. The UI reads only this.
- `status`: `"template"` or `"written"`. Do not show it to users; it is for debugging.
- Dates are the city's local dates (`YYYY-MM-DD`).
- Tomorrow: there when the batch wrote it (recent openers, from about 6pm city time) or after a
  `{day: "tomorrow"}` call. Keep the Tomorrow tab tappable; when there is no row, call refresh for
  it and show the facts while it is written.
- Yesterday: written on a person's first call (section 2) and, after that, it is simply the reading
  written the day before; if they did not open the app that day, it is written on today's open (1.0.4).
- `home.parts[].band` (`strong | good | steady | careful | rough`): use it for logic (hard parts,
  shared hours), never the `feel` text, which can read "Still clear and bright" and the like.
- `home.parts_summary`: when not null (rare), show that one line above the parts and hide each
  part's `feel` label. See `docs/reading-contract-v0.md`.
- Read-only for the app. Only the server writes readings.

## 4. Delete my data

`supabase.rpc('delete_my_account')` (0003). Deletes the auth user; profile, readings and memory
cascade. Then sign out and clear local data.

## 5. Someone you added: `person` Edge Function (5 Dec 2026)

People a user adds by hand (D62) are kept on the phone: name, birth details and city are never stored
on the server. To show their real day, the app sends their birth details, **without the name**, to
`person`. The function works out their yesterday, today and tomorrow, plus the hour they share with
the caller, returns it and stores nothing (no table write, no log of the details). Wording comes from
the template, not the AI writer, so a call costs nothing and returns in well under a second when warm.

Call it as a signed-in POST with a JSON body:

```json
{
  "birth": {
    "date": "1992-08-21",
    "time": "18:40",
    "time_precision": "exact",
    "range": null,
    "place": { "name": "Delhi", "lat": 28.6139, "lon": 77.209, "tz": "Asia/Kolkata" }
  },
  "city": { "name": "Pune", "lat": 18.5204, "lon": 73.8567, "tz": "Asia/Kolkata" }
}
```

- `birth` is the same BirthInput as section 1, without `user_id`. `place.name` may be any short label;
  only the coordinates and zone are used.
- `city` is where the person is now ("Where is Riya these days?"). Leave it out to use the caller's
  own city.
- `link` (optional, 6 Dec 2026): for a friend who **joined from the caller's invite**, that invite's
  code. Since 6 Dec a joining friend's birth time is not sent to the inviter's phone (the join screen
  promises "Hitesh won't see your birth time"), so the app sends `birth` with `time_precision`
  `unknown`. With `link`, the function checks `friend_links` (this code, this caller as inviter), reads
  the friend's own saved chart from their profile row, and uses it for `shared` only, so the exact
  shared hour still comes back while the time never leaves the server. `days` stay the version without
  a birth time. The answer then has `linked: true`.
- `link_gone` in the answer (1.0.5): `true` only when `link` was sent and there is no such
  `friend_links` row any more (the friend tapped Delete my data, or their account was deleted after 12
  months unopened, and the link went with it by `on delete cascade`). The app then sets that person
  back to "added by you" on the phone (`PersonDays.settleLink`). It is `false` when the lookup itself
  failed, and when the link exists but the friend's chart is missing for a moment (`linked: false`), so
  a passing problem never unlinks anyone.

Response `200`:

```json
{
  "ok": true,
  "chart": { "time_precision": "exact", "moon_sign": "Taurus", "moon_sign_options": null, "sun_sign_tropical": "Leo" },
  "confidence": "high",
  "time_known": true,
  "days": [ { "date": "2026-12-04", "facts": {}, "reading": {} }, { "date": "2026-12-05" }, { "date": "2026-12-06" } ],
  "shared": [
    { "day": "today", "date": "2026-12-05",
      "hour": { "start": "...", "end": "...", "lord": "Venus" },
      "hour_day": { "start": "2026-12-05T18:02:00+05:30", "end": "2026-12-05T19:01:00+05:30", "lord": "Venus" },
      "hour_theirs": null,
      "near": true,
      "parts": [ { "id": "morning", "start": "...", "end": "...", "easy": true } ],
      "words": {
        "suits": "a slow meal or a small treat, together",
        "ask": "Dinner?",
        "lane": [ { "id": "morning", "start": "...", "end": "...", "word": "Easy for you both" } ],
        "good": [ "Saying thank you for something small.", "Making plans for the weekend." ],
        "easier": [ "Cramming too much in. One plan is plenty." ]
      } },
    { "day": "tomorrow", "date": "2026-12-06", "hour": null, "hour_day": null, "parts": [], "words": {} }
  ]
}
```

- `days`: yesterday, today and tomorrow in the person's city. Each `reading` is reading contract v0
  in **third person**: `home` holds the third-person lines (the same text as `home_third` in the
  mocks), with `{name}` where the app puts the person's name, and no small thing (that is for the
  person themselves). `facts` is the same shape as in section 2.
- `chart`: for the sign chips. With an unknown birth time `moon_sign` may be null and
  `moon_sign_options` holds the two signs it could be ("likely Leo").
- `confidence` is `"low"` and `time_known` false when the birth time is unknown: show the rougher-read
  nudge ("With Riya's birth time, Sitara can find the exact hour you share"). The reading's own lines
  already say "a window rather than an exact hour".
- `shared` (null if the caller has no profile or consent yet): for today and tomorrow.
  - `parts`: each part of the day with `easy` (steady or better for both, with no slow patch). Since
    1.0.3 the server **no longer sends each person's own band** (`mine`, `theirs`): for a joined friend
    that showed their own day part by part, which their consent never covered.
  - `hour`: the one hora that suits both best, in the caller's city time, with the hora's planet
    (`lord`). Today's `hour` is only ever one that has not ended yet (what 1.0.2 and older read).
  - `hour_day` (1.0.3): the best hour over the **whole** day, ended or not. 1.0.3 reads this one, so
    once it has passed the app says "Was 6 to 7pm" (like your own good hour), and the hour you saw
    never moves to another one later in the day. `words` describe this hour.
  - Both are null when nothing suits both, or when the person's birth time is unknown (D62: their birth
    time unlocks the exact hour).
  - `near` (1.0.3): both people are in the same city now (same zone, within about 50 km). When false,
    `words.suits` is a call ("a proper catch-up call, not a quick one") and `hour_theirs` holds the same
    hour on the friend's clock (`{start, end, city}`), for the card and the screen.
  - `words` (1.0.3, engine/src/paircontent.ts, docs/pair-view.md): `suits` reads after "Good for ",
    `ask` is the card's invitation (meal words follow the clock since 1.0.4), `lane` is the three parts
    worded for both at once ("Easy for you both", "Even", "Slow for you both", never per person; since
    1.0.4 a part that repeats the one before says "Still easy", "Still even" or "Still slow", and each
    part has `tone`: `easy`, `even` or `slow`, for its colour), `good` (2 to 3 lines) and `easier` (1 to 2
    lines, shown under "Go easy on" since 1.0.4, pace and plans only, never a topic). The same day always
    gives the same words.
  - `hour_only: true` and empty `lane`, `good`, `easier`: a friend who joined under the old consent line
    ("will see the hour you share each day"). Only links whose `friend_links.invitee_details.consent`
    is 2 or more (the 1.0.3 line "will see your hour and your day together") get the day lines.

Errors: `401` not signed in; `400 {error: "bad birth details" | "bad city" | "no city"}`; `500 {error}`.

Privacy line for the add-someone screen and the policy (5 Dec 2026): their details are "used to work
out their day, never stored".

## 6. Usage events: `events` Edge Function (6 Dec 2026)

`POST /functions/v1/events` with the session token. Body `{ "events": [{ "kind": "read_depth",
"props": {"section": "why", "day": "today"}}, ...] }`, at most 50 per call. Answer `{ok: true, kept: n}`.
Only kinds and fields on the whitelist in `engine/src/server/events.ts` are stored (table
`engine_events`, column `props`); anything else is silently dropped, so a name or typed text can never
be stored. `wish_shown` with `ids` also updates `profiles.wish_seen` (the good wish no-repeat memory).
The full event list, why each exists and the report views are in `docs/analytics.md`. Errors: `401` not
signed in; `500 {error}` (the app keeps the batch and retries later).

Invites (6 Dec 2026): when inserting into `invites`, the app may also set `story` (`birth_time` when
asking someone already added for their birth time, `new` otherwise). After the insert it uploads the
invite card PNG (sender's first name and good hour only) to Storage bucket `invite-cards` as
`<code>.png`; the website shows it as the link preview. Policy: only the invite's own creator can upload.

## 7. Not built yet

Push at the good hour (FCM), reading history beyond yesterday.
