# Next build queue

This file lists the changes approved for the build after v0.9.7. Nothing here is built yet.
Since 6 Dec 2026 the app is in a feature freeze: about 12 days of testing with 5 to 10 real testers
before 1.0.0, planned for around 19 Dec. Approved fixes wait here so they ship together in one build,
not as a run of small builds. Hitesh gives the final go before anyone starts coding them.

When an item ships, move it to `docs/CHANGELOG.md` and update `docs/HANDBOOK.md` in the same commit.

## 1. How the Today screen arrives when you come back (approved 7 Dec 2026)

**Why.** Richa, testing on iPhone, said that coming back to Sitara after a short while feels like
looking at old content. The screen is exactly as she left it, so nothing says the reading is for now.
An animated mockup compared the options side by side:
https://claude.ai/artifact/EpdG4uFjudAihTwJHBmHyT (it shows the proposal next to today's build, has a
Reduce Motion switch, and explains the reasons). Hitesh reviewed it. Only the greeting and the dot
made a difference he could notice, so those stay, and two more ideas were dropped (see below).

What each phone shows today, checked in the code at v0.9.7 (main `c61ca86`):

| Phone | What you see while the app starts | Where it is set |
| --- | --- | --- |
| iPhone | Plain paper (#F6F2EC). No logo, no text | `app/ios/Runner/Base.lproj/LaunchScreen.storyboard` (a coloured view only); `Info.plist` names it as `UILaunchStoryboardName`; there is no LaunchImage asset |
| Android 12 and later | The system splash: the app icon centred on the theme's default background (white, or black in dark mode), not on paper. No custom splash is set | `app/android/app/src/main/res/values*/styles.xml` has no `windowSplashScreen*` attributes, so Android uses its defaults |
| Android 11 and earlier | Plain white (or the theme colour on newer versions), no logo | `res/drawable*/launch_background.xml`, the Flutter template, unchanged |

Then, on every phone, the Flutter app draws its first screen and the reading fades in.

The approved items:

1. **Greeting in the name row.** The small grey row above the date now says "Hitesh" (tap it to see
   someone else's day). It becomes a greeting with the same tap: "Good evening, Hitesh". A small set of
   lines for each part of the day: "Good morning" / "Morning", "Good afternoon" / "Hello", "Good
   evening" / "Evening", and after 10pm "Still up, Hitesh?" or just "Hitesh". One line is picked per
   part of the day per day, so it does not change on every open. Rules: never "Good night" (people open
   Sitara at any hour, and it can read as "go away"), never "Welcome back" (it points at the gap), never
   repeat the good hour. Only on your own day; someone else's day keeps "Priya's day". With no first
   name, just "Good evening". The part of the day comes from the city's clock, never the phone's zone.
   *Why in the row, not on a new line:* a separate line would show the name twice, one line apart.
2. **The dot glides from where you last saw it, in about 500ms.** Today it glides for 2 seconds
   (`DayArc` in `app/lib/widgets/starfield.dart`). Shorter reads as "time moved" without making you wait.
   With Reduce Motion it jumps, as it does today.
3. **Two midnight gaps.**
   - If the app stays open on screen past midnight, yesterday's reading stays until you leave and come
     back. It should switch to the new day by itself.
   - When you open someone else's day, their old reading can show for up to about 30 seconds while the
     new one loads. It should clear and show "Writing their day" instead.
4. **Reduce Motion for the reading's fade.** Today the dot respects the phone's Reduce Motion setting
   (iPhone Reduce Motion, Android Remove animations), but the fade and rise of the reading (`FadeRise`
   in `app/lib/widgets/common.dart`, and the 520ms fade in `home_screen.dart`) does not. With Reduce
   Motion on, use a short crossfade (about 150ms) with no rise.
5. **The Sitara mark on the iPhone launch screen.** The mark (the S with its dot,
   `design/brand/` or `/mnt/project-files/brand/01-logo/svg/mark.svg`) centred on paper, still, in
   `LaunchScreen.storyboard`. Apple requires launch screens to be static. When the reading is ready the
   mark fades out as the reading fades in (about 400ms), with no added delay. If a brand new day takes
   more than about 2 seconds to write, hand over to the existing "writing your day" screen rather than
   leaving the mark alone.
6. **The same launch screen on Android (approved 7 Dec 2026).** So both phones open the same way:
   paper background (#F6F2EC) with the Sitara mark centred. On Android 12 and later this means setting
   `windowSplashScreenBackground` to paper and `windowSplashScreenAnimatedIcon` to a still mark in
   `values*/styles.xml` (a `values-v31` folder); Android shrinks the icon into a circle, so the
   mark must sit inside its safe area and Flutter's first frame must draw it at the same size and spot,
   or it will jump. On older Android, `launch_background.xml` gets the paper colour and the centred mark.
   Dark mode keeps paper too, because the app itself is light only.

**Dropped (7 Dec 2026):** a short "settle" of the headline when you come back (fade from 70% with a 4pt
rise) and jumping back to the top after a long gap. Hitesh found neither noticeable in the mockup.

**Kept out on purpose:** cascades (pieces arriving one after another), spinners, haptics and sound
(no sound in the app, D32).

## 2. Daily note card on the home screen (approved 7 Dec 2026)

The home screen's daily note card still shows when the note is already on (turned on from Settings).
A one-line fix was approved for the next build. The daily note thread owns it, together with a docs
change about the one-note-a-day rule (`docs/daily-note.md`).

## 2b. Ask Sitara's rotating questions show the real reasons people come (approved 7 Dec 2026)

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

Small addition: the app only logs `ask_sent` when someone types a question. Add the question that was
showing when the person tapped the tile or sent a question, so we learn which reason pulls most. The
question is our own text, never the person's words. Check `docs/analytics.md` and the privacy line
before building.

**Decided with it (Hitesh, 7 Dec 2026):** the free app gets no "ask, then tell" door at launch. Nothing is added
to the reading screen. Explaining why a day feels heavy belongs to the paid Ask Sitara, under the
honesty rules in the design doc (https://claude.ai/artifact/BPgxj3GAYGxosuahuBQ9KP): one real reason
the reading already worked out, with its end time, or plainly "your sky is light". The "Who with?" path
(with Add someone, and no invite sent while things are tense) is part of that later design.

**Considered and dropped (Hitesh, 7 Dec 2026):** a preview where tapping the tile opened the Ask Sitara
chat screen with one example conversation and "Tell me when it's ready" (mockup
https://claude.ai/artifact/FFpcYBijnU6Gbs6h2BvDuF). Too much for now. The tile stays a plain
"Coming soon".

## 3. One note a day, written down (docs only)

Hitesh kept the rule that each phone gets at most one daily note per day (7 Dec 2026). `docs/daily-note.md`
gets a short section that says so and explains how to test it again (set `push_devices.last_sent_date`
to null). No app change. The daily note thread owns it.

## 4. Must have before 1.0.0

### 4.1 The iPhone privacy file

The App Store privacy answers say the app collects diagnostics (our own `app_error` reports), but
`app/ios/Runner/PrivacyInfo.xcprivacy` does not list them yet. Add
`NSPrivacyCollectedDataTypeOtherDiagnosticData` (not linked to the person, not used for tracking,
purpose App Functionality) so the file matches what App Store Connect declares. Apple can reject
a build whose privacy file and declared answers disagree. See `docs/RELEASE-1.0.md`.

### 4.2 iPhone invite links lead nowhere useful yet

In the website repo (`hitrai007/sitara-web`), `functions/_lib/stores.js` still has `IOS_BETA_URL` and
`IOS_APP_STORE_ID` empty. So an iPhone that taps an invite link (`sitara.today/i/CODE` or `/get`)
without the app installed sees the "Sitara is coming to iPhone" page. Set `IOS_BETA_URL` to the public
TestFlight link once Apple's external beta review passes, and `IOS_APP_STORE_ID` (App Store Connect >
App Information > Apple ID) once the app is live. Website change only, no app build.

## 5. Server only, built, waiting (not part of the app build)

**Headline agrees with the day part rows.** At 10:19pm on 6 Dec the headline said "An even evening"
while the Evening row said "A slow patch". The headline was taken from a different measure than the
rows. The fix takes headlines from the part shown, and says "An even evening, after a slow patch
until X" when a slow patch came first. Built in the engine (commit `f4e1bbc`, branch
`claude/headline-agree-1796577139`, on Hitesh's Mac, not yet on GitHub). It waits for Hitesh's "push"
and then "deploy" (all six functions). Readings already seen do not change; new ones use the fix.

## Already shipped, not in this list

Checked in the code on 7 Dec 2026, so nobody queues them again:

| Item | Shipped in | Where |
| --- | --- | --- |
| Daily note explainer with a sample note (approved 5 Dec, mockup https://claude.ai/artifact/MCYqC9WsLSPjRBvjjFYAii) | v0.9.5 | commit `0662c99` |
| Today and Tomorrow read the same: theme carry-over wording ("Today is still a people day, but quieter than yesterday") and no headline repeating across Yesterday, Today and Tomorrow | v0.9.6 | commit `f70cb9f`, engine templates, writer rule and validator |
| "The awkward task feels lighter early on" presumed a task; part lines now use "if" ("If there's a task you've been putting off...") | v0.9.6 | commit `f70cb9f` |
| "Suits today's Moon" on the Tomorrow tab now follows the tab ("Suits tomorrow's Moon") | v0.9.6 | `SmallThingV5` in `app/lib/features/home/reading_v5.dart` |
| One small thing replaces the remedies (D101: one easy, free action tied to a planet in the day's sky) | engine and app on main since 5 Dec; in the v0.9.7 app and the server deployed for it | commits `d77fc4e`, `e3f358a` |
