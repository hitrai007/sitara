# Next build queue

Changes approved for the build after 1.0.0 go here, with the why. When an item ships, move it to
`docs/CHANGELOG.md` and update `docs/HANDBOOK.md` in the same commit.

**App: 1.0.2 (the greeting, next section, plus the "Slow patch" row label) is built and waiting for the stores.** 1.0.1 (next section) went out on 8 Dec 2026. Build 20 (8 Dec 2026) is a fix, not a queued change: a reinstall starts fresh, handbook 8.5. Ask Sitara's questions went out in build 19 on 8 Dec 2026 (below, for the why). Everything else that was queued here went into 1.0.0 (build 18) on 7 Dec 2026:
how Today arrives, the midnight fixes, Reduce Motion, both launch screens, the daily note card, the
one-note-a-day docs and the iPhone privacy file. How and why: handbook 8.3 and `docs/daily-note.md` 8.

## 1.0.5 (BUILT 15 Dec 2026, build 30, branch `claude/project-thread-ijce7r`; SQL 0012 RUN on the live database 16 Dec 2026 about 1:05pm IST and verified; functions deployed 16 Dec 2026 about 1:05pm IST from b757391 (person v13, events v8, notify v6; the 1:15pm notify run returned ok, 0 sent, 0 failed); uploaded to TestFlight 16 Dec 1:14pm IST; Android APK/AAB in ~/Desktop/sitara-play/; not merged, tagged or submitted; rollback = redeploy functions from main 48983cd): friends who leave or come back, old accounts, the welcome screen, the good-hour note (Hitesh, 12 to 15 Dec 2026)

**Build 31 (17 Dec 2026) replaces build 30.** It holds what Hitesh asked for after trying 30 on his phone: the new
welcome screen (item 9), kinder words on "You and Riya" (`docs/pair-view.md`), times on one line, the note confirmation
that now leaves by itself, and the Today / Tomorrow switch that greyed both buttons. Uploaded to TestFlight 17 Dec
2026, 1:03am IST, from commit eb8462a on `claude/project-thread-bh63nt`. Play bundle: `~/Desktop/sitara-play/sitara-1.0.5-31.aab`,
not uploaded yet. No server change. Not merged, tagged or submitted to a store.

**Status.** Hitesh froze the list and gave the go on 15 Dec 2026 ("lets also finalise and release the
next build with all the changes that we have discussed and kept in pipeline"). Everything below is
built, with tests (app 153, `notify` 5, engine 71). The engine headline coherence fix is server-only and
ships on its own (thread "Make people come back to Sitara"); it is not part of this build.

How each item was built, and where:

| # | What | Where | Server step |
| --- | --- | --- | --- |
| 1 | A friend who deleted their data goes back to "added by you" | `person` returns `link_gone: true` only when the link row is really gone (not on a query error, not when only the chart is missing); `PersonDays.settleLink` in `services/person_days.dart` | deploy `person` |
| 2 | Same friend joining again: no duplicate | Same link: `accept_invite` moves the link to the new account only when the first name and birth date match (`supabase/0012_build_105.sql`). New link: `sameFriend` + `joinedLater` in `features/people/invite_consent.dart`, used by `_friendLoop`; the newest link wins | run SQL 0012 |
| 3 | Delete accounts unopened for 12 months | `delete_unopened_accounts()` + daily cron `sitara-unopened-accounts` at 03:40 UTC (SQL 0012). The privacy line is live on sitara.today (policy dated 12 December 2026, checked 16 Dec) | done: SQL 0012 run 16 Dec 2026 |
| 4 | Pair line glow for people added with a birth time | `pairLineHasHour` in `features/people/friend_screen.dart` | none |
| 5 | Setup events as they happen | `onboarding_flow.dart`: flush after the consent tap, after each step and on pause; `Analytics.log` drops everything before consent | redeploy `events` |
| 6 | Good-hour note option | Card in `home_screen.dart` (`_NotifyAsk`, asked once at the end of the first reading); choice in `note_time_sheet.dart`; `push_devices.note_mode` + `save_push_device(..., p_mode)` (SQL 0012); `notify` sends at the hour's start (`hourMinutes` in `notify/pick.ts`) | run SQL 0012 BEFORE the app ships, deploy `notify` |
| 7 | Note delivery fix | PR 23 merged into this branch | deploy `notify`, `events` |
| 8 | Screen names | PR 19 merged into this branch | none |
| 9 | Welcome screen, consent on the birth date screen | `intro_step.dart`, `birth_steps.dart`, `onboarding_flow.dart` | none |

Order matters for item 6: the 1.0.5 app sends `p_mode` when it registers a phone, and a server without
SQL 0012 rejects that call, so run SQL 0012 before any 1.0.5 build reaches testers. Older apps keep
working after it (they leave `p_mode` out and get the default, `time`).

The note text in item 6: the mockup's example ("Your good hour has started. It runs to 5:59pm, and
suits paying a bill...") needs new engine lines. 1.0.5 sends the engine's existing, validated
"during" line instead ("You're in your good hour now, until 5:59pm."), which `notify` already picks
when a note goes out inside the hour. A richer line can follow with the engine coherence work, with no
app change.


Hitesh asked what happens to a joined friend in his app when that friend deletes the app or
reinstalls it. Checked against the code on 12 Dec 2026 (`supabase/0001_friend_links.sql`,
`supabase/0009_analytics.sql`, `supabase/functions/person/index.ts`, `_friendLoop` in
`app/lib/features/home/home_screen.dart`). He asked for both fixes below to go into the next build.

Background, in plain words: when Riya says yes to your invite, the server keeps a link
(`friend_links`) between your account and hers. Her birth time never reaches your phone. The server
uses her own saved chart to work out your hour together. Your phone marks her "JOINED" once and
never unmarks her.

**1. A friend who taps Delete my data still shows as "JOINED".** Delete my data removes her account,
and the link goes with it (`on delete cascade`). Your phone is never told. It keeps saying JOINED and
keeps drawing the glow and the meeting rings. The `person` function now has no link, so it works out the
hour from the details on your phone, which have no birth time. The hour is a guess shown as if it were
exact. Fix: when `person` says the link is gone (`link_gone: true`; built that way instead of reading
`linked: false`, which also happens when only the friend's chart is missing for a moment) for someone
the phone has as joined, quietly set them back to "added by you" (rough hours, no glow, the "Once they join Sitara too" line). Say nothing loud;
she may simply have left.

**2. A friend who reinstalls and joins again can appear twice.** A reinstall gives her a new
anonymous account (Android backup is off, build 20).
- If she taps the same old link, `accept_invite` ignores her (`on conflict (code) do nothing`) but
  still tells her it worked. You stay linked to her abandoned old account, so anything she changes on
  the new install never reaches you.
- If she taps a new link from you, your phone adds a second "JOINED" Riya. A new "Find our hour" only
  claims a link for someone who has none yet (`invite_compose.dart`), so the new link matches nobody.

Fix, about 10 lines in each place:
- Server: when a link is accepted again, move it to the new account and details (`on conflict (code)
  do update`) instead of ignoring it. Needs a small SQL file run in the SQL Editor.
- App: before adding someone from a link the phone doesn't know, look for an existing person with the
  same name and birth date and attach the link to them.

**4. The pair day line skips the glow and the rings for someone you added with a birth time
(Hitesh, 14 Dec 2026, on Android 1.0.4).** "You and Richa" (added by you, birth time typed in) showed
"Your hour together 9:44 to 10:39am" but a plain line, with no glow and no meeting rings. 1.0.4 drew
them only for a friend who joined through your invite (`_line` in `friend_screen.dart`:
`joined && pd.hasHour`). The rest of the screen already treats the hour as exact when the friend joined
OR their birth time is known (`f.joined || f.timeKnown()`). Fix: use that same rule for the line, plus
a test. Someone added without a birth time still gets no glow, because their hour is a rough guess.

**3. Delete accounts nobody has opened for 12 months (Hitesh, 12 Dec 2026).** When someone just
uninstalls, their account and birth details stay on the server for good. If they reinstall, they get
a new account and can't reach the old one to delete it. GDPR and the DPDP Act expect personal data to
be kept no longer than needed (storage limitation). Rule: a daily `pg_cron` job deletes the
`auth.users` row of any account whose `profiles.last_open_at` (set by `refresh` on every open, SQL 0008)
is more than 12 months old, or which never opened and was created more than 12 months ago. Every user
table cascades from `auth.users` (SQL 0003), so their profile, readings and friend links go with it. A
friend linked to them then drops back to "added by you" through fix 1. Also: one line in the privacy
policy ("If you don't open Sitara for 12 months, we delete your account and everything in it."),
wording approved by Hitesh 13 Dec 2026; it goes live on sitara.today/privacy together with the job. Nothing is old enough to be deleted yet (the oldest
accounts are from early December 2026), so there is no hurry beyond having the rule in place.

**5. Send setup activity as it happens (growth thread, approved by Hitesh 15 Dec 2026).** Today the
app sends its anonymous usage events only from Home (on start and pause) or once 20 are queued. So
anyone who quits during setup leaves an anonymous account with no events and no install tag. Between
13 and 15 Dec there were 4 such accounts, including Hitesh's own fresh App Store test at 6:07pm IST on
15 Dec, and we can't tell someone from an ad who stopped halfway from someone who never tapped Begin.
Fix: in `onboarding_flow.dart`, call `Analytics.flush()` after the consent tap and after each setup
step (`_go`), and flush when the app is paused during setup (a lifecycle observer). Nothing is sent
or even queued before consent, which since item 9 is Continue on the birth date screen. No new fields: the install tag and `onboard_step` (with the birth-time mode) as
today. The server's allowed list is unchanged, and the privacy policy's usage line (6 Dec) already
covers it. About 20 lines, a test and a note in `docs/analytics.md`. Payoff: per ad tag, how many
opened, tapped Begin, and the step where they stopped.

**7. Daily note delivery fix (approved by Hitesh 13 Dec 2026; owned by the thread "Add daily
notifications and time picker"; commit c94a74d, now [PR 23](https://github.com/hitrai007/sitara/pull/23),
not merged yet).** On iPhone, registering for the note fails right after the person taps
Allow, because Apple's push token isn't ready yet, so almost no one on iPhone gets a note. Also,
`notes_on` was set before the token was saved, so the server thought notes were on for phones it could
not reach. The fix reports a failed save, retries iPhone registration, sets `notes_on` only after the
save succeeds, and the `notify` job clears `notes_on` when a person's last device is gone. Ship with the
build: merge PR 23, run `sync_supabase` first, then redeploy the `notify` and `events` Edge Functions.
Check: a fresh TestFlight install on an iPhone, say yes to notes, then confirm a `push_devices` row
appears for that phone. Item 6 depends on this.

**6. The daily note can arrive when your good hour starts (Hitesh, 15 Dec 2026, thread "Make people
come back to Sitara").** After someone's first reading, ask once whether they'd like one short note a
day, with three choices: "When my good hour starts" (the default; the time moves each day), "At a time
I pick" (today's daily note, `docs/daily-note.md`) and "Not now". If the good hour falls outside 7am to
9pm, that day's note goes in the morning instead. Still one note per phone per day. Example note: "Your
good hour has started. It runs to 5:59pm, and suits paying a bill or planning your spending." Log which
choice is picked. Mockup: the Note artboard in https://claude.ai/artifact/RWSYomz3h2svJLt2t9QM58 .
Why: the good hour is the one moment Sitara is most useful, and a note at that moment is a reason to
open the app that a fixed 7am note is not. Depends on the note delivery fix (commit c94a74d, from that
thread), which is also in 1.0.5.

**9. A welcome screen that says what Sitara does, and consent on the birth date screen (approved by
Hitesh 15 Dec 2026, 11:17pm IST, thread "Rework the App Store listing story").** Spec:
`/mnt/project-files/appstore-listing/story-2026-12-15/welcome-screen-spec-1.0.5.md`; mockup
https://claude.ai/artifact/88FviuzMbWMfMabFQ8wLvz (Welcome artboard; the spec wins where they differ).
Why: store downloads reached the first screen and quit there or in setup. The old screen said "How is
your day?" and "What the day ahead is like, and when it turns.", which did not say what the app does.
Build 31 (Hitesh, 16 Dec 2026, after trying 30 on his phone) puts the words back on the left, under the bindu, and
holds them until the stars have met and become it (HANDBOOK 4.2). Settled 16 Dec 2026: the bindu
sits above the words, under the small wordmark (layout A). An idea not taken: the stars becoming the dot of the "i" in a
larger wordmark. **Parked by Hitesh, 16 Dec 2026 ("lets park this discussion on the appearing of words later"): how the
words appear.** **Changed 17 Dec 2026**, after he tried build 31 and saw "this whole block of text coming at once": "How is your day?" is now the headline and
the promise two smaller lines split at the comma, and headline, line, line and Begin arrive one at a time (2.9, 4.1, 4.85, 5.85 s; HANDBOOK 4.2).
Anything beyond that, such as a word-by-word reveal, stays parked. Do not build the following without a new go from him. Hitesh (16 Dec) found the text "too fast, too non personal, too non soft". Proposal, playable in
`design/welcome-text/index.html` (https://claude.ai/artifact/FiL1iUVSmUihzDJSszW46x), with Fable's opinion taken in: Sitara
speaks only when meeting you (welcome screen, invite versions, "Your day is ready", the first headline once ever) and
stays still everywhere else (setup questions, sign reveals, waits, the daily reading, People, sheets). Whole phrases, not
single words (14 separate starts read as a quick wipe), fade over about 1.5 s from the bindu's lavender to ink, with
silences between; the bindu takes a small breath before each. Proposed welcome words: "Good evening." / "How is your
day?" / "Let's see how today is likely to feel, and which hour suits you best." Of this, only whole phrases with pauses between them is built. Build 30, centred: the wordmark and stars, a small dusk line "How is your day?", the headline "See how today
is likely to feel, and the hour that suits you best.", and Begin. Nothing else. Invite versions keep
their own words but lose the consent line too. The consent line, word for word as approved on 4 Dec,
now sits under Continue on the birth date screen, the first screen that asks for a birth detail; that
tap is the agreement (D83). `consentAt` is set once there, then the install source is logged, then the
`consent` step, then events start going (item 5). The welcome, name and birth date screens log nothing.

### 8. Screen names match the screens (approved by Hitesh 11 Dec 2026, PR 19)

**Built on branch `claude/project-thread-zxho9s`, PR for review.** While naming every screen
(`docs/SCREENS.md`), three small changes came up and Hitesh approved all three:

1. The People sheet (tap the Greeting) is titled **"Your people"** instead of "This day is for". Why: the
   old title is a sentence, so nobody could use it as the sheet's name; now the words on screen and the
   agreed name are the same. (`features/people/day_for_sheet.dart`)
2. The Day line sheet (tap the Day line on Today) is titled **"Where you are today"** instead of "Your
   day". Why: "Your day" is also what the Greeting shows when no name is set, so two different things
   had the same words. (`features/home/home_screen.dart`, `showDayArcSheet`)
3. **Old code removed**: `HourBlock`, `ChapterList` and `AreaList` in `features/home/home_widgets.dart`,
   from designs before the v5 reading. Nothing showed them. No visible change.

Copy and code only: no server change, no data change, nothing for the stores. Needs: Hitesh's merge, then
it rides along in the 1.0.5 build with the version bump.

## 1.0.4: the rubber-band pull, a visible Today reveal, plain pair words (approved by Hitesh 11 Dec 2026)

**Built on branch `claude/project-thread-ijce7r`, on top of 1.0.3, in PR 16.** Hitesh's feedback on
1.0.3 (26), consolidated into nine items and designed in the mockup
https://claude.ai/artifact/A9tDFudBkFb133RBPdXRJh (every motion detail tried and chosen there), with
Fable's review of the words. Plus one bug: Yesterday after a skipped day. What and why:
`docs/pair-view.md` sections 2 (plain-words pass), 3 (card), 4 (pull), 4b (pair day line); handbook 8.3
(pull, Today reveal, skipped day) and 8.4 (pair view, adding someone). Needs, in order: Hitesh's review,
merge PRs 14 and 16, deploy every function that imports `engine/src` plus `refresh` (the skipped-day
write), then the 1.0.4 build with the version bump. Build 27 (Mac only, unpushed: the 1.0.3 dot no longer
hanging below the line) is superseded by the new pull and can be dropped. Not in this build, on purpose:
frame rate (parked), the love-interest flow (birthday and city, no birth time; its own design pass),
check-ins sent to the server and the Rs 299 report changes (phase 2).

## 1.0.3: "You and Riya" with substance, and pull to refresh (approved by Hitesh 11 Dec 2026)

**Built on branch `claude/project-thread-ijce7r` (on top of 1.0.2 build 25), PR for review.** Hitesh's
1.0.2 test with Richa joined (10 Dec): the pair view was thin, the hour on Richa's day differed from her
phone, no hour together showed after 8pm, and a friend joining needed an app restart. What, why and every
rule: `docs/pair-view.md`; handbook 8.3 (Pull to refresh) and 8.4. Needs, in order: Hitesh's review,
merge, deploy of every function that imports `engine/src` (the `person` answer gains fields; old apps keep
working), then the 1.0.3 build with the version bump, then the website privacy line with the store release.

## 1.0.2: a warm greeting that notices the moment, and lands first (approved by Hitesh 9 Dec 2026)

**Built on branch `claude/project-thread-qy435i`; Hitesh holds the store release until 1.0.2 is approved.**
Canvas (lines and order, version 3): https://claude.ai/artifact/UVenw1vKsXevRJbJ5aX7qw. Motion mockup:
https://claude.ai/artifact/8AV4qHSiokSfyYb6qqqSdv.

- **Why:** Hitesh wants Sitara to have a personality made of many small moments (Claude's "Up late,
  Hitesh?" was the spark). The greeting is the first one. Personality as a whole is a separate
  workstream still to be discussed.
- **What:** on your own Today the name row picks, in order: birthday (and New Year), "Nice to meet you",
  "Good to see you" (after 4+ days), "Good timing" (inside the good hour), "Up late?" (11pm to 4am),
  "Up early?" (4 to 5am), "No rush today" (slower day, slow part still ahead, before 5pm), else the plain
  hello. Capped: each of the good hour, late, early and no-rush lines on at most 2 days in any 7, one a day.
- **Greeting first:** the greeting shows as the launch mark fades; the reading follows 300ms later. While a
  day is written, the greeting sits at the top of the writing view.
- **Reviewed by:** Fable and Grok; Hitesh then rejected "The quiet hours", "Early hours" (not plain) and
  "Enjoy today" (hurts on a real bad day). Full rules and reasons: handbook 8.3.
- **Cost:** none. On the phone only, no server, no AI.
- **Also in 1.0.2 (build 25): visits count only after setup** (Hitesh approved 10 Dec 2026). On a fresh
  install he closed and reopened the app on the date wheel to check the stutter; each launch counted as a
  visit, so his first Today showed the plain hello instead of "Nice to meet you", and the daily note card,
  which must never show on the first visit (D30). Now the first visit starts at "Begin" and a new visit
  needs 30 minutes away, the greeting's rule. Handbook 8.3.
- **Also in 1.0.2:** the hours row label "Leave empty" becomes "Slow patch" (Hitesh approved 9 Dec 2026),
  matching the server's words; preview mocks regenerated.
- **Also in 1.0.2: the onboarding stutter is fixed** (Hitesh approved 9 Dec 2026). He saw frames drop
  "when the keyboard moves" on the name and birth date screens since v0.9.6; birth time and city search
  were smooth. Cause: the keyboard slid while a screen was cross-fading (the name screen opened it on its
  first frame; it was still closing as the birth date screen faded in). Now the keyboard opens once the
  name screen has arrived, and Continue and Back wait for it to be fully down. v0.9.7 meant to do the
  second part but read the keyboard height from a place that always says 0, so it never waited.
  Handbook 4.2. Nothing on screen looks different.
- **Also in 1.0.2 (build 24): Yesterday on your first day** (Hitesh: "Lets fix it please", 9 Dec 2026).
  On a new install, Yesterday said "Your first day with Sitara is today" for the whole first visit. The
  server writes yesterday a few seconds after today (D84), but the phone never looked again until the
  app came back to the front. Now the tab asks the server, and on day one waits up to 30 seconds with
  "Putting yesterday in words". Handbook 8.3 and 10.4.
- **Also in 1.0.2: the date and time wheels rise in smoothly** (Hitesh approved 10 Dec 2026, after testing
  build 24: the name screen was fixed, but both wheels "stutter for a bit" as they come up). The wheels
  were redrawn on every frame of their rise; now they are drawn once and moved. Handbook 4.2.

## 1.0.1: late in the day, Today keeps its own good hour (approved by Hitesh 8 Dec 2026)

**Shipped in 1.0.1 (build 21), on TestFlight 8 Dec 2026.** Mockup approved by Hitesh: https://claude.ai/artifact/3kagH6uSF8QFTZw8UtQUM8
(file `design/mockups/late-day-today.html`).

- **In 1.0.0:** once today's good hour is over and it is 5pm or later in the city, Today shows a full "Tomorrow's good hour" block
  (`WindowLine? tomorrow`, state `after`, in `app/lib/features/home/reading_v5.dart`).
- **Change:** Today shows its own hour as done ("Your good hour was 2:55pm") and a small "See tomorrow"
  link that opens the Tomorrow tab.
- **Why:** the block repeats the Tomorrow tab, so late in the day Today has nothing of its own. Each tab
  should show only its own day.
- **Settled in the mockup:** it starts at 5pm as before; a day with no good hour shows only the link.

**Related server bug (found, fixed and live 8 Dec 2026):** that block could name a
different hour from the Tomorrow tab. See `docs/ENGINE.md` section 11, "Tomorrow's good hour".

## Build 19: Ask Sitara's rotating questions show the real reasons people come (approved 7 Dec 2026)

**Why.** Ask Sitara is still "Coming soon" and will become the paid flow. Its typing placeholder
(`askExamples` in `app/lib/features/home/ask_sitara.dart`) today builds questions from the reading,
such as "Why is my evening a slow patch?" and "Where should my desk face?". Hitesh wants it to show the
questions people will really bring, so the tile works as a demand test. Tapping it still says
"Coming soon": no free answer and no sneak peek.

The new set, in plain words and within the content rules (Sitara says what a time suits, never what will
happen, and never blames anyone):
- "Why does today feel heavy?"
- "Why did that talk go wrong?" (softer than "Why did I have that fight?", and blames no one)
- "Is this a good week to decide?" (Sitara does not answer yes or no to "Should I...")
- "Is tonight good to talk to Riya?" (the first person added, as today; without anyone added: "Is tonight good for a hard conversation?")

**Built 7 Dec 2026** as 1.0.0 (build 19). Uploaded to TestFlight on 8 Dec 2026, right after the engine
upgrade (rules v2) went live; Hitesh uploads the Play file.

Which question pulls most: tapping the field also logs which question was showing, as a number
(`fake_door`, door `ask_sitara`, `opt0` to `opt4`; `docs/analytics.md` 5). Never the person's words. It uses
an event the server already accepts, so it needs no SQL, no deploy and no new privacy line.

**Decided with it (Hitesh, 7 Dec 2026):** the free app gets no "ask, then tell" door at launch. Nothing is added
to the reading screen. Explaining why a day feels heavy belongs to the paid Ask Sitara, under the
honesty rules in the design doc (https://claude.ai/artifact/BPgxj3GAYGxosuahuBQ9KP): one real reason
the reading already worked out, with its end time, or plainly "your sky is light". The "Who with?" path
(with Add someone, and no invite sent while things are tense) is part of that later design.

**Considered and dropped (Hitesh, 7 Dec 2026):** a preview where tapping the tile opened the Ask Sitara
chat screen with one example conversation and "Tell me when it's ready" (mockup
https://claude.ai/artifact/FFpcYBijnU6Gbs6h2BvDuF). Too much for now. The tile stays a plain
"Coming soon".

## Website: iPhone invite links lead nowhere useful yet

In the website repo (`hitrai007/sitara-web`), `functions/_lib/stores.js` still has `IOS_BETA_URL` and
`IOS_APP_STORE_ID` empty. So an iPhone that taps an invite link (`sitara.today/i/CODE` or `/get`)
without the app installed sees the "Sitara is coming to iPhone" page. Set `IOS_BETA_URL` to the public
TestFlight link once Apple's external beta review passes, and `IOS_APP_STORE_ID` (App Store Connect >
App Information > Apple ID) once the app is live. Website change only, no app build.

## Server only, built, waiting (not part of the app build)

- **One story per reading (17 Dec 2026, approved by Hitesh, branch `claude/project-thread-sq6wv1`).**
  Engine only: line under the headline by area and direction, area named in the good-hour part, area
  row always first with action labels, skips, writer-v6 guard, feel labels "Ordinary" and "Slower".
  DEPLOYED 17 Dec 2026 2:12am IST with the Fable audit fixes (refresh v19, person v15, nightly v18, collect v18;
  first deploy 12:40am was v18/v14/v17/v17, from a local merge
  with the 1.0.5 branch; do not redeploy these from main until both PRs are merged). No app build needed. **App follow-up (not built):** the app's own `Band.label` still says "Even" (pair view and
  someone else's day bands); rename to "Ordinary" in the next app build to match. Details:
  `docs/review/reading-lines-2026-12-17.md`.

**Headline agrees with the day part rows.** At 10:19pm on 6 Dec the headline said "An even evening"
while the Evening row said "A slow patch". The headline was taken from a different measure than the
rows. The fix takes headlines from the part shown, and says "An even evening, after a slow patch
until X" when a slow patch came first. Built in the engine (commit `f4e1bbc`, branch
`claude/headline-agree-1796577139`, on Hitesh's Mac, not yet on GitHub). It waits for Hitesh's "push"
and then "deploy" (all six functions). Readings already seen do not change; new ones use the fix.

**Dumb-proof small things and good-hour lines (approved by Hitesh 9 Dec 2026).** 26 "one small
thing" texts, 6 "why" lines and 15 good-hour lines reworded or tagged daytime only, so every line has
one obvious action, no idioms, and nothing that fails late at night or involves strangers or strain.
Trigger: "Name how you feel right now in one word." (say it? write it?). Only `engine/src/content.ts`
changed, plus tests and docs; ids are unchanged. List with reasons:
`docs/review/small-things-2026-12-09.md`. Goes live with the next engine deploy from main (the
functions that write readings: refresh, person, nightly, collect). No app build.

**Reading copy, round 2 (approved by Hitesh 9 Dec 2026).** "Slow patch" becomes the one name for
Rahu kaal, every "Otherwise," goes, and money, area, day-part, theme and good-hour lines get one clear
meaning; the AI writer gets rule 15 (`writer-v5`). Server part: `engine/src/reading.ts`, `content.ts`,
`writer/prompt.ts`; goes live with the next engine deploy (refresh, person, nightly, collect).
List with reasons: `docs/review/reading-copy-2026-12-09.md`.

## App: waiting for the next app build

Nothing waiting. The "Leave empty" to "Slow patch" row label (approved 9 Dec 2026) went into 1.0.2 with the
greeting, with the preview mocks regenerated (`tools/make_readings.py`).

## Already shipped, not in this list

Checked in the code on 7 Dec 2026, so nobody queues them again:

| Item | Shipped in | Where |
| --- | --- | --- |
| Daily note explainer with a sample note (approved 5 Dec, mockup https://claude.ai/artifact/MCYqC9WsLSPjRBvjjFYAii) | v0.9.5 | commit `0662c99` |
| Today and Tomorrow read the same: theme carry-over wording ("Today is still a people day, but quieter than yesterday") and no headline repeating across Yesterday, Today and Tomorrow | v0.9.6 | commit `f70cb9f`, engine templates, writer rule and validator |
| "The awkward task feels lighter early on" presumed a task; part lines now use "if" ("If there's a task you've been putting off...") | v0.9.6 | commit `f70cb9f` |
| "Suits today's Moon" on the Tomorrow tab now follows the tab ("Suits tomorrow's Moon") | v0.9.6 | `SmallThingV5` in `app/lib/features/home/reading_v5.dart` |
| One small thing replaces the remedies (D101: one easy, free action tied to a planet in the day's sky) | engine and app on main since 5 Dec; in the v0.9.7 app and the server deployed for it | commits `d77fc4e`, `e3f358a` |
