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
| `install` | platform, via (invite/link/campaign/store/unknown), source, medium, campaign, content, gclid (yes/no) | once per install, at the first onboarding step (v0.9.7) | which ad, post, link or invite brought each install, and whether those people stay (section 6a) |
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
| `share_card` | `what` (today, pair), `day` | a card handed to the share sheet: today's card (since v0.9.6; before, logged when the card opened) or, since 1.0.3, the "You and Riya" card (`what: pair`, `day` today or tomorrow) | |
| `invite_sent` | story (birth_time/new), with_hour | an invite handed to the share sheet | which invite story is used |
| `wish_shown` | mode (person/open), ids | the good wish card first appears that day | weekly reach; feeds no-repeat |
| `wish_remind` | none | "Remind me" tapped | |
| `wish_skip` | none | "Not today" tapped | tells us if the card annoys |
| `wish_compose` | from (card/menu/person) | writing sheet opened | |
| `wish_sent` | from, in_hour, starter, edited | a wish handed to the share sheet | does the moment work? |
| `fake_door` | door, answer (option id), notify | a coming-soon question answered; since build 19 also a tap on the Ask Sitara field, where `answer` is the example question showing: `opt0` heavy day, `opt1` talk went wrong, `opt2` good week to decide, `opt3` talk to someone added, `opt4` hard conversation (once a day each) | demand for each future feature, and which question brings people to Ask Sitara (`analytics.fake_doors`) |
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
| `analytics.install_sources` | per week, platform, channel (via, source, medium, campaign) and country: installs, finished onboarding, daily note on, came back on a later day, came back 7+ days later (0011, v0.9.7) |
| `analytics.note_open_rate` | per day: daily notes sent (Android, iPhone), failed, phone gone, not ready, opened from the note, open % (0011) |
| `analytics.countries` | per country: people with a profile, opened in the last 7 days, daily note on (0011) |

Days are UTC dates. The views are closed to the app (only the service role and the SQL Editor can read
them). A weekly report is a matter of running `growth`, `retention` and `fake_doors`.

## 6a. Where installs come from (v0.9.7, Hitesh 6 Dec 2026: "which ad or channel brought each install")

The stores count installs, but not which of our ads, posts or invites brought people who **stay**.
That is the number ad money should follow: a cheap install that never comes back is not cheap.

**How the label reaches us.**

- **Android:** a Play link can carry a `referrer`, and Play hands it to the app after install (Play
  Install Referrer). sitara.today/get fills it from its own link: `utm_source` (or `s`), `utm_medium`
  (default `web`), `utm_campaign`, `utm_content` (or `c`). An invite fills it with `invite=CODE&from=NAME`.
  Google Ads app campaigns add `gclid`; Meta app ads add their own `utm_source=apps.facebook.com`.
  A plain Play Store search says `utm_source=google-play&utm_medium=organic`.
- **iPhone:** the App Store hands the app nothing. So sitara.today/get notes an iPhone's tap for one hour
  (website SQL `0004_install_taps.sql`, the same method and salted network hash as invite taps) and the
  app's first open asks for it (`/api/claim` returns `src`). Installs that did not start from our link
  (an App Store search, an ad straight to the App Store) count as `unknown` here; App Store Connect still
  counts installs per campaign once `IOS_PROVIDER_TOKEN` is set in the website's `functions/_lib/stores.js`
  (Apple's `pt` token, App Store Connect > Analytics > Acquisition > Campaigns).
- The app turns this into one `install` event (`app/lib/services/install_source.dart`), queued at the first
  onboarding step so people who stop early still count. `via`: `invite` (a friend's link), `link` (our own
  /get link: website, social post, share card), `campaign` (an ad or other tagged link), `store` (found in
  the store), `unknown`. **Never** an invite's code or sender; labels must be short and lowercase
  (`[a-z0-9._-]`, at most 40), so encrypted ad blobs are dropped, and the server whitelist checks the same.
  Installs from before v0.9.7 have no event.

**Links for ads and posts** (keep labels lowercase, no spaces):
`https://sitara.today/get?utm_source=instagram&utm_medium=paid_social&utm_campaign=dec-launch&utm_content=reel-1`.
For an organic post, `https://sitara.today/get?s=instagram&c=post-7dec` is enough.

**Reading it:** `select * from analytics.install_sources;`. Compare channels by `came_back` and
`back_after_7d` as a share of `installs`, per country.

**Daily note open rate:** the `notify` job adds its totals to `note_stats` each run (sent, failed, phone
gone, reading not ready, per platform; no account id). `analytics.note_open_rate` divides note taps by
notes sent. **Countries:** from the city each person picked (its time zone, mapped to a country with the
app's own GeoNames list in `analytics.tz_country`), not from the phone or the network, so no new data
is collected for it.

## 6b. One query for the headline numbers: "Sitara numbers" (Hitesh, 12 Dec 2026, launch day)

**What it is.** One read-only query that answers "how are we doing right now?" in a single table, so
nobody has to remember which view to open. It lives in two places, the same query in both:

- the Supabase SQL Editor, as a saved query called **Sitara numbers** under **Favorites**;
- this repo, `supabase/queries/sitara-numbers.sql` (the copy of record: if you change one, change both).

It only reads (`select`), never changes anything, so it is safe to run as often as you like.

**How to run it.** Supabase dashboard, project Sitara, left bar **SQL Editor**, then in the list on the
left open **Favorites**, click **Sitara numbers**, press **Run** (or Cmd+Enter). The table appears below
the query. Saved queries are private to the Supabase account that saved them (the
login Hitesh uses for the dashboard); another team member must save their own copy from the repo file.

**Why it was built.** On launch day (iPhone public on 12 Dec 2026) Hitesh wanted the numbers at once and
by himself, without asking anyone. The views in section 6 answer one question each and count by UTC
week or day; this query puts the launch questions side by side, in India time.

**Columns.**

| Column | Means |
| --- | --- |
| `today_ist` | since 00:00 today, India time (Asia/Kolkata), whatever time zone the dashboard is in |
| `last_7_days` | the last 7 x 24 hours up to now |
| `all_time` | everything stored |

**Who is left out.** Every account whose saved first name is Hitesh or Richa (the two testers;
there were 23 such test profiles on 12 Dec because each reinstall makes a new account). A new account
that has not saved its birth details yet has no first name, so a tester's fresh install counts until
they finish onboarding. Accounts that were deleted are gone from every table and are not counted.

**Rows.**

| Row | What it counts | Where from |
| --- | --- | --- |
| New accounts | installs that opened the app (each install makes an anonymous account at first launch, D47) | `auth.users.created_at` |
| Finished birth details | people who gave consent and saved their details (end of onboarding) | `profiles.consent_at` |
| Install: platform / via / source | one row per channel: `ios` or `android`; `via` is `invite`, `link` (our sitara.today/get link), `campaign` (tagged ad), `store` (found in the store) or `unknown`; `source` is the label on the link, e.g. `whatsapp`, `instagram`, `site` (the website's own button). See 6a | first `install` event per account |
| People who opened the app | different people who opened at least once in the period | `open` and `note_tap` events |
| Opens (total) | every open, so 1 person opening 5 times counts 5 | same |
| Opens from the daily note | opens that came from tapping the daily note | `note_tap` |
| People who opened "Why this reading?" | different people who opened the reason behind the reading | `why_open` |
| People who looked at Tomorrow | different people who tapped the Tomorrow tab | `tab` |
| Daily note: said yes | answers of yes to the daily note ask | `note_prompt` |
| People added | people saved in "People" (step 1 of the friend loop) | `person_added` |
| Invites sent to share sheet | invites handed to WhatsApp or another app (the phone cannot tell us if it was then sent) | `invite_sent` |
| Invite links created | invite codes made on the server | `invites.created_at` |
| Good wishes sent to share sheet | good wishes handed to the share sheet | `wish_sent` |
| Share cards sent to share sheet | Today or "You and X" cards shared | `share_card` |
| Ask Sitara / coming-soon taps | taps on coming-soon doors and Ask Sitara (demand for paid features) | `fake_door`, `ask_sent` |
| Invite link taps | people (not link-preview bots) who opened an invite link; only an all-time total is kept | `invites.taps` |
| iPhone sitara.today/get taps waiting to match | iPhone taps on our /get link in the last hour that have not yet been matched to an install | `install_taps` |

**What it cannot tell you.**

- **Clicks on sitara.today/get per source.** They are not stored: an iPhone tap is kept for one hour only,
  so it can be matched to the install (6a), and an Android tap goes straight to Google Play, which hands
  the label to the app. So the "Install:" rows count people who installed **and opened**, not clicks.
  For raw clicks use Cloudflare's analytics for sitara.today, App Store Connect (Analytics, Acquisition)
  or the Play Console.
- **Store installs.** Someone who installs but never opens is not counted here; the stores count them.
- **iPhone `unknown`.** An iPhone install with no source either came from an App Store search or a
  direct App Store link, or tapped our link but the one-hour match failed (for example a different
  network between tap and open). Read it as "not from a tracked link we could match".

**Changing it.** Edit `supabase/queries/sitara-numbers.sql`, run it in the SQL Editor to check it, paste
it over the saved **Sitara numbers** query and save (Cmd+S), and update this table in the same commit.
Keep it read-only: no `insert`, `update`, `delete`, `create` or `alter`.

## 7. Privacy and store labels

- **Install source (v0.9.7)**, a change to the existing "Install source" row of the privacy policy, for
  Hitesh to approve: "Which ad, web page or friend's invite led to the install, as a short label such as
  "instagram". On Android it comes from Google Play's install referrer. On iPhone, from a tap on a
  sitara.today link in the hour before the install, matched without storing your network address. It
  is kept with your app usage records, tied to your anonymous account, used to see which channels bring
  people who keep using Sitara, never for advertising, and deleted with your data." Store labels: no new
  type (it is part of App interactions / Product Interaction, already declared; not tracking, because it
  is never combined with other companies' data).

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
