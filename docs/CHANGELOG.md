# Changelog

Versions match `app/pubspec.yaml` and annotated git tags. Details for developers: `docs/HANDBOOK.md`.


## v1.0.5 (build 30, built 15 Dec 2026 on branch `claude/project-thread-ijce7r`; SQL 0012 run on the live database 16 Dec 2026; functions deployed 16 Dec 2026 about 1:05pm IST from b757391 (person v13, events v8, notify v6; the 1:15pm notify run returned ok, 0 sent, 0 failed); uploaded to TestFlight 16 Dec 1:14pm IST; Android APK/AAB in ~/Desktop/sitara-play/; not merged, tagged or submitted; go from Hitesh 15 Dec 2026)

**Build 31** replaces build 30: uploaded to TestFlight 17 Dec 2026, 1:03am IST, after Hitesh tried it on his
Android phone. Built from commit eb8462a on `claude/project-thread-bh63nt`. App changes only, nothing to
deploy. The Play bundle is `~/Desktop/sitara-play/sitara-1.0.5-31.aab`, not uploaded to Play yet. The lines below marked "build 31" are what changed since 30.

Details and the why for each: `docs/NEXT-BUILD.md`, section 1.0.5.

- **Welcome screen, build 31 (17 Dec 2026)**: the stars meet and
  become the bindu on the left, then the words come one at a time under it: "How is your day?" as the
  headline, the promise below it in two smaller lines, then Begin. A tap skips to the end. Invites keep
  their own words with the same look and timing. In build 30 the words were centred and came first; the
  first build 31 (16 Dec, 11:59pm) still showed one big block of text at once, which Hitesh sent back.
- **A welcome screen that says what Sitara does**: "See how today is likely to feel, and the hour that
  suits you best." with "How is your day?", then Begin. Nothing else on it.
- **Consent moves to the birth date screen**: the same approved line sits under Continue there, and that
  tap is the agreement. Nothing is counted or sent before it.
- **Setup counts go as they happen**, so people who stop halfway through setup are seen
  (`docs/analytics.md` 5a).
- **The daily note can come when your good hour starts**: asked once, at the end of the first reading,
  with "When my good hour starts", "At a time I pick" and "Not now". A good hour before 7am or from 9pm
  means a 7am note. Still one a day. The time sheet offers both.
- **The daily note registration fix** (below) is part of this build.
- **A friend who deleted their data** goes back to "added by you" instead of staying "JOINED".
- **A friend who reinstalls and joins again** is not listed twice, from the same link or a new one.
- **"You and Richa" glows** for someone you added with a birth time, not only for someone who joined.
- **Accounts not opened for 12 months are deleted** (server job; the privacy policy says so once it runs).
- **Screen names**: "Your people" and "Where you are today" sheet titles; unused old widgets removed.
- Server: run `supabase/0012_build_105.sql` first; deploy `person`, `notify`, `events` (after
  `sync_supabase`).
- **Build 31 fix, the note confirmation that never left** (found by Hitesh on Android, 16 Dec 2026):
  after "When my good hour starts", the bar "Your note comes as your good hour starts, once a day.
  [Change]" stayed pinned over The day in parts. Cause: Flutter keeps any snack bar that has an action
  button on screen until it is tapped (`persist` defaults to true when `action` is set). Home's
  `_snack` now sets `persist: false`, so it leaves after 6 seconds like every other message. It was
  the only snack bar in the app with an action.
- **Build 31 fix, a time span stays on one line** (Hitesh, 16 Dec 2026): "11:35am to 12:30pm" wrapped
  onto two big lines on "You and Hittu", which felt overwhelming. New `OneLineTime`
  (`widgets/common.dart`) shrinks a span to fit instead of wrapping; short spans keep their size. Used
  for the hour together (and "Was ..."), Home's Good hour and Slow patch rows, and the good wish hour.
  The shared am/pm was already dropped when both ends share it ("6 to 7:05pm"); a span that crosses noon
  keeps both.
  Share cards too (Hitesh, 16 Dec 2026): the pair card's hour (and the "for me" / "for you" lines when
  you live in different cities) uses `OneLineTime`, as does the good wish's Jupiter's hour row. Where a
  time sits inside a sentence (the Today card, reading lines), `timeSpans` now joins the span with
  non-breaking spaces, so "11:35am to 12:30pm" wraps as one piece and never splits.
- **Build 31, kinder words on "You and Riya"** (Hitesh, 16 Dec 2026, "yes to both"; mockup
  https://claude.ai/artifact/KY15aNsL4NFnU1iLRnzWEc, Fable reviewed): the hour headline is never an
  absence ("No hour suits you both" is gone; it names the part that suits you both, or tomorrow);
  "Now, until 7pm" during the hour; after it, tomorrow first with "Today's was 6 to 7pm." in grey;
  pair lines lose "Different rhythms"; past lane parts keep their word dimmed instead of "done"; "Go
  easy on" shows at most 2 lines and hides once the day is over; the Home card follows the same words.
  App only (`hourHeadFor`, `content/pairs.dart`). Details: `docs/pair-view.md` section 2.
- **Build 31, the rings meet on Tomorrow too** when today has no hour together still to come (once,
  with its own slot so the real day plays it again). `docs/pair-view.md` section 4b.
- **Build 31 fix, the Today / Tomorrow switch on "You and Riya"** (Hitesh, 17 Dec 2026): tapping one
  tab greyed both for a moment, as if both were pressed. Cause: the pills animated between paper and
  `Colors.transparent`, which is transparent black, so the colour passed through grey. They now fade to
  transparent paper. Home's Yesterday / Today / Tomorrow switch slides one thumb and never had this.

## Next build (folded into 1.0.5): daily note registration fix (13 Dec 2026)

- iPhone: saying yes to the daily note now waits for Apple's push address before registering, so the
  note actually reaches people who never reopen the app. Before, most iPhones were never registered.
- "Notes on" on the server now means a registered phone, and turns off when the app is removed.
- Registration failures show in the error report (`app_error`, where `note`).
- Server: `notify` and `events` need redeploying with this build.
## v1.0.4 (build 29, 11 Dec 2026; build 28 the same day, server deployed with it; not released; branch `claude/project-thread-ijce7r`, approved by Hitesh 11 Dec 2026)

- **The right version number** (build 29): build 28 showed "Version 1.0.1" in Settings and in our usage and error
  counts, because the number inside the app (`kAppVersion`) was not raised. A test now keeps it in step.
- **Pull to refresh, the rubber band** (`docs/pair-view.md` section 4): the day switch stays still, the
  day line stretches from the dot like a rubber band pinned at both edges, the reading rides down with
  it, and it snaps straight back with no pause. Corners glide in. A quick fling to the top stretches the
  line too. Replaces the 1.0.3 dropping dot (and the dot that hung below the line until the check ended).
- **Today's reveal is visible**: after the greeting, the reading rises in one line at a time, as on
  Yesterday and Tomorrow, instead of appearing all at once.
- **"You and Riya" day line** (`docs/pair-view.md` 4b): the bindu stays at now, your hour together is a
  soft glow, and once a day two rings meet in it.
- **Plain words for every pair line** (Fable review): "Go easy on", "Still easy", meal asks by the clock,
  no idioms, lines never contradict each other. The card has no empty gap; its text says "A good hour
  for us today".
- **Yesterday after a skipped day** is written on your next open, instead of "Your first day with Sitara
  is today".
- **Add someone close**: "Their details are saved only on this phone, just for you." Check-in thank-you
  without "It helps us read your days better", and the line under Easy / Mixed / Hard is gone (it claimed taps help Sitara learn; they never leave the phone).

## v1.0.3 (built as 1.0.3 (26) and deployed 11 Dec 2026, not released; branch `claude/project-thread-ijce7r`, approved by Hitesh 11 Dec 2026)

- **"You and Riya" with substance** (`docs/pair-view.md`): Today and Tomorrow, your hour together and
  what it suits for the two of you, your day together in three parts, good for you two, easier another
  day, and a card to send them. After the hour it says "Was 6 to 7pm" and offers tomorrow's.
- **A joined friend's day shows your hour together** instead of a rough window worked out without their
  birth time, which differed from the hour on their own phone.
- **Pull to refresh** on Home and "You and Riya": the day's dot drops and breathes, then one calm line.
- **A friend joining shows when you come back to the app**, not only after restarting it.
- **Consent line**: "will see your hour and your day together". Server: the day lines only for friends
  who joined under it; each person's own band per part is no longer sent.

## v1.0.2 (build 25, not yet released; TestFlight builds 22 (9 Dec 2026, greeting changed within a visit) and 24 (10 Dec 2026, date and time wheels still stuttered as they rose in); build 23 was an APK only and had the Yesterday gap below)

- **A greeting that notices the moment** (handbook 8.3): "Happy birthday", "Nice to meet you" on your
  first day, "Good to see you" after a few days away, "Good timing" inside your good hour, "Up late?"
  after 11pm, "Up early?" before 5am, "No rush today" on a slower morning; otherwise the plain hello.
  Rare by design. Your own Today only.
- **Greeting first:** the greeting lands as the launch mark fades, and the reading follows a beat later.
  While a new day is being written, the greeting keeps you company at the top.
- **Your first visit really is your first** (build 25): reopening the app during setup no longer counts
  as a visit, so the first Today says "Nice to meet you" and never shows the daily note card.
- **"Slow patch"** replaces "Leave empty" in the hours, the same words the reading uses.
- **No more stutter on the name and birth date screens** (handbook 4.2): the keyboard now opens once the
  name screen has arrived and closes fully before the next screen fades in, so it never slides during a
  screen change.
- **Yesterday works on your first day** (handbook 8.3): it used to say "Your first day with Sitara is
  today" for your whole first visit, although yesterday's reading was ready on the server seconds later.
  Now the tab fetches it, and while a brand-new account's yesterday is still being written it shows
  "Putting yesterday in words" for a few seconds. The first-day line is left for when you are offline.
- **The date and time wheels come up smoothly** (handbook 4.2): drawn once and moved as they rise in,
  instead of redrawn on every frame.

## v1.0.1 (build 21, 8 Dec 2026, TestFlight, tag `v1.0.1`)

- **In the evening, Today keeps its own good hour:** "Your good hour was 2:55 to 3:48pm." with a "See
  tomorrow" link, instead of tomorrow's hour in full (handbook 8.3, Hours).

## v1.0.0 (build 20, 8 Dec 2026, TestFlight, tag `v1.0.0`)

- **A reinstall starts fresh on Android** (handbook 8.5). Android was backing up Sitara's data to the
  person's Google account and putting it back on install. That is now off. Updates keep everything.
- **If the account was deleted,** the app opens the start screen instead of staying on "We could not open
  today's reading". If only the sign-in was lost, the day opens as usual.
- **While a day is being written,** the screen says "Putting tomorrow in words" (or your day, or their
  day), with calmer lines under it. The first facts fade in once there is room for them. Before, the last
  row could show with the "g" of "Evening" cut off.

## v1.0.0 (build 19, 8 Dec 2026, TestFlight; with engine rules v2 live)

- **Ask Sitara** shows four new example questions, the real reasons people come ("Why does today feel
  heavy?"). A tap counts which one was showing, never what is typed. Answers are still "Coming soon".

## v1.0.0 (build 18, 7 Dec 2026, TestFlight)

- **How Today arrives** (handbook 8.3): a quiet greeting with your first name ("Good evening, Hitesh"),
  by your city's clock; the dot glides from where you last saw it in half a second; both phones open on
  the Sitara mark on paper, which fades into the reading.
- **Midnight:** with the app open, the screen moves to the new day by itself. Someone else's day shows
  "Writing their day" while it loads, never their old reading.
- **Reduce Motion** works on iPhone too, and turns every entrance into a short fade.
- **Fixes:** the daily note card stays away when the note is already on. "You and Riya" shows your real
  Moon sign (some people saw "Leo"). Someone else's good hour line says their name, not "{name}".
- **iPhone privacy manifest** lists our own error reports (not linked to the person).

## v0.9.7 (6 Dec 2026)

- **Smoother first screens:** the fonts ship inside the app (no download, no font swap on first
  open), the date and time wheels no longer redraw the whole screen, and the name step closes the
  keyboard before moving on.
- **Reveal** shrinks to fit small phones and large text instead of running off the screen.
- **Invites:** the birth-time ask greets by first name only. The Find our hour card uses tomorrow's
  hour when today's is over, and never shows a lone "You ?".
- **Where installs come from:** one install event with short channel labels, never an invite's code
  or sender. Daily note delivery is counted per day and platform, with no account id (SQL 0011).

## v0.9.6 (6 Dec 2026)

- **When things go wrong:** calm lines for offline, slow and save-failed; the app retries by itself
  when the connection comes back; a 10 second fallback so a day always shows; an Update card when a
  build is too old. Failures are logged without any account id (SQL 0010).
- **Reading:** day words follow the tab ("Suits tomorrow's Moon" on Tomorrow); headlines no longer
  repeat yesterday's shape; a repeated theme says so and adds a new angle.
- **Share card** in the first person with the date, plus text and an invite link. The share sheet
  now opens on newer iPhones.
- **Settings:** an About Sitara row (version, privacy, terms, contact, licences). One "Coming soon"
  pill, with honest copy on doors that are not open yet.
- **Fixes:** someone added with a blank birthplace no longer hangs their day; "You and Riya" never
  waits forever; tall sheets have a close (×), since iPhones have no back gesture for sheets.

## v0.9.5 (6 Dec 2026)

- **A good wish** (docs/good-wish.md): about once a week, a card in your people space suggests
  sending someone a good wish in Jupiter's hour, with "Remind me", "Not today" and a writing sheet
  with starters that fit the time. Send opens the phone's share options.
- **People space:** one space after the reading. "Shown on your Today screen" switches (at most two)
  in the people sheet. The share menu offers Send a good wish, Find our hour and Share today's card.
- **One small thing** (D101) replaces the remedy card: one easy, free action tied to a planet in
  today's sky, swapped for an after-dark one at sunset when it needs daylight.
- **Today's order:** Ask Sitara comes after "Why this reading?". The hours block and "What moved
  today" switch to their evening form at 5pm.
- **Invites:** two invite messages (ask for a birth time, with date and place filled in; find our
  hour) and a link preview card. Joining no longer sends your birth time.
- **First-party analytics:** usage events with no names, birth details or free text (docs/analytics.md).
- Yesterday's "We read it as..." line no longer goes blank on days whose theme "leans inward".
- Daily note explained: the time sheet is now "Your daily note", says in one line what the note is,
  and shows a sample note (today's real line when there is one) with the chosen time. The home ask
  card shows the same sample. Settings says "Your good hour, each day at 7am".
- The time sheet shows the city's first name ("Dehradun time", not "Dehradun, Uttarakhand, India
  time") and scrolls, so "Pause daily notes" is no longer hidden under the navigation bar.
- Mockups now draw the note's real icon, the S with bindu (they wrongly showed a bare dot; the app
  always used the right one).

## v0.9.4 (5 Dec 2026)

- Daily note (from its own branch, `docs/daily-note.md`) and smart invites (`sitara.today/i/` links)
  are in.
- People you add get their real day from the engine: yesterday, today, tomorrow and the hours you
  share, worked out on request and never stored. Before, their day came from preview data (another
  city, made-up hours).
- Someone else's day has its own cards: no remedy or Coming soon, and at the bottom "Back to your day"
  and "See someone else's day". Their Yesterday reads "How yesterday read for Riya." with no
  check-in. Without their birth time a card says the read is rougher and offers to add it.
- Yesterday never marks a part NOW (Night runs past midnight and was marked NOW).
- "How you two really are together" asks its own question.
- Settings: the Sound switch is gone (no sounds in the app).
- The day arc sheet calls the dot the bindu. iPhone privacy file declares the current city (coarse
  location) and the push token.

## v0.9.3 (5 Dec 2026)

- The "Your Sun sign is..." reveal no longer runs off the bottom when long sign names wrap to two
  lines (seen on a normal-size Android phone).
- Settings: the Daily note row has a "Coming soon" badge and says "A short note about your day, each
  day at 7am. Tap to change the time."
- Tomorrow opens at any hour: tapping it asks Sitara to write tomorrow there and then ("Writing
  tomorrow", with "Back to today"). Before, it opened only after 6pm in your city.
- While a day is being written, the good hour and how each part of the day feels show within about a
  second, and the written reading follows. The wait is never a blank screen.
- Every open, and every return to the app, tells the server (it returns at once when the day is
  already written). Coming back on a new day opens on Today.
- Repeated part labels can read "Still clear and bright"; the app decides which parts are slow from
  the engine's band, not the words.
- Needs the engine's write-on-open release on the server (the refresh contract in
  `docs/server-api.md`), live since 5 Dec 2026.

## v0.9.2 (5 Dec 2026)

- Settings: "Protect this if you change phones" (Google sign-in) is hidden until phase 2, when
  payments arrive. The one-time sign-in prompt after adding a second person is hidden too.
- Ask Sitara: the badge reads "Coming soon", and sending a question says "Not open yet. You're on the
  list, and we'll tell you here when it opens."
- Yesterday with no reading on the phone now says "Yesterday's reading isn't on your phone yet."
  (was "will be here tomorrow"), since the engine writes yesterday on day one and this screen now
  mostly shows offline (Hitesh, 5 Dec 2026).

## v0.9.1 (5 Dec 2026)

- Yesterday on your first day: instead of a greyed tab, it says "Your first day with Sitara is
  today. Yesterday's reading will be here tomorrow." with a way back to today. The engine now also
  writes yesterday on your first day, so this mostly shows offline.
- The day in parts: when all three parts read the same, one line such as "Even all day" shows once
  and each part keeps its own sentence. A part holding only the stuck stretch reads "A slow patch".
- "Leave empty" now says "Better to hold fresh starts and big decisions until after."

## v0.9.0 (4 Dec 2026)

- Intro consent line now says your birth details are kept in your private account so Sitara can
  write your day, and that you can delete them any time in Settings (D83). The privacy policy on sitara.today went
  live with this build.
- Real readings: your own day now comes from the Sitara engine on the server, written from your own
  chart. The Moon sign is asked after your birth place, a short "Finding your Moon sign" wait, then
  "Writing your day" the first time. Days open instantly after that, offline too. People you add
  still use preview data.
- Settings: "Delete my data". One calm sheet lists exactly what goes; the server account is deleted
  first, then the phone is cleared and Sitara starts fresh. Nothing is cleared if the server can't be
  reached. Needs `supabase/0003_delete_account.sql` run once.
- Sun sign and Moon sign screens: the button and the note under it stay on screen on small phones
  or with large text; only the sign and its lines scroll (seen on an iPhone 17).

- Daily note: one short note a day with your good hour, at a time you choose (7am to start). The
  ask card is real now; your phone asks for permission only right after you say yes. "Change" and
  Settings open a calm wheel in 15 minute steps, in your city's time, with "Pause daily notes".
  Settings shows when the phone has notifications off, with "Turn on". If you said yes to the old
  card, you'll see "Your daily note is ready" once. Notes play Sitara's own soft bowl tone. Sent by the server through
  Firebase, so the line is always today's; needs the setup in `docs/daily-note.md`.

## v0.8.0 (4 Dec 2026)

- Home: Yesterday, Today, Tomorrow as one filled pill at the top. Tap a day or swipe the reading;
  the day fades over slowly. On the first three opens a soft light passes over "Tomorrow" once.
- The date moved into the small label above the headline. "Pune time" and the arc's "your day" are
  gone; the city shows only when your phone is in another time zone.
- In the evening, tomorrow's hour is labelled "Tomorrow's good hour" with the weekday, and opens
  Tomorrow when tapped.
- No drifting dots on the reading screens (home, Yesterday, Tomorrow).
- Tomorrow is the full reading ("Tomorrow leans towards...").
- Yesterday asks "How did yesterday feel to you?", says what we read, and answers each tap warmly
  (Easy, Mixed, Hard, kept on the phone), with a link back to today.
- Ask Sitara now sits right after "The day in parts", with an "Early access" pill, a line on what you
  can ask, and example questions that type themselves from your reading. Sending saves the question
  on the phone and says honestly that answers are opening to a few people first.
- "Add a friend" is now "Add someone close: Partner, family or a friend".
- One word everywhere: "good hour". The friend loop's "easy hour" lines now say "good hour" too.
- Intro: a few soft stars twinkle in, then gather into the lavender Bindu above "How is your day?",
  which breathes slowly. Replaces the faint drift that read as dirt on the screen. Still with
  "remove animations" on.
- Why this reading: the first tag reads "The day" instead of the internal "Line under" (Hitesh, 3 Dec 2026).

## v0.7.1 (3 Dec 2026)

- Full city search: 34,258 cities from GeoNames. Pune shows "Pune time". Old names work (Bombay,
  Bangalore), and your home country comes first.
- Settings: Licences (GeoNames credit). The two Coming soon rows left Settings (they are on the
  reading), which also fixes the sheet overflowing on smaller screens.
- "See your day with someone you love" sits above Coming soon.
- Invites made while offline reach the server the next time you tap Ask.
- Supabase: `0002_grants.sql` gives signed-in users access to the friend tables. Invite and join
  tested end to end on the emulator with two accounts.
- The consent sheet from a pasted invite no longer hides behind Settings.
- "Ask" is gone once a friend has joined.
- Release builds sign with the Play upload key when `android/key.properties` exists.

## v0.7.0 (3 Dec 2026)

The friend loop, a launch feature (approved by Hitesh, 3 Dec 2026). In the app only, nothing on the
website.

- Your profile and the people you add are now saved on the phone. Relaunching opens straight to home.
- "Add a friend": name and birthday are enough. Time of birth starts as unknown with the nudge "Don't
  know it? Ask Riya, or skip for now." Place of birth is optional. "Where is Riya these days?"
  defaults to your city.
- "You and Riya": how you two feel together from your Moon signs (warm or neutral only), both Moon
  signs (shown as "likely" when the time is unknown), and what you share today. Without Riya's time
  it says which part of the day is easier for you both; with it, the exact hour. Only parts and hours
  still ahead are shown.
- "Ask Riya" opens WhatsApp with a message you can edit. Nothing is sent on its own. The link goes
  to the Play Store and carries the invite through install.
- The friend who installs from the link sees "Hitesh added you" on the intro, and after onboarding
  is asked once: "Share your good hours with Hitesh?" On yes, each of you appears in the other's list
  as joined. Remove anyone with one tap; that also removes the link from the server.
- Home: "Shared hours today: Riya 6:10pm" under the day's theme, when something shared is left.
- Share today's headline as a 9:16 card for WhatsApp Status and Stories (own day only).
- Coming soon is back on the reading, in simpler words: "Planning something big? Find the best day
  for it." and "See your day with someone you love", which opens the people sheet.
- Settings: "Got an invite link?" for pasting a link by hand.
- The day arc sheet no longer repeats the same line for today and tomorrow.
- Paid fake door on "You and Riya": "How you two really are together" (no price, D3).

## v0.6.0 (2 Dec 2026)

From Hitesh's v0.5.0 review.

- Intro and onboarding dots drift about 40% faster, still calm.
- Sign reveals: the dots form the sign's constellation, centred in the space just above the sign
  word, link up, hold, then soften. No more loose cluster off to one side.
- Notification ask never appears on the first visit. Later visits only, after scrolling past Now, on
  a day with something still ahead.
- The day arc is tappable: now, today's good hour and tomorrow's. A faint "your day" label shows the
  first time.
- Settings: Daily note time (stored, notes not switched on yet). Long-press "Settings" to reset hints.

## v0.5.0 (2 Dec 2026)

Daily reading redesign (approved mocks) and the slow motion theme.

- The headline knows the time: before, during and after the good hour each get their own. A past
  hour never leads; the evening shows tomorrow's hour instead.
- A line under the headline says what the day is about.
- The day in parts: Morning, Afternoon, Evening, and Night only when something happens. Now is
  shaded, past parts fold to one dimmed line.
- "What moved today": at most three areas, a positive one first, People included.
- One remedy, open, under "A small thing for today". "Why this reading?" is collapsed and each line
  is tagged with what it explains.
- Coming soon moved off the reading into Settings. Date line says "{city} time".
- Motion: drifting dots on intro and onboarding, dots gather on the sign reveals, converging dots
  while loading, a day arc with the Bindu dot at now. The reading itself stays still.
- Honest notification copy: nothing is scheduled yet, so the app says notes are almost ready.
- Supabase anonymous accounts: every install signs in quietly on first launch and keeps the
  session. Config in a gitignored file passed with `--dart-define-from-file`. Google link pending.

## v0.4.0 (2 Dec 2026)

From Hitesh's phone review of v0.3.0.

- Logo: Bindu on paper is the launcher icon (adaptive, with a themed layer) and the notification
  icon. Sources and mockups in `design/`.
- Intro: small "sitara" wordmark at the top; "How is your day?" is the headline, so the brand no
  longer reads like the user's name.
- Footer uses the faded wordmark.
- "This day is for": "Edit" on every row, tick beside the selected name.
- "Get Sitara" on someone else's day now appears reliably (it was marked seen before it was shown).
- Someone else's day is written about them by name ("it isn't Richa"), and the notification ask
  stays off their day.

## v0.3.0 (2 Dec 2026)

Phone feedback round, built from Hitesh's go on D47 to D53.

- Intro subheading: "What the day ahead is like, and when it turns."
- Greeting is the name only, no time of day.
- Time of opening: before, during and after the good hour, by the city's clock.
- Notification ask appears only after reading down to the remedies, once per session; framed around
  the good hour ("Want your good hour each day?").
- Remedies: bridge heading and intro line, no planet labels, tappable planet and sign names with
  sheets from the website glossary and "Read more on sitara.today" in a Custom Tab.
- Why this: "Based on ... Edit", "Add your birth time", "Your reading has been updated".
- Unknown birth time: "Were you born closer to morning or night?" replaces the sign picker (D43).
- "This day is for" sheet: follow other people, short add form with a consent line, "Get Sitara".
- Accounts: `AuthService` interface with a local stub; Supabase and Google setup documented.
- No prices on coming-soon cards; reveal trait lines warm or neutral only.
- Android application id changed to `today.sitara.app` (uninstall the old app first).

## v0.2.0 (1 Dec 2026)

- Forecast-first voice: "It's the sky, not you, and it passes." Voice guide added.
- Headline forecasts the day around the exact best hour; the line under says what to make of it.
- What an hour suits comes from its ruling planet; hard days say when it gets lighter.

## v0.1.1 (1 Dec 2026)

- One story per day after the Grok review: type-only hour block, three chapters, only the areas
  that moved, plain Why, wider window for unknown birth time, coming-soon follow-up question.

## v0.1.0 (1 Dec 2026)

- First stable mock build on Android: onboarding with Sun and Moon reveals, the 5 second reveal,
  and home driven by chart contract v1 mocks.
