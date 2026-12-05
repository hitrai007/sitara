# Sitara server API for the app (engine step 5, live 4 Dec 2026)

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

The app can insert or update only those five columns. `natal` (the birth chart) is written by the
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

## 2. Ask for readings now: `refresh` Edge Function

Call after saving or editing details or city, and on first launch after consent:

```dart
final res = await supabase.functions.invoke('refresh');
```

- Auth: the user's session JWT (supabase_flutter sends it automatically). No body.
- What it does: recomputes the chart if needed, writes today's reading in the city's zone, and
  tomorrow's too if it is already 6pm or later there.
- Takes roughly 5 to 15 seconds per reading (the AI writer runs live), double after 6pm. Show a calm
  loading state with a timeout (about 45 seconds); on error, show the last cached reading if any,
  else a gentle "try again" state. The app has no on-device engine.
- Responses: `200 {ok: true, written: ["2026-12-04", ...]}`; `401` not signed in; `404 {error:
  "no profile"}`; `403 {error: "no consent"}`; `500 {error}`.
- The reading is always written, even if the AI writer fails: it falls back to the template version.

## 3. Read readings: direct table select

```dart
supabase.from('readings').select('date, reading, status')
  .gte('date', yesterday).lte('date', tomorrow).order('date');
```

- `reading` is reading contract v0 JSON (`docs/reading-contract-v0.md`), the same shape as
  `mocks/readings/`. The UI reads only this.
- `status`: `"template"` or `"written"`. Do not show it to users; it is for debugging.
- Dates are the city's local dates (`YYYY-MM-DD`).
- Tomorrow's reading appears after the nightly run (from 6pm in the city, written and collected
  within roughly the next hour or two). Before that, Tomorrow has no row: hide it or show the
  existing "not ready yet" state.
- Yesterday: the first `refresh` for a new person also writes yesterday (template at once, AI
  version shortly after), so it is there from the first open. `written` in the response lists it.
- `home.parts_summary`: when not null (rare), show that one line above the parts and hide each
  part's `feel` label. See `docs/reading-contract-v0.md`.
- Read-only for the app. Only the server writes readings.

## 4. Delete my data

`supabase.rpc('delete_my_account')` (0003). Deletes the auth user; profile, readings and memory
cascade. Then sign out and clear local data.

## 5. What stays on the phone

People a user adds by hand (friends, D62) never go to the server. Their readings are out of scope for
this wiring until a later `pair` function exists; keep today's behaviour for them.

## 6. Not built yet

Push at the good hour (FCM), the `pair` function for the shared hour, reading history beyond
yesterday.
