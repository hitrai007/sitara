# Analytics: what Sitara counts, why, and how (6 Dec 2026)

This is the complete guide to Sitara's usage numbers. It is written so a new developer, or the CEO,
can answer "is the app working?" and change what is counted without asking anyone.

## 1. The short version

- Sitara counts its own usage in its own database (Supabase table `engine_events`). There is no
  analytics company in the app: no Firebase Analytics, Mixpanel, Amplitude, Google Analytics or ad SDK.
- It counts **what happened**, never **who or what about them**: "someone scrolled to Why this reading",
  "someone has 3 people added, 1 with a birth time", "someone sent a good wish in the hour". Never a name,
  a birth date, a place, a message, or anything a person typed.
- The app sends events in small batches to one server function, `events`. That function has a strict
  whitelist (`engine/src/server/events.ts`): unknown events and unknown fields are thrown away, so even a
  buggy app version cannot store something personal.
- Numbers are read from ready-made views in the `analytics` schema (section 6), in the Supabase SQL
  Editor. Cost: ₹0 (it is part of the Supabase plan we already pay for).

## 2. Why we count at all

Sitara's launch targets (decisions log) are: daily note opt-in above 60%, day-7 retention above 25%,
day-30 retention above 10%. The growth plan depends on a loop: people add someone, invite them, the
friend joins. Without numbers we cannot tell which of these work, or where people drop off. Before this
change the only signals were app opens (logged by the server since 5 Dec) and "coming soon" taps that
were stored **only on the phone**, so we could never see them.

## 3. Why first party, not an analytics company

| Option | Why not (or why) |
| --- | --- |
| Firebase Analytics / Google Analytics | Adds advertising-style identifiers and a second data processor; App Store and Play labels get heavier; data leaves our project. |
| Mixpanel, Amplitude, PostHog cloud | Another vendor, another privacy-policy line, another account; overkill for 100 to 500 users. |
| **Our own table (chosen)** | We already run Supabase with an anonymous account per install. One table, one function, a few SQL views. Data stays in the same place as everything else and is deleted with the account. |

If Sitara grows past what SQL views can answer comfortably (roughly tens of thousands of users), revisit.

## 4. How it works

```
app (queue on phone) --batch of up to 50--> events Edge Function --whitelist--> engine_events
                                                       \--> profiles.wish_seen (only for wish_shown)
refresh Edge Function (on every open) -----------------------------------------> engine_events
website /i/CODE (every invite link tap) ----------------------------------------> invites.taps
```

1. **The app** (`app/lib/services/analytics.dart`) keeps a small queue on the phone. It sends the queue
   when it has 20 events, when the app goes to the background, or on the next start. A failed send keeps
   the events (up to 200; older ones are dropped). Nothing is sent before the anonymous account exists.
2. **The `events` function** (`supabase/functions/events/index.ts`) takes the caller's account from the
   sign-in token, cleans each event with `cleanEvents`, and inserts the survivors with `user_id`, `kind`
   and `props`. For `wish_shown` it also adds the shown line ids to `profiles.wish_seen` so the good wish
   lines never repeat too soon (see `docs/good-wish.md`).
3. **The `refresh` function** already logs `open`, `note_tap`, `tab`, `edit` and `wait` (0008).
4. **The website** adds 1 to `invites.taps` each time a person (not a link-preview bot) opens an invite link.

Every row is tied to the anonymous account id, so it is deleted when the person deletes their data
(`on delete cascade`). We need the account id to count people rather than taps, and to work out retention.

## 5. Every event

Opens and similar (written by the server, 0008): `open` (with days since the last open), `note_tap`
(opened from the daily note), `tab` (Tomorrow tab), `edit` (birth details or city changed), `wait`
(how long a reading took to appear).

Sent by the app (whitelist in `engine/src/server/events.ts`; anything else is dropped):

| Event | Fields | When the app sends it | Why |
| --- | --- | --- | --- |
| `client` | platform, version | once per app start | know which builds are in use |
| `onboard_step` | step, time (exact/range/unknown) | each onboarding screen reached | find where new people give up |
| `read_depth` | section, day | first time a section scrolls into view, per day | is the reading read, or only the headline? |
| `why_open` | day | "Why this reading?" opened | do people want the reason? |
| `planet_tap` | planet | a planet explainer opened | is the astrology layer interesting? |
| `people_count` | count, with_time, on_today | once a day, and after any change | how many people added, how many with a birth time |
| `person_added` | time | a person saved | growth loop step 1 |
| `person_removed` | none | a person deleted | churn of the loop |
| `person_view` | day | someone's day opened | do added people get looked at? |
| `person_today` | on | "Shown on your Today screen" switch changed | is the people space wanted? |
| `share_menu` | none | share icon opened | |
| `share_card` | none | today's card handed to the share sheet (since v0.9.6; before, logged when the card opened) | |
| `invite_sent` | story (birth_time/new), with_hour | an invite handed to the share sheet | which invite story is used |
| `wish_shown` | mode (person/open), ids | the good wish card first appears that day | weekly reach; feeds no-repeat |
| `wish_remind` | none | "Remind me" tapped | |
| `wish_skip` | none | "Not today" tapped | tells us if the card annoys |
| `wish_compose` | from (card/menu/person) | writing sheet opened | |
| `wish_sent` | from, in_hour, starter, edited | a wish handed to the share sheet | does the moment work? |
| `fake_door` | door, answer (option id), notify | a coming-soon question answered | demand for each future feature |
| `ask_sent` | none | an Ask Sitara question sent | demand (the typed question is never sent) |
| `note_prompt` | result | daily note ask answered | opt-in funnel |
| `app_error` | where, code, platform, version, os_major, wait_s | a fault on the phone (v0.9.6, error plan). **Stored in `ops_events` without the account id**, not in `engine_events`; kept 90 days | what breaks, how often, on which build (`analytics.errors`) |

"Sent to the share sheet" is the most we can know: the phone does not tell an app whether the person then
actually pressed send in WhatsApp or Messages.

## 6. Reading the numbers

Open Supabase, SQL Editor, and run for example `select * from analytics.growth;`. The views (0009):

| View | Answers |
| --- | --- |
| `analytics.daily_opens` | people and opens per day, and how many came from the daily note |
| `analytics.retention` | per first-open day: how many came back on day 1, 7, 30 or later |
| `analytics.onboarding` | people reaching each onboarding step; how many knew their birth time |
| `analytics.reading_depth` | per week: people reaching each section of Today, Yesterday, Tomorrow |
| `analytics.notes` | daily note switched on, as a share of people with a saved profile |
| `analytics.people` | people added in total, with a birth time, and how many show someone on Today |
| `analytics.growth` | per week: invites, birth-time asks, link taps, joins, people added, wish cards, wishes sent |
| `analytics.wishes` | per week: cards shown, reminders, "Not today", writer opened, sent, sent in the hour, own words |
| `analytics.fake_doors` | per coming-soon door and answer: taps, people, how many want to hear when it is ready |
| `analytics.writer` | per week: share of readings where the AI writer's version passed (else the template) |
| `analytics.errors` | per day: failures by source (app or server), place, code, version and platform (0010, v0.9.6) |

Days are UTC dates. The views are closed to the app (only the service role and the SQL Editor can read
them). A weekly report is a matter of running `growth`, `retention` and `fake_doors`.

## 7. Privacy and store labels

- **Error reports (v0.9.6)**, separate from usage: not linked to the account. Privacy line for Hitesh to
  approve: "If something goes wrong, the app sends a short error report (what failed and the app version,
  never your details), kept for 90 days." Play Data safety: "App info and performance > Diagnostics",
  collected, not shared, not linked. App Store: already declared as "Other Diagnostic Data, not linked".

- **Privacy policy** needs a line (draft, for Hitesh to approve, website thread puts it live with the build):
  "When you use the app we record simple usage events, such as which sections you open, how many people
  you have added (not who), and whether you sent an invite or a good wish. They are tied to your
  anonymous account, never include names, birth details or anything you type, are used only to improve
  Sitara, and are deleted with your data."
- **Google Play Data safety**: add "App activity > App interactions", collected, not shared, purposes
  "App functionality" and "Analytics" (the same events record which good-wish lines you have seen, so they are not repeated), not optional (it is part of the app), linked to the account id.
- **App Store App Privacy**: add "Usage Data > Product Interaction", linked to the user (account id),
  purposes "Analytics" and "App Functionality", not used for tracking. Update `PrivacyInfo.xcprivacy` with
  `NSPrivacyCollectedDataTypeProductInteraction` (linked, not tracking, purposes Analytics and App Functionality).

## 8. Changing what is counted

1. Add the kind and its fields to `EVENT_RULES` in `engine/src/server/events.ts` (fields must be enums,
   small integers, booleans or wish line ids: never free text).
2. Add the kind to the `engine_events_kind_check` constraint in a new SQL migration.
3. Send it from the app with `Analytics.log('kind', {...})`.
4. Update the table in section 5 and, if useful, add a view.
5. Run `sh engine/scripts/sync_supabase.sh`, deploy `events`, and check the privacy line still covers it.
