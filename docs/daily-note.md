# The daily note (push notifications)

Built 4 Dec 2026 on branch `claude/project-thread-dt3xqp`, rebased on `main` (v0.9.2) on 5 Dec.
Hitesh finished the Firebase side on 5 Dec 2026 (section 6, steps 1 to 6). Mockup and the
decisions behind it: `design/mockups/daily-note.html`, published at
https://claude.ai/artifact/X1LmauiwV7cXxruEDZEJya. Hitesh approved "build as recommended" on
4 Dec 2026.

This page explains what the daily note is, why it works the way it does, every moving part, and the
one-time setup. A new developer should be able to run, change or debug it from this page alone.

## 1. What it is, in one paragraph

Once a day, at a time the person picks (7am unless they change it), Sitara sends one short
notification with that day's good hour, for example "An ordinary day. 8:22am is a good hour for
getting moving on something." It is the main habit loop behind the launch targets (D5:
notification opt-in above 60%, D7 retention above 25%, D30 above 10%). Sitara is not a morning app,
so the time is the person's choice; 7am is only the default because D30 (the decision that a 7am
note is the daily habit) set it.

## 2. Product rules (and why)

| Rule | Why |
| --- | --- |
| Ask ONCE, at the end of the first reading: on Today, once the reader reaches the remedy (1.0.5, Hitesh 15 Dec 2026; replaces "never on the first visit, twice ever", D30, v0.6.0). People already asked twice under the old rule are not asked again. | Value still comes first: the ask follows a whole reading. But waiting for a second visit missed nearly everyone: 0 of about 25 real users opened on a second day (15 Dec 2026), and the note is what brings people back. |
| The phone's own permission prompt appears only right after "Yes, please". Never a cold prompt. | Android 13+ lets an app show the system prompt only twice in its life, and a cold "Allow notifications?" with no context is mostly declined. |
| After "Allow": a one-line confirmation, "Your note comes at 7am each day.", with "Change". No extra screen. | Most people keep defaults; one fewer step between yes and done. |
| Two kinds of note, still one a day (1.0.5, Hitesh 15 Dec 2026): **"When my good hour starts"** (the default; the time moves each day) or **"At a time I pick"** (a fixed time, as before). If that day's good hour starts before 7am, or at 9pm or later, the note comes at 7am. | The good hour is the moment Sitara is most useful, and a note at that moment is a reason to open the app that a fixed 7am note is not. The 7am to 9pm window keeps it from waking people or arriving at bedtime. (On 4 Dec 2026 Hitesh started with the fixed time as the simpler habit to test; the good-hour mode reuses the same plumbing.) |
| Times are in the person's profile city, in 15 minute steps. | Hard rule: never the phone's zone (a traveller's phone can lag). Quarter hours cover every real time zone, including +5:30 and +5:45. |
| The note plays Sitara's own soft bowl tone, about a second, with no vibration (Hitesh picked it from three candidates, 4 Dec 2026). | A silent note mostly goes unseen, which defeats the habit loop; the phone's default ping is jarring. D32 (sound off by default) is about sound inside the app, not the note. People can change or mute it in the phone's settings ("Daily note" channel on Android). |
| People who tapped "Yes, please" on the old "almost ready" card get "Your daily note is ready" once. | Their yes was to a promise; we keep it, but the phone still needs its own prompt. |
| No iPhone "provisional" (quiet) notifications. | They skip the ask, but they land silently in Notification Centre and almost nobody sees them. |

## 3. What the person sees

1. **The ask card** (`_NotifyAsk` in `app/lib/features/home/home_screen.dart`). Since 1.0.5 (mockup:
   Note artboard in https://claude.ai/artifact/RWSYomz3h2svJLt2t9QM58): "Want one short note about
   your day?" / "One a day, never more. Choose when it comes." then three buttons: **"When my good
   hour starts"** (filled, the default), **"At a time I pick"** (outlined; after the phone's prompt it
   opens the time sheet) and **"Not now"**. The choice is logged as `note_prompt` `hour`, `time` or
   `later` (`docs/analytics.md`). Before 1.0.5 the card read "Want your good hour each day?" with a
   sample note and "Yes, please". Builds without Firebase keep the old honest copy ("Daily notes are
   almost ready...").
2. **The phone's prompt** (Android 13+ and iPhone; older Android allows by default).
3. **Confirmation**: allowed gives "Your note comes as your good hour starts, once a day." (or, for a
   fixed time, "Your note comes at 7am each day.") with "Change" (opens the time
   sheet). Declined gives "No problem. You can turn it on in Settings any time."
4. **The time sheet** (`app/lib/features/settings/note_time_sheet.dart`): title "Your daily note",
   then "Once a day, a short note with your good hour, so you know when the day is easiest. It
   looks like this:", the sample note, "When should it come?", then two choices (1.0.5): "When my
   good hour starts" ("Each day at a different time. Before 7am or after 9pm, it comes at 7am.") and
   "At a time I pick" ("The same time every day, Pune time": the profile city's first name only, so
   "Dehradun, Uttarakhand, India" shows as "Dehradun"). Only "At a time I pick" shows the wheel of
   quarter hours. For the good hour the sample shows today's "you're in your good hour now" line,
   timed "now". Then "Save", and "Pause daily notes" (keeps the time). Save while paused resumes.
   The sheet scrolls and sizes itself to its content, so "Pause daily notes" is never hidden under
   the phone's navigation bar on small screens (seen on v0.9.4).
5. **Settings, "Daily note" row**, four states: "Off. Your good hour, once a day" (tap: the phone's
   prompt, then the time sheet), "Your good hour, each day at 7am" (or, since 1.0.5, "Each day, as
   your good hour starts"), "Paused. Your good hour, once a
   day", and "Off in your phone's settings" with "Turn on", which opens the phone's own notification
   settings for Sitara (`app_settings` package). Builds without Firebase show "COMING SOON".
6. **"Your daily note is ready"**: for people who said yes to the old card. Shown once, on Today,
   when the day opens. "Turn it on" or "Not now".
7. **The note itself**: the **S with bindu** icon (`ic_stat_sitara`, a serif S with a dot above it;
   not the bare Bindu dot, Hitesh 5 Dec 2026), no title on Android (the app name shows), the line
   as the body. Tapping opens Sitara on Today.

**The sample note** (`NotePreview` in `note_time_sheet.dart`, added after Hitesh's v0.9.4 review
asked "what is a daily note?"). A small drawing of the note as it lands on the phone: the S with
bindu icon (`app/assets/brand/note_icon.png`, a copy of the Android `ic_stat_sitara` artwork, tinted
ink), "Sitara", the chosen time (it follows the wheel), and a line. The line is today's real
`notification` line when the phone already has today's reading, otherwise a fixed example: "An
ordinary day. 8:22am is a good hour for getting moving on something." Showing the real line means
people see exactly what they are agreeing to, which is the honest way to ask (G1, no dark
patterns). Mockup: `design/mockups/daily-note-explainer.html`.

## 4. Which line is sent

The engine writes every reading the evening before (the `nightly` job, 6pm in the person's city),
so the line already exists when the note goes out. `supabase/functions/notify/pick.ts`,
`noteText()`, picks by where the good hour is at send time:

| When the note goes out | Line | Example |
| --- | --- | --- |
| Before the good hour | `notification` | "Another slower one. If you can, keep the harder thing for 2:59pm." |
| During it | `home.during` | "You're in your good hour now, until 10:10am." |
| After it | `home.later.headline` | "Your good hour was at 9:18am. The rest of the day runs steady." |

All three are written by the engine and pass its validator (`engine/src/writer/validate.ts`), so
the note always tells the same story as the home screen ("one story per day", reading contract v0).
Without the after-hour line, someone who picked 10am on a day whose hour was 9:18am would be told to
"keep the harder thing for 9:18am".

## 5. How it works

```
Phone                                    Supabase (project kjnpvzagetqrtottsiql)           Google / Apple
-----                                    ---------------------------------------           --------------
"Yes, please" -> phone prompt -> Allow
FirebaseMessaging.getToken()  ---------> save_push_device(token, platform, minutes, paused)
                                          -> push_devices row (one per phone)
                                         pg_cron every 15 min -> notify Edge Function
                                          finds rows whose time just arrived in the
                                          profile city, reads that date's reading,
                                          picks the line ---------------------------------> FCM HTTP v1 -> Android
                                                                                             FCM -> APNs  -> iPhone
```

**Why the server sends it, not an alarm set on the phone.** A phone alarm can only show what the
app last downloaded. Someone who has not opened Sitara for three days would get a three-day-old
line, and reaching people who did not open the app is the whole point of D7 and D30 retention.

### 5.1 Database: `supabase/0007_push.sql`

- `push_devices`: `token` (primary key, the FCM registration token), `user_id` (references
  `auth.users`, `on delete cascade`, so "Delete my data" removes it), `platform` (`android` or
  `ios`), `note_minutes` (minutes after midnight in the profile city, multiple of 15, default 420 =
  7am), `paused`, `last_sent_date` (the city date of the last note, so a phone never gets two in one
  day), `updated_at`.
- Row-level security on, and no access at all for app users. The app writes only through
  `save_push_device(p_token, p_platform, p_minutes, p_paused)`, a `security definer` function that
  inserts or updates the caller's row. If the same token belonged to an earlier account (after
  "Delete my data", a phone keeps its token but gets a new anonymous account), the row moves to the
  caller and its `last_sent_date` is cleared.
- The `sitara-notify` pg_cron job calls `notify` every 15 minutes, using the vault secrets
  `project_url` and `cron_secret` that `0005_schedules.sql` created.

**1.0.5 (`supabase/0012_build_105.sql`):** `push_devices.note_mode` is `time` (send at
`note_minutes`) or `hour` (send as that day's good hour starts). `save_push_device` takes a fifth
argument, `p_mode` (default `time`). The old four-argument function is dropped so a call is never
ambiguous, and apps before 1.0.5 still work because they leave `p_mode` out. Run this SQL before any
1.0.5 build reaches people: the 1.0.5 app sends `p_mode`, which an older server rejects, and the phone
would not be registered.

### 5.2 The `notify` Edge Function: `supabase/functions/notify/`

- `index.ts`: checks the cron secret, loads unpaused devices and their profile city zones, and for
  each phone that is due (`dueDate()`) reads that date's row in `readings`, picks the line, marks
  `last_sent_date` first (so a slow or failed run can never double-send), then sends. A dead token
  (`UNREGISTERED`, app uninstalled) deletes the row, and if that was the person's last phone it also
  sets `profiles.notes_on` to false (13 Dec 2026), so the counts stay true and the nightly batch
  stops writing tomorrow for someone who removed the app. If several sends fail in one run, an email
  alert goes to hello@sitara.today (same Resend alerts as the engine, at most once a day).
- `pick.ts`: pure functions, tested. `cityClock()` (date and minutes in an IANA zone), `dueDate()`
  (due when not paused, the chosen time arrived within the last 30 minutes, and nothing was sent
  today; the 30 minute grace covers one missed run), `noteText()` (section 4), and since 1.0.5
  `hourMinutes()`: for a `hour` phone, the minute today's good hour starts, read from the reading's
  `home.window_lines.best.start` (always written in the city's own zone), or 7am when it starts
  before 7am, at 9pm or later, or the reading has none. For those phones `index.ts` reads today's
  reading first, then checks `dueDate` against that minute. Because the note goes out inside the hour,
  `noteText()` picks the engine's "during" line ("You're in your good hour now, until 5:59pm."). The
  mockup's richer wording ("Your good hour has started... and suits paying a bill") needs new engine
  lines and can follow with the engine's coherence work, with no app change. A good hour that starts
  at, say, 5:04pm is sent by the 5:15pm run (runs are every 15 minutes).
- `fcm.ts`: FCM HTTP v1 without an SDK. Signs a JWT with the service account's private key
  (WebCrypto, RS256), swaps it for a Google access token (cached for its hour), and posts each
  message. Android: icon `ic_stat_sitara`, colour ink, channel `daily_note`, 6 hour time to live.
  Android also names `sound: sitara_bowl` for phones older than Android 8, which have no channels.
  iPhone: `sound: sitara-bowl.caf` (the file must be in the app bundle), collapse id `daily_note`.
- Returns `{ok, sent, gone, failed, no_reading}`. Without the `FCM_SERVICE_ACCOUNT` secret it does
  nothing and says so, so deploying it early is harmless.
- Tests: `node --test --experimental-strip-types supabase/functions/notify/pick.test.ts`.
- Imports `../_shared/common.ts` and `../_shared/alert.ts` from the engine branch (`engine-v1`), so
  it deploys from a tree that has both branches merged.

### 5.3 The app

- `app/lib/services/push.dart` (`Push`): starts Firebase from build-time values (no
  `google-services.json` or Gradle plugin needed), tracks `NoteState` (off, on, paused, blocked),
  asks for permission (`enable()`), re-reads the phone's permission and re-sends the token on launch
  and whenever the app comes back to the front (`refresh()`), saves time and pause changes, and drops
  the token after "Delete my data" (`forget()`). It never throws; offline or signed-out saves are
  retried on the next launch.
- On only when the engine is on (the default since v0.9.0; off with `SITARA_SYNC=false`, because the
  note needs a server reading) **and** the Firebase values are in the build. Otherwise everything
  behaves exactly as in v0.9.2.
- `profiles.notes_on` (column from the engine's `0008_on_open.sql`): the app sets it true only while
  the note is on, the phone allows it, **and this phone's token has reached the server**
  (`save_push_device` succeeded, `Push._registered`); false otherwise, on every state change and
  launch (`Push._syncNotesOn`). Before 13 Dec 2026 it was set on "yes" alone, so a phone that never
  registered still counted as on (live data that day: 10 real users with notes on, 1 registered).
- **iPhone registration** (`Push._token`): Firebase can only make a token after Apple has given the
  phone its APNs address, which often lands a few seconds after "Allow"; asking at once throws
  `apns-token-not-set`. The app now waits up to 15 seconds for it. If it still has not come, the
  `onTokenRefresh` listener saves the token when Firebase makes it, and every launch tries again.
  Most first-time users never reopen, so the first try has to work.
- **Registration failures are reported** as `app_error` with where `note` and code `no_push_token`
  (no APNs address in time), `save_failed`, `offline` or `timeout`, unlinked from the account
  (`analytics.errors`, docs/analytics.md). Before 13 Dec they were only printed on the phone. Since write-on-open (D96 to D99), readings are written only for people who
  open the app; the nightly batch writes tomorrow ahead for people who opened in the last 3 days, or
  the last 7 with notes on. Past that there is no reading and `notify` sends nothing.
- `Push.openedFromNote`: true when the note was tapped to open the app (cold start or from the
  background, `data.kind == "daily_note"`). Home's open signal (`Engine.opened`) then sends
  `source: "note_tap"` and clears it (`_openSource` in `home_screen.dart`). Builds without Firebase
  keep the Settings row's "COMING SOON" badge.
- Phone flags (`LocalStore`): `daily_note_minutes`, `note_on` (said yes to the real note),
  `note_paused`, `note_ready_shown`.
- Android: `MainActivity.kt` creates the "Daily note" channel (`daily_note`) with the bowl tone
  (`res/raw/sitara_bowl.ogg`) and no vibration. Android locks a channel's sound once it exists, so a
  different tone later needs a new channel id in `MainActivity.kt` and `fcm.ts`. The manifest
  names the S with bindu icon (`ic_stat_sitara`) and that channel as Firebase's defaults. The `POST_NOTIFICATIONS` permission
  comes in with the `firebase_messaging` plugin.
- iPhone (`app/ios/Runner`, 5 Dec): `Runner.entitlements` with `aps-environment` (the Push
  Notifications capability; set on all three build configurations through `CODE_SIGN_ENTITLEMENTS`),
  `UIBackgroundModes` `remote-notification` in `Info.plist`, `sitara-bowl.caf` in Copy Bundle
  Resources, and Device ID (the push token) declared in `PrivacyInfo.xcprivacy`. The APNs key is in
  Firebase (section 6, step 4). The permission prompt asks for sound too, so the tone can play.
  iPhone uses its own Firebase API key (`FIREBASE_IOS_API_KEY`).
- The tone: `design/sounds/sitara-bowl.wav` is the master; `.caf` (iPhone) and
  `res/raw/sitara_bowl.ogg` (Android) are made from it with ffmpeg. It was synthesised for Sitara by
  `design/sounds/make_tones.py` (a 432 Hz strike with singing-bowl overtones), so there is no licence.
- A note that arrives while Sitara is open is not shown as a banner (Android and iPhone both hold
  back notifications for the app in front). The reader is already looking at the day.

## 6. One-time setup (Hitesh, about 20 minutes; steps 1 to 6 done 5 Dec 2026)

1. **Create the Firebase project.** https://console.firebase.google.com, signed in as
   sitaratoday@gmail.com. "Create a project", name **Sitara**. Turn **Google Analytics off** (we add
   no analytics SDK; less personal data). Create.
2. **Add the Android app.** Project overview, "Add app", Android. Package name `today.sitara.app`,
   nickname "Sitara Android". Skip the SHA-1. Register, then **download `google-services.json`**
   and save it as `~/Projects/sitara/app/config/google-services.json`. Skip the remaining steps
   (we don't use the Gradle plugin).
3. **Add the iPhone app.** "Add app", Apple. Bundle ID `today.sitara.app`, nickname "Sitara iOS",
   App Store ID blank. Register, **download `GoogleService-Info.plist`** to
   `~/Projects/sitara/app/config/`. Skip the rest.
4. **APNs key** (the iPhone thread is making it): Project settings, Cloud Messaging, Apple app
   configuration, "APNs Authentication Key", Upload: the `.p8` file, its Key ID, Team ID
   `U74B27F6Y8`.
5. **Server key.** Project settings, Service accounts, "Generate new private key", Generate. A JSON
   file downloads. Move it to `~/.sitara/firebase-service-account.json` and back it up with the
   upload key. Never commit it.
6. **Give the server its key.** Supabase dashboard, Edge Functions, Secrets, "Add new secret": name
   `FCM_SERVICE_ACCOUNT`, value: the whole contents of that JSON file. Save.
7. **Run `supabase/0007_push.sql`.** Supabase dashboard, SQL Editor, New query, paste the whole
   file, Run. It reuses the vault secrets `project_url` and `cron_secret` from `0005`. Safe to run
   twice; either order with `0008`.
8. **Deploy `notify`** from the repo root on the Mac, with this branch checked out:
   `sh engine/scripts/sync_supabase.sh && supabase functions deploy notify --no-verify-jwt --import-map supabase/functions/import_map.json --project-ref kjnpvzagetqrtottsiql`

**Build values.** From the repo root run `python3 tools/make_firebase_config.py`. It reads the two
files from steps 2 and 3 and writes `app/config/firebase.json` (gitignored; template
`app/config/firebase.example.json`): `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`,
`FIREBASE_SENDER_ID` (the project number), `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_APP_ID` and
`FIREBASE_IOS_API_KEY`. These ship inside every app and are not secret, but they stay out of git
like the Supabase config. Build with both files:

```
flutter run --dart-define-from-file=config/supabase.json --dart-define-from-file=config/firebase.json
```

Release builds (`flutter build appbundle`, `flutter build ipa`) take the same two flags; a build
without `firebase.json` simply has no daily note.

## 7. Privacy

A push token is a device identifier, so it is personal data. It is stored only for people who said
yes, only to send their note, and it is deleted with the account. Before this ships to real users:
the privacy policy on sitara.today needs a line about it, and Play's Data safety form needs "Device
or other IDs: collected, for app functionality, not shared" (Firebase is Google acting as our
service provider). The App Store privacy label needs the same.

## 8. How to test

- Unit: `flutter test` (includes `test/note_time_test.dart`) and the `pick.test.ts` command above.
- On a phone: build with the flags in section 6, pick the next quarter hour (the wheel only has quarter
  hours; the job sends up to 30 minutes late), and wait. Volume up, Do Not Disturb off, Android Auto disconnected. Check
  `push_devices.last_sent_date` and the Edge Function logs for `notify`.
- **One note a day is a rule** (Hitesh, 7 Dec 2026): each phone gets at most one daily note per day, and
  changing the time does not send a second one. To test again the same day, run this in the SQL Editor
  first (it clears every phone, so only while testing; add `where user_id = '...'` for one person):
  `update public.push_devices set last_sent_date = null;`
- Force a send without waiting: in the SQL Editor, set your row's `note_minutes` to the current
  quarter hour in your city and `last_sent_date` to null, then call the function with the cron
  secret (`curl -X POST <project_url>/functions/v1/notify -H "x-cron-secret: ..."`).
- Opt-in rate: `select count(distinct user_id) from push_devices` divided by
  `select count(*) from profiles`.

## 9. Not built yet

"A friend joined" pushes (the friend loop currently shows a snackbar on next open), the "just before
my good hour" mode, and moving to `firebase_messaging`'s newer `register()` API (the app uses
`getToken()`, deprecated in version 17 but working). Each is small on top of this plumbing.
