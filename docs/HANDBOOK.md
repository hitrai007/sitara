# Sitara developer handbook

Everything a new developer needs to work on Sitara without asking anyone. Keep it current: **every
commit that changes behaviour, copy rules, data shapes or setup updates this file in the same commit.**

Last updated: 2 Dec 2026, app version 0.6.0 (tag `v0.6.0`).

---

## Contents

1. [What Sitara is](#1-what-sitara-is)
2. [Sources of truth and how decisions are made](#2-sources-of-truth-and-how-decisions-are-made)
3. [Content philosophy and voice](#3-content-philosophy-and-voice)
4. [Design system](#4-design-system)
5. [Repository layout](#5-repository-layout)
6. [Setup, build, run, test, release](#6-setup-build-run-test-release)
7. [App architecture](#7-app-architecture)
8. [Screens, one by one](#8-screens-one-by-one)
9. [Data contracts](#9-data-contracts)
10. [The reading engine (mock today, real later)](#10-the-reading-engine-mock-today-real-later)
11. [Backend and APIs (planned)](#11-backend-and-apis-planned)
12. [Code reference: every file and public symbol](#12-code-reference-every-file-and-public-symbol)
13. [Conventions and hard rules](#13-conventions-and-hard-rules)
14. [Known gaps, debt and open questions](#14-known-gaps-debt-and-open-questions)
15. [History](#15-history)

---

## 1. What Sitara is

**Sitara: How is your day?** An Android-first Flutter app that tells a person how their day will
go, from their name, date, time and place of birth.

- **Engine:** Vedic astrology (sidereal zodiac, Lahiri ayanamsa, whole-sign houses, Vimshottari
  dasha). The user never needs to know any of that.
- **Surface:** plain, warm, universal English. Readable in Mumbai, London or Texas.
- **Audience:** global, premium only (D44, D45). First phase: 100 to 500 users to see how regions
  respond. Proposed first markets: India metros and UK, then US (P19, not decided).
- **Business:** MVP is free (D1). Later: event-driven, high-intent purchases such as finding a good
  day for a big step, compatibility, specific questions (D2). For now these are "coming soon" cards
  that measure interest (D3).
- **Success bar** set before launch (D5): notification opt-in above 60%, D7 retention above 25%,
  D30 above 10%.
- **Built by** Hitesh (founder) with AI coding tools. iOS only after retention is proven (D4).

When people open it: a 7am push is the habit (D30), but people also open it on a bad day, before a
decision, or out of curiosity, at any hour. Do not anchor copy or behaviour to mornings.

## 2. Sources of truth and how decisions are made

| Source | What it holds | Where |
| --- | --- | --- |
| **Product decisions log** | Every product decision. D-numbers are decided (rules). P-numbers are proposals (not rules). Parked items: do not build, do not design out. | https://claude.ai/artifact/2RwUaSZw56HJjbosanY6w1 |
| Daily rules layer design | How a day is scored: inputs, bands, windows, anti-repetition, LLM prompt contract. Draft, weights are guesses. | https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb |
| Astrology API pick | Vendor comparison, cost model, accuracy kit, **chart contract v1** | https://claude.ai/artifact/NP4z3RMELBbnKvWkL3LMA8 |
| `docs/PRD.md` | Short snapshot of the log | repo |
| `docs/CHANGELOG.md` | What changed in each version | repo |
| `docs/voice-guide.md` | The voice and the LLM system prompt rules | repo |
| `docs/chart-contract-v1.md`, `docs/reading-contract-v0.md` | The only data shapes the app reads | repo |
| `CLAUDE.md` | Rules for AI agents working in the repo | repo |

**Rules of the road**

- Only Hitesh moves a decision into Decided. If you disagree with a D-number, raise it; do not code
  around it.
- When a decision changes: update the decisions log first, then `docs/PRD.md`, then this handbook.
- Discuss before changing copy, design or flows. Hitesh reviews on a real phone and gives a go.
- Ask Hitesh before pushing to GitHub and before anything destructive.

## 3. Content philosophy and voice

Full rules and examples: `docs/voice-guide.md`. Summary:

**"It's the sky, not you, and it passes."** (P27, proposed 1 Dec 2026.) Comes from Hitesh's time at
Astrotalk: optimism and hope keep people; negativity and blame send them away. People come for hope
and for someone who listens without judging.

1. The cause of a hard day is the day, never the person ("and it isn't you").
2. Every hard thing ends, and we say when, with a real time from the engine ("It should feel lighter
   from 1:03pm", "Tomorrow starts lighter").
3. Sometimes start from a real strength.
4. Hope is honest. Never invent good news, never promise life events.
5. One small thing they can do, so they are never just waiting.
6. Notice the feeling before advice.

**Shape of every reading (one story per day):**

- **Headline:** how the day will feel, plus the exact best hour from the engine (never rounded). A
  forecast, never an order.
- **Line under it:** what to make of it. Points the hour at something only when the engine says
  what it suits ("That hour suits emails, calls and paperwork"). Never opens with an order. The old
  "If nothing needs it, that's fine too" tail was dropped as filler (round 2 lines, 4 Dec 2026).
- **Push (7am):** same hour, written the same way. The day's shape, then the hour and what it suits
  if there is a use. At most 90 characters, never opens with an order.
- Stock phrases rotate (4 or 5 variants each, none repeated within 7 days) and anything unplanned
  keeps one "if" ("an unplanned meetup, if one comes up"). Full list and reasons:
  https://claude.ai/artifact/ETvgDv7FnzeN76uMRuNZ2w ; how it is built: docs/ENGINE.md section 11.
- At most two times on the main screen: the best hour, and a window to leave empty when real.

**Never:** orders in the headline, the line under it or the push; "kinder hour", "a better hour"
and other filler; streak words ("another slower one"); invented life details ("the call you've been putting off");
personality words (sharp, confident, lucky); predicting other people; talking to a type ("Scorpio
Moons"); astrology terms on the main screen (signs other than in onboarding and Why this, houses,
star names, planets, periods); medical, legal or money instructions; em dashes; scary words (death,
accident, loss, altercation); guilt, streaks or score-keeping about yesterday.

**Signs:** always labelled "Sun sign" or "Moon sign" (D27, D28). Vedic readings lead with the Moon
sign. The Sun sign is shown because people recognise it.

**Remedies** ("What can you do"): easy and free only (mantra, water, colour, small habit), gentle and
story-like voice (D25, D39). Variation comes from the engine with a reason, never from the AI (D36,
D37). Repeats are fine if the engine says so, and are referred to by pattern (D26). This section is
pinned for Hitesh's in-depth review; do not redesign without him.

## 4. Design system

**Philosophy (D14):** polished, soft, minimal colour, fluid motion. Type is the hero. Nothing
decorative. Premium means space and restraint, not cards and ornaments.

**Colours** (`app/lib/core/theme.dart`, `SitaraColors`):

| Token | Hex | Use |
| --- | --- | --- |
| `paper` | #F6F2EC | Background everywhere except the reveal |
| `paperDeep` | #EDE7DE | Dividers, input fills, quiet surfaces |
| `ink` | #1F1D2B | Primary text, primary buttons |
| `inkSoft` | #4A4658 | Body text |
| `muted` | #8A8597 | Captions, labels |
| `dusk` | #7B6FAE | Accent. Rule: only on the exact times of day, plus a few onboarding accents |
| `gold` | #C6A664 | The star mark on reveals |
| `night`, `nightSoft` | #15142A, #24223F | The 5 second reveal screen |
| `strong` `good` `steady` `careful` `rough` | greens to dusty rose | Band tints, now used sparingly |

**Type** (`SitaraType`), via the `google_fonts` package:

- **Fraunces** (soft serif) for headlines, sign reveals and times: `SitaraType.display(size)`. Use it
  large and in one weight.
- **Inter** for body and UI: `SitaraType.body(size)`, labels `SitaraType.label(size)` (letter-spaced
  caps).
- Headline on home: Fraunces 34. Body 15 to 17. Labels 11 to 12.
- Fonts are fetched at runtime today (needs the INTERNET permission). Before release, bundle them as
  assets and set `GoogleFonts.config.allowRuntimeFetching = false`. If Hindi comes, pick a hero face
  with Devanagari (P14).

**Motion theme** (approved 2 Dec 2026): slow motion where there is no reading, stillness where
there is. `Starfield` dots drift a few pixels per second on independent slow paths (45 to 110 second
periods since v0.6.0, about 40% quicker than v0.5.0), as if through a thick liquid, on
onboarding. **The intro** (next build, approved by Hitesh 3 Dec 2026, after Richa read the old drift
as dirt on the screen) uses `IntroStars` instead: 16 soft dots with a faint glow, only above the
headline, twinkle in at staggered times from the first fraction of a second (2.6 s), then glide on a
gentle curve into one lavender point, the Bindu, just above "How is your day?" (2.4 s), which then
breathes on a 4.5 s cycle. With "remove animations" on, only the still Bindu shows. On the Sun and Moon sign reveals the dots form that sign's constellation (`Constellation`,
simplified real star patterns in `widgets/constellation.dart`), centred in the open space directly
above the sign word: they drift in, settle, link up, hold a beat, then soften. The text stays clean. Loading uses `ConvergingDots`. Home
has the `DayArc` with the Bindu dot at now and no drifting dots at all (removed 4 Dec 2026: on
Hitesh's phone they drifted over the headline, which breaks D60); the reading itself never moves. Guardrails: honours Android's remove-animations setting
(`MediaQuery.disableAnimations`), tickers stop when the app is not drawing, no new text animation.

**Transitions** (`SitaraMotion`): `quick` 280ms, `calm` 520ms, `slow` 900ms, curve `easeOutCubic`.
Every route change uses `calmRoute()` (crossfade with 2% rise). Text enters with `FadeRise`
(staggered fade and small rise). Haptics: light impact on primary buttons, selection clicks on
pickers and chips, medium impact on reveals. Sound is off by default with a toggle (D32); no audio is
wired yet.

**Logo and wordmark** (chosen 2 Dec 2026): **Bindu on paper**, a serif "s" in ink with a lavender
dot above it on a cream tile. Sources, usage table and the explored concepts are in `design/`
(`design/README.md`, mockups in `design/mockups/`). In the app: launcher icon (adaptive, with a
themed monochrome layer), notification icon `ic_stat_sitara`, and the lowercase "sitara" wordmark
image (`assets/brand/wordmark.png`) small at the top of the intro and faded in the home footer. The
brand never appears as a big title, so nothing reads like the user's name.

**Layout:** 28px side padding. Generous vertical space; uneven spacing is deliberate (big gap after
the headline block, tighter inside pairs). Avoid stacks of rounded cards on home.

## 5. Repository layout

```
sitara/
  CLAUDE.md                 rules for AI agents
  README.md                 short entry point
  docs/
    HANDBOOK.md             this file
    PRD.md                  product snapshot
    voice-guide.md          voice, philosophy, LLM prompt rules
    chart-contract-v1.md    NatalChart and DailyContext shapes
    reading-contract-v0.md  Reading shape (what home shows)
    review/                 prompts used for external second opinions
  design/                   logo sources (Bindu), mockups, usage notes (design/README.md)
  store/play/               Google Play listing: descriptions, icon, feature graphic, screenshots (store/play/README.md)
  store/appstore/           App Store listing: subtitle, keywords, review notes, age rating and App Privacy answers, screenshots
  mocks/                    chart contract v1 mocks, 5 users x 7 days (1 to 7 Dec 2026)
    readings/               reading/v0 mocks generated by tools/make_readings.py
  engine/                   real chart engine in TypeScript (Node 22+ and Supabase Edge Functions), full guide docs/ENGINE.md
    src/                    astro.ts (Lahiri positions), time.ts (birth time to UTC + overrides), natal.ts (NatalChart, dasha), daily.ts (DailyContext)
    test/                   regression against the Swiss Ephemeris baseline (53 charts), run with npm test
  tools/
    make_readings.py        mock reading generator (stand-in for rules layer + LLM)
    api-eval/               astrology API accuracy kit (Swiss Ephemeris baseline, 53 charts)
    store-screens/          retakes the Play and App Store screenshots from a web build of the app
  app/                      the Flutter app
    pubspec.yaml
    lib/ ...                see section 12
    assets/content/         traits.json (reveal copy), cities.tsv (GeoNames, 34,258 cities, from tools/make_cities.py)
    assets/mocks            symlink to ../../mocks
    android/                generated by flutter create, plus our manifest edits
    ios/                    generated by flutter create (4 Dec 2026), plus our edits (6, "Building for iOS")
    test/core_test.dart
```

## 6. Setup, build, run, test, release

**Toolchain** (on Hitesh's Mac, 1 Dec 2026): Flutter 3.50.1 stable (Homebrew cask), Android Studio
with SDK 36 and command-line tools, emulator `Medium_Phone_API_37.0`. Dart SDK constraint
`>=3.5.0 <4.0.0`.

macOS Gatekeeper may block Flutter's own binaries (`gen_snapshot`, analyzer). Fix once:
`xattr -dr com.apple.quarantine /opt/homebrew/share/flutter`.

**Commands** (from `app/`):

| Task | Command |
| --- | --- |
| Get packages | `flutter pub get` |
| Run with Supabase | `flutter run --dart-define-from-file=config/supabase.json` |
| Unit tests | `flutter test` |
| Run on emulator or phone | `flutter run` (press `r` to hot reload, `q` to quit) |
| Debug APK | `flutter build apk --debug` |
| Release APKs (small, per CPU) | `flutter build apk --release --split-per-abi --dart-define-from-file=config/supabase.json` (use `app-arm64-v8a-release.apk` for phones) |
| Static analysis | `flutter analyze` (may need the xattr fix above) |
| Regenerate reading mocks | `python3 tools/make_readings.py` (from repo root, stdlib only) |

**Running on a real phone:** enable Developer options (tap Build number 7 times), turn on USB
debugging, plug in, allow the prompt, then `flutter run`. Or install a release APK directly.

**Debug-only tools on home:** a purple "Preview data" line shows which mock persona is behind the
screen (tap to cycle personas) and chips for 1 to 7 Dec (tap to switch day). Hidden in release.

**Versioning:** `version:` in `app/pubspec.yaml` stays in step with annotated git tags at stable
milestones (`v0.1.0`, `v0.1.1`, `v0.2.0`). Tag with `git tag -a vX.Y.Z -m "..."`, push with
`git push origin main --follow-tags`, only after Hitesh's OK.

**Releasing to Google Play** (set up 3 Dec 2026, Play App Signing on):
- Google keeps the app signing key. We sign uploads with our own **upload key**:
  `~/.sitara/sitara-upload.jks` on Hitesh's Mac, alias `upload`, outside the repo. Back it up (a
  password manager plus an offline copy). If it is lost, Google can reset it, but that takes a
  support request and days.
- The passwords live in `~/.sitara/key.properties` next to the keystore (created 4 Dec 2026 from
  `android/key.properties.example`, permissions 600; Hitesh types the two passwords in himself, they
  never go in chat or git). `android/key.properties` (gitignored) is a symlink to it:
  `ln -s ~/.sitara/key.properties app/android/key.properties`. Keystore path, alias `upload`. `android/app/build.gradle.kts` signs release builds with it, and falls
  back to the debug key when the file is missing (fine for side-loading, rejected by Play).
- Build: `flutter build appbundle --release --dart-define-from-file=config/supabase.json` gives
  `build/app/outputs/bundle/release/app-release.aab`. Every upload needs a higher `versionCode` (the
  number after `+` in `pubspec.yaml`).
- The Play app already exists as "Sitara: How is your day?" (package `today.sitara.app`, free,
  en-US, created 3 Dec 2026). First closed-test upload: v0.8.0 (version code 9), 4 Dec 2026.
- v0.9.0 (version code 10) is the real-engine build. The privacy policy (sitara.today/privacy),
  sitara.today/delete and the updated data safety form were live before it was uploaded.
- **Shipping the real-engine build (v0.9.0) was one step with three parts:**
  the privacy policy on sitara.today goes live, the Play data safety form is updated (birth details
  and the chart are now stored on the server in the person's own account, deletable in the app),
  and the new bundle is uploaded. The v0.8.0 form only declares details sent with a friend invite.
- Target SDK 36, min SDK 24 (Flutter defaults). The Play Install Referrer carries invites through
  install (8.4); it only works for installs from Play, so test the invite on the closed track.

**Store listing** (4 Dec 2026): everything typed or uploaded into the Play listing lives in
`store/play/`, with `store/play/README.md` explaining each field, the rules the copy follows and how
to retake the screenshots (`tools/store-screens/`). The rule to keep: the listing describes only
what the shipped build does, and its privacy lines must agree with the Data safety form. When a
feature ships (notifications, Ask Sitara answers, paid reads, Google sign-in), add it to
`full-description.txt` and update the Console in the same piece of work.

The App Store listing (`store/appstore/`, prepared 4 Dec 2026 for the 1.0.0 submission) reuses
the Play copy but leads with what only Sitara does, the good hour to the minute and the hour you
share, because App Store guideline 4.3(b) rejects look-alike astrology apps. Its App Privacy
answers must match `app/ios/Runner/PrivacyInfo.xcprivacy` and the Play Data safety form; change all
three together.

**Building for iOS** (prepared and first built 4 Dec 2026 on branch `ios-setup`):

Why now: D4 said iOS comes after retention is proven. Hitesh chose on 4 Dec 2026 to prepare the iOS
build early so a TestFlight build is ready when wanted. Record that change in the decisions log
(D4) and then `docs/PRD.md`.

*What a Mac needs.* Full Xcode from the Mac App Store (the Command Line Tools alone are not enough),
opened once with the iOS platform ticked so a simulator downloads, then:
`sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`,
`sudo xcodebuild -runFirstLaunch` and `sudo xcodebuild -license accept`. `flutter doctor` should
then show a tick for Xcode. CocoaPods (`brew install cocoapods`) is optional today: Flutter 3.50
builds iOS plugins with Swift Package Manager, and every plugin the app uses on iOS (`app_links`,
`share_plus`, `shared_preferences`, `url_launcher`) ships a Swift package, so there is no `Podfile`.
`path_provider` on iOS is pure Dart (FFI), and `play_install_referrer` has no iOS part at all.
Install CocoaPods only if a future plugin lacks a Swift package (Flutter will then create a `Podfile`).

*Commands* (from `app/`): `flutter build ios --simulator --debug` to check it compiles,
`flutter run` with a simulator open to try it, and later
`flutter build ipa --release --dart-define-from-file=config/supabase.json` for TestFlight.

*What is configured in `app/ios/` and why:*
- **Bundle identifier `today.sitara.app`** in every build configuration of the Runner target (tests:
  `today.sitara.app.RunnerTests`), the same id as Android so the two stores and sitara.today agree.
  It is permanent once the app exists in App Store Connect.
- **Name** "Sitara" (`CFBundleDisplayName` and `CFBundleName` in `Runner/Info.plist`). Version and
  build number come from `pubspec.yaml` (`0.8.0+9` gives version 0.8.0, build 9) through Flutter.
- **iPhone only** (`TARGETED_DEVICE_FAMILY = 1`). An iPad build would need iPad screenshots for
  review, a layout check on large screens, and an anchor for the share sheet popover. iPads can
  still run the iPhone app. Change to `"1,2"` if Hitesh wants a real iPad app.
- **Minimum iOS 15.0**, set in the Xcode project (all three build configurations). The plugins
  need iOS 12 or 13; 15 is the floor chosen to keep testing small. Flutter writes the same number into
  the generated Swift package, so there is no second place to keep in step.
- **App icon:** a single 1024 by 1024 PNG (`Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`).
  Xcode makes every smaller size from it. It is `design/logo/icon-full.svg`, the Bindu on paper tile
  that also makes the Play Store icon, rendered with
  `rsvg-convert -w 1024 -h 1024 -b '#f6f2ec' design/logo/icon-full.svg -o AppIcon-1024.png`. The
  `-b` flag fills the background, so the PNG has no alpha channel (Apple rejects icons with alpha).
  iOS rounds the corners itself; do not round them in the file.
- **Launch screen:** `Runner/Base.lproj/LaunchScreen.storyboard` is a plain paper background
  (`#F6F2EC`, `SitaraColors.paper`), no logo and no text, so the first frame of the intro follows
  without a flash.
- **Light only:** `UIUserInterfaceStyle = Light`, because the app has only a light theme
  (`core/theme.dart`). Without it, iOS dark mode would tint system sheets dark over a light app.
- **Export compliance:** `ITSAppUsesNonExemptEncryption = false`. The app uses only standard HTTPS,
  which is exempt, so App Store Connect stops asking on every upload.
- **Permissions:** the app asks for none on its own. One usage string is still required:
  `NSPhotoLibraryAddUsageDescription` ("Sitara saves your share card to Photos only when you choose
  Save Image."). The share card opens the iOS share sheet, which offers Save Image, and iOS closes
  an app that saves to Photos without this string. Add strings for location or notifications only
  when the app really asks for them.
- **Privacy manifest** (`Runner/PrivacyInfo.xcprivacy`, added to the Runner target's resources):
  no tracking, no tracking domains. Collected data, all linked to the user, used for app
  functionality only, never tracking: User ID (the Supabase anonymous account id), Name (the name
  the friend loop stores with an invite) and Other User Content (your own birth details stored with
  an invite, `supabase/0001_friend_links.sql`). Required reason API: UserDefaults, reason `CA92.1`
  (the app reads and writes its own settings through `shared_preferences`). Plugins ship their own
  manifests. When data use changes (for example D83's account storage), update this file and the App
  Privacy answers in App Store Connect together.
- **Play Install Referrer** is Android only. `InviteService.readInstallReferrer` returns `null` on
  anything but Android before touching the plugin, so Android behaves exactly as before.
- **Not added yet, on purpose:** Push Notifications, Sign in with Apple and Associated Domains.
  Each needs the capability turned on for `today.sitara.app` at developer.apple.com first, or
  signing fails. When it is, add it in Xcode (Runner target, Signing & Capabilities, "+ Capability"),
  which creates `Runner/Runner.entitlements`. Associated Domains will need
  `applinks:sitara.today` plus an `apple-app-site-association` file on the website, the iOS twin of
  `assetlinks.json`.

*Signing and TestFlight* (set up 4 Dec 2026). The Apple Developer account is an Individual
membership; its team is "Hitesh Rai Rajwania", **Team ID `U74B27F6Y8`** (not secret, it is in every
signed app). The App Store Connect record is "Sitara: How is your day?", SKU `sitara-ios`, bundle id
`today.sitara.app`. The Runner target uses automatic signing with `DEVELOPMENT_TEAM = U74B27F6Y8` in
all three build configurations. To sign anything, the Mac's Xcode must be signed in to that Apple ID
(Xcode, Settings, Apple Accounts).

Why the release build takes two steps: with automatic signing, `flutter build ipa` signs the archive
for development first, and Apple refuses to make a development profile for a team with no registered
iPhones ("Your team has no devices"). So we archive unsigned and let the export step sign it for the
App Store, which needs no devices. The export makes an "Apple Distribution" certificate and an App
Store profile on first use. From `app/`:

```
flutter build ipa --release --no-codesign --dart-define-from-file=config/supabase.json
xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive \
  -exportOptionsPlist ios/export/ExportOptions.plist -exportPath build/ios/ipa -allowProvisioningUpdates
```

The result is `build/ios/ipa/Sitara.ipa`. `ios/export/ExportOptions.plist` says: method
`app-store-connect`, team `U74B27F6Y8`, automatic signing, keep our own version and build numbers.
Every upload needs a higher build number (the number after `+` in `pubspec.yaml`, shared with
Android's `versionCode`). Leave out `--dart-define-from-file` and the build has no Supabase, so
accounts and the friend loop stay off. Once a real iPhone is registered, plain
`flutter build ipa --release --dart-define-from-file=config/supabase.json` also works.

Upload with Apple's free **Transporter** app (Mac App Store): sign in, drag in `Sitara.ipa`, Deliver.
Or with Xcode: Window, Organizer, select the archive, Distribute App, App Store Connect, Upload.
Processing takes 5 to 30 minutes. Then, in App Store Connect under TestFlight, fill in Test
Information (a short beta description, feedback email `hello@sitara.today`), add internal testers
(people on the developer account), and the build is installable from the TestFlight app. External
testers need a Beta App Review first. Export compliance is already answered by
`ITSAppUsesNonExemptEncryption = false`.

## 7. App architecture

```
main.dart
  ProfileScope (InheritedNotifier<ProfileController>)   app-wide state, in memory
    MaterialApp(theme: buildSitaraTheme())
      OnboardingFlow  --pushReplacement-->  RevealScreen  --pushReplacement-->  HomeScreen
                 reads/writes ProfileController          reads ProfileController + SitaraRepository
```

- **State:** a single `ProfileController` (a `ChangeNotifier`) holds everything onboarding collects
  plus a few UI flags. It is exposed through `ProfileScope`. Use `ProfileScope.of(context)` in
  `build` (rebuilds on change) and `ProfileScope.read(context)` in callbacks and `initState`. Change
  state with `controller.update((p) { ... })`, which notifies listeners. No persistence yet.
- **Data:** all reads go through the `SitaraRepository` interface. Today `MockRepository` loads JSON
  from bundled assets. A real backend implements the same interface; nothing above it changes.
- **Contracts:** the UI only knows `NatalChart`, `DailyContext` (chart contract v1) and `Reading`
  (reading contract v0). Never a vendor's raw response.
- **Navigation:** onboarding is one widget with an internal step stack and an `AnimatedSwitcher`
  crossfade; Android back pops a step (`PopScope`). Screen-to-screen moves use `calmRoute`.
- **Time:** the contract gives ISO timestamps in the city's own offset. We read the wall clock from
  the string (`LocalClock.fromIso`) and never convert to the phone's zone.

**How mocks are wired.** There is no chart engine yet. After the birth time step,
`MockRepository.personaFor` picks a persona: unknown time always gives `u_priya` (whose Moon changed
sign that day, so the user sees the pick-between-two screen); otherwise the date of birth hashes to
`u_asha`, `u_rohan`, `u_meera` or `u_james`. The Sun sign is computed from the real date of birth.
Home shows that persona's reading for today's date clamped into 1 to 7 Dec 2026
(`mockDateFor`), with the persona's first name swapped for the user's (`Reading.personalised`).

## 8. Screens, one by one

### 8.1 Onboarding (`features/onboarding/`)

Order (D17, D31, D41, D43): intro, name, date of birth, Sun sign reveal, birth time (or "I don't
know"), Moon sign reveal (or pick between two), birth place, current location, then the reveal
screen. One question per screen. No login (D16). Progress dots at top right (5 steps).

| Step | Widget | What it does |
| --- | --- | --- |
| Intro | `IntroStep` | Small "sitara" wordmark image at the top, "How is your day?" as the headline (Fraunces 44), "What the day ahead is like, and when it turns." under it, Begin button, and one quiet consent line (D12, D83): "By continuing, you agree that your birth details are kept in your private account so Sitara can write your day. Delete them any time in Settings." ("Settings" tinted dusk, not a link). Faint starfield. |
| Name | `NameStep` | Single text field, Fraunces 30, autofocus. Continue enabled when non-empty. |
| Date of birth | `DobStep` | Cupertino wheel (day, month, year), 1920 to today, default 15 Jan 1995. Saves `dob`. |
| Sun sign reveal | `SunRevealStep` | Tropical Sun sign from `tropicalSunSign`, gold star mark, nickname and trait line from `traits.json`. |
| Birth time | `TimeStep` | Cupertino time wheel (12-hour). "I don't know my birth time" goes to the next row. Saves `timeMode = exact`, `birthTime`. |
| I don't know | `TimeUnknownStep` | Choose a rough range (morning, afternoon, evening, night) or "I have no idea". Saves `timeMode = range` or `unknown`. |
| Moon sign reveal | `MoonRevealStep` | Loads the persona's natal chart. Shows Moon sign, nickname, trait line, and Sun and Moon sign chips side by side (D28). If birth time is unknown and the Moon changed sign that day (`moonSignOptions` has two signs), first asks `_MorningOrNight`: "Were you born closer to morning or night?" (morning: the earlier sign, night: the later sign, not sure: the likelier sign, said once). Replaces the old pick-a-sign screen (D43 updated 2 Dec 2026). |
| Birth place | `PlaceStep.birth` | `searchCities` over GeoNames (`data/cities.dart`): name prefix first, home country first, old names (Bombay, Bangalore) map to new. |
| Current location | `PlaceStep.current` | Same list plus "Same as where I was born". Explains it drives the day's hours. Kept on purpose (P3 rejected). |

Every reveal step uses `_RevealLayout`, which scrolls on small screens instead of overflowing.

### 8.2 Reveal (`features/reveal/reveal_screen.dart`)

About 5.4 seconds on deep indigo (D29, D42). `_OrbitPainter` draws 12 points orbiting with trails
that speed up (easeInCubic), collapse into one gold star with a glow, then a check mark draws. Trait
lines fade in one by one: Sun sign with nickname, Moon sign with nickname, the Moon trait line, and
the element-pair line. At 70% a medium haptic fires; then "Your day is ready, {name}." The reading
and daily context are pre-loaded so home opens instantly. Sets `onboarded = true` and replaces
itself with `HomeScreen(firstReading: true)`.

Open review points: Grok suggested a shorter reveal on the paper colour and no trait lines; these
touch D28, D29, D41, D42 and are Hitesh's call.

### 8.3 Home (`features/home/`, layout in `reading_v5.dart`)

Approved redesign (mocks: "Sitara daily reading mocks", https://claude.ai/artifact/WvYJgVphWDRbEMZLZy3wvs,
approved by Hitesh 2 Dec 2026). The same day reads differently before, during and after the good hour,
by the city's clock (`cityMinutesNow`, `hourStateFor`). Top to bottom:

1. **Top bar** (home declutter, mockup https://claude.ai/artifact/5t2hvpe8oYsh2MaaXSbdpn, approved by
   Hitesh 4 Dec 2026): `DaySwitch`, one filled pill with Yesterday, Today, Tomorrow. The chosen day sits on
   a raised paper chip that glides between them (520 ms); a day with no data is faded and does nothing.
   On the first three opens a soft lavender light passes once over "Tomorrow" (1.4 s after load), so
   people find it. Settings icon to the right (daily note, sign-in, invite link, sound, Licences).
   Tapping a word or swiping the reading sideways (fling over 250 px/s) changes the day with a 520 ms
   cross-fade, never a slide. Nothing before yesterday or after tomorrow.
   - **The date** is the small violet label above the headline on all three days ("FRIDAY, 4 DECEMBER").
     The city's name joins it only when the phone is in another zone than the reading's city
     ("... · LONDON TIME", `sameOffsetAsPhone`). There is no separate date or "{city} time" line any more.
   - **Tomorrow:** the full reading as it reads before the good hour, with "Today leans..." turned into
     "Tomorrow leans...". No share icon, shared hours or arc sheet.
   - **Yesterday:** a check-in, not a reading. The headline asks "How did yesterday feel to you?"
     ("How did yesterday go for Riya?" on someone else's day), the line under says what we read
     (`ourReadOfYesterday`: "We read it as a day that leaned towards the people around you."), then
     Easy, Mixed, Hard as three equal pills (own day only, `_YesterdayCheck`, saved as `checkin_<date>`).
     Before a tap: "One tap helps Sitara learn how your days really go. Only you see your answers."
     After a tap, a warm reply card (`checkInReply`, using the engine's `tone` for that day): "Hard" on a
     day we read as rough or careful says "Sorry it was a hard one. The heavy part was the sky, not you.";
     "Easy" on such a day says "Easier than we read it. Good."; never an argument, never guilt. Then
     "Today is a new one." and "See today →". Parts are folded; no hours, areas, remedy, Ask or Why.
     **Not built yet, on purpose:** the "trust mirror" (how many of your last five days Sitara matched).
     It waits for the real engine, so a mock can never show a misleading score.
   - The notification ask shows only on Today.
2. **Debug bar** (debug builds only): persona switcher, time override (Now, 9am, 1:30pm, 7pm), days.
3. **Day arc** (`DayArc`): a thin arc from sunrise to 10pm with the lavender Bindu dot at "now",
   moving with time (checked once a minute). Tap it for `showDayArcSheet`: the time now (city time),
   today's good hour (ahead, now or earlier) and tomorrow's. No caption under it (the old "your day"
   hint went in the declutter).
4. **Name** with a chevron, opening "This day is for" (8.4).
5. **Headline** (Fraunces 31), one per state from the engine: before ("A good day that gets better
   from 2:46pm."), during ("The clearest part of your day is now, until 3:38pm."), after ("A quiet
   evening."), or, after the hour but before 5pm, the afternoon ("A slower afternoon. Keep it light.").
   A past hour never leads. Times in dusk violet.
6. **The line under it:** what the day is about (the engine's theme, e.g. "Today leans towards the
   people around you. Conversations go further than tasks."); in the evening "The day still leans...".
7. **Hours** (`HoursBlockV5`): before, "Good hour" plus "Leave empty" if still ahead; during, the hour
   with a thin progress bar and "N min left"; after, "Tomorrow's good hour" with the weekday under it
   ("Friday"), so it never reads as today's hour. Tapping it opens the Tomorrow tab.
   One word for this everywhere the reader sees it: "good hour" (Hitesh left the call to Claude, 4 Dec 2026;
   the mockup's "easy hour" became "good hour" to match the hours block, Why tags, notification copy and
   the friend loop, which used to say "easy hour").
8. **The day in parts** (`DayPartsV5`): Morning, Afternoon, Evening, plus Night only when the Moon
   changes sign or star after 10pm. Each has a feel word in italic Fraunces and one line. Now is
   shaded with a NOW tag; past parts fold to one dimmed line marked "done" (tap to reopen).
   When the engine sends `parts_summary` (the three parts share one label, such as "Even all day";
   v0.9.1, from Hitesh's review of three "Even" labels in a row reading like demo content), it shows
   once under the section label and the per-part labels are hidden, so each part's line carries the
   difference. The engine also labels a part holding only the stuck stretch "A slow patch", and the
   "Leave empty" text now comes from the server ("Better to hold fresh starts and big decisions until
   after."); the preview mocks use the same line.
8b. **Ask Sitara** (`ask_sitara.dart`, own day, Today and Tomorrow): right after the day, where a
   question is most likely. "Ask Sitara" in Fraunces with an "EARLY ACCESS" pill ("Early access", not
   "Beta": it says you got in first, not that it is broken), the line "Talk through your day, the
   people in it, or your home.", and a field whose placeholder types example questions built from the
   reading (`askExamples`): one from the slowest part of the day ("Why does my morning feel low?"), one
   about the first person on your list ("Is tonight good to talk to Riya?"), "Should I speak up
   tomorrow?" and "Where should my desk face?". It types, holds 1.8 s, erases, and stops while the field
   has focus or text; with remove-animations on, whole questions swap every 3.5 s. Sending (arrow or the
   keyboard's send key) keeps the question on the phone (`ask_questions`, D12) and opens an honest
   sheet: the question, then "We're opening this to a few people first." and "We've saved your question
   and will reply here." No price. Answers are not built yet; when they are, the saved questions get
   answered first.
9. **What moved today** (`MovedAreasV5`): at most three areas (People, Work, Money, How you feel),
   a positive one first, each with a short italic word and one sentence. Evening uses its own lines
   and drops Work.
10. **A small thing for today** (`OneRemedyV5`): one remedy, open. Planet names are tappable.
11. **Why this reading?** (collapsed, `WhyTaggedV5`): Moon and Sun sign chips, then lines tagged with
    what they explain (THE DAY, MORNING, GOOD HOUR, LEAVE EMPTY, NIGHT; tags name what the reader sees, never an internal slot), then "Based on ... Edit".
12. Someone else's day: the "Get Sitara" invite (once per person, counted only when seen).
13. **"See your day with someone you love"** (opens 8.4), then **Coming soon** with "Planning
    something big? Find the best day for it." (fake door). Both back on the reading in v0.7.0.
14. Footer wordmark.

Also from v0.7.0: a share icon beside the name (own day only) opens `showShareCard`
(`share_card.dart`), today's headline on a 9:16 paper card shared as a PNG. `SharedHoursLine` under
the theme line: "Shared hours today: Riya 6:10pm", built from `sharedDayFor`, hidden when nothing
shared is left today. The day arc sheet says "Good for the same kind of thing." when tomorrow's line
would repeat today's.

While loading, `ConvergingDots` replaces a spinner. A faint drift of dots sits above the headline and
fades out as soon as the user scrolls.

**Notification ask** (`_NotifyAsk`, D30, revised 2 Dec 2026): never on the first visit, which is
about a good first impression. On a later visit it appears once the reader scrolls past "Now" to the
remedy divider, only on a day with something still ahead (not after the good hour), at most once per
session and twice in total, never on someone else's day. Honest copy until notifications
exist: "Daily notes are almost ready. Say yes and yours will start with your good hour, around 7am,
as soon as they switch on." On yes: "Thank you. We'll start your daily note as soon as it's ready."

**Someone else's day** uses the engine's `home_third` copy ("it isn't Richa", "the people around
them"), swapped in by `Reading.personalised`; "How you feel" becomes "How Richa feels".

### 8.4 People and the friend loop (`features/people/`, v0.7.0)

`showDayForSheet`: rows for you (labelled "You"), then each friend with an avatar and "Joined" or
"Added by you, only on this phone". Tapping a friend opens `FriendScreen`; Edit and a one-tap
remove (X) sit beside it. Remove also calls `InviteService.forget`. The last row is "Add someone close" with the grey line "Partner, family or a friend" (4 Dec 2026), which matches the home card's "Add a partner, family or a friend".

**Adding** (`openDetailsForm(friendMode: true)`): name, date wheel, time starting as unknown with the
nudge "Don't know it? Ask <name>, or skip for now.", optional place of birth, and "Where is <name>
these days?" (default "Same city as you"). DPDP line: "Only add someone who is happy for you to.
Their details stay private, on this phone, and are used only to write their readings." Save is
"See you two", which opens `FriendScreen`. `showProtectPrompt` still offers sign-in once after the
second person.

**`FriendScreen`** ("You and Riya"): JOINED or ADDED BY YOU, `pairLine` (`content/pairs.dart`, by
element pair, warm or neutral, hard pairs as "Different rhythms"), Moon sign chips ("likely" when
unsure), then TODAY, TOGETHER from `sharedDayFor`: an exact good hour when the friend's time is known
or they joined, otherwise the first part of the day still ahead where neither feels low ("An easier
evening for you both."), or "Most of today is done. Check back tomorrow." Below: "Ask Riya" (only
without the exact hour), "See Riya's day", the `pair_deep` fake door, and "Only you can see this.
Riya isn't told unless you send the link." Pair scoring is mock until the engine lands.

**Ask** (`askFriend`): makes a 12-character code, stores your name and details with it
(`InviteService.create`), and opens WhatsApp (`whatsapp://send`, falling back to `wa.me`) with an
editable draft and a Play Store link whose `referrer` is `invite=CODE&from=NAME`. Never sends itself.

**Joining:** on first launch `main.dart` reads the Play Install Referrer into
`LocalStore.pendingInvite`; the intro shows "<from> added you". After onboarding, home's
`_friendLoop` shows `showInviteConsent` once ("Share your good hours with Hitesh?"). On yes,
`accept_invite` stores the friend's details for the inviter and the inviter is added on this phone as
joined. If the server can't be reached it says "Couldn't connect just now" and adds nothing. The
inviter's app syncs `friend_links` on each open and turns the friend into JOINED with a snackbar.

On iOS the Play Install Referrer does not exist, so an iPhone install never carries the invite and
the intro never shows "<from> added you". The Ask link is also a Play Store link today. Both need an
iOS answer (an App Store link, and a link through sitara.today that carries the code) before the
friend loop works on iPhones; see 14.
Settings has "Got an invite link?" to paste a link by hand (side-loaded installs have no referrer).

**Server:** `supabase/0001_friend_links.sql` plus `0002_grants.sql` and `0003_delete_account.sql` (run each once in the Supabase SQL Editor; this project does not grant new tables to `authenticated` by default): tables
`invites` and `friend_links` with row-level security (each side reads only its own rows), plus
security-definer `get_invite` and `accept_invite`. Every call is best effort (`services/invites.dart`).

**Privacy:** details you add stay on the phone. Your own details go to the server only when you send
an invite; a friend's go only when they say yes. No contacts upload, no "friend is having a bad day",
no percentages, no streaks, no invite-to-unlock.

### 8.5 Settings and account (`features/settings/`, `services/auth.dart`)

`AuthService` (P4 accepted 2 Dec 2026): every install is an anonymous account, with optional
Google sign-in later so readings survive a new phone. Never say "nothing is lost".

**Status (2 Dec 2026): anonymous accounts are live.** Supabase project `kjnpvzagetqrtottsiql`
(https://kjnpvzagetqrtottsiql.supabase.co). `SupabaseAuthService` calls `signInAnonymously()` on
first launch in the background (never blocking the first screen); the session is kept on the phone
by `supabase_flutter`, so later launches reuse the same user. If offline or misconfigured the app
carries on locally and retries next launch. Only the session is sent; birth details stay on the
phone until sync is built (D12). "Allow anonymous sign-ins" is enabled in the dashboard (verified
on the emulator: "anonymous session ready", and no new user on relaunch).

**Config:** the URL and publishable key live in `app/config/supabase.json` (gitignored; copy
`app/config/supabase.example.json`). Pass them at build time:
`flutter run --dart-define-from-file=config/supabase.json` (same flag for `flutter build apk`). Without
the flag the app falls back to `LocalAuthService`. The publishable key is safe in an app, but keep
it out of git anyway; never put the secret or service-role key in the app.

**Still to do for Google sign-in:**
1. Google Cloud: an OAuth client for Android (package `today.sitara.app`, SHA-1 of the debug and
   upload keys) and a Web client ID.
2. Supabase: enable the Google provider with the Web client ID and secret; add the app's redirect
   (`today.sitara.app://login-callback`) to the allowed redirect URLs.
3. App: add `google_sign_in`, get an ID token natively, then `linkIdentity` / `signInWithIdToken`
   so the anonymous user becomes a Google user; implement `SupabaseAuthService.linkGoogle()`.

**Delete my data (D83, approved by Hitesh 4 Dec 2026; mockup
https://claude.ai/artifact/GFGK26k3ghZdifxYs93jhF, file `design/mockups/data-consent-and-delete.html`).**
Settings ends with a "YOUR DATA" label and one row, "Delete my data" (subtitle "Your birth details and
account, from this phone and our servers"). It closes Settings and opens one calm sheet
(`features/settings/delete_data.dart`): "Delete your data?", a short list of exactly what goes (birth
details and account; the people you added and links with friends who joined; check-ins and questions
asked), "Friends who joined you keep their own Sitara. You can start again any time.", an ink "Delete
my data" button and "Keep it". No red, no typing DELETE: the list is the confirmation.

Order matters: the server goes first. `AuthService.deleteAccount()` calls the `delete_my_account` RPC
(`supabase/0003_delete_account.sql`, run once in the SQL Editor), which deletes the caller's row in
`auth.users`; invites and friend links go with it by `on delete cascade`. Only if that worked does the
phone clear (`LocalStore.clearAll()`, `ProfileController.reset()`), then the app returns to the intro
with the snackbar "Your data is deleted. Sitara starts fresh." and a fresh anonymous session starts in
the background. If the server can't be reached the sheet says "Couldn't reach Sitara just now. Nothing
was deleted. Try again in a bit." and nothing is cleared, so a failed delete never leaves half the data.
Any future table holding a user's data (the engine's birth-details row included) must reference
`auth.users (id) on delete cascade` so this one call keeps deleting everything.

**Consent and storage timing.** The intro line says birth details are kept in your private account.
Storage went live with v0.9.0 on 4 Dec 2026, together with the updated privacy policy on sitara.today
and the consent line; older profiles see a one-time consent before their details sync. Friends'
details stay on the phone (D83).

**Data on the server:** see 10.0 (profiles and readings from the engine, D83). People added by hand stay on the phone.
The server side (`supabase/0004_engine.sql` to `0006_server_grants.sql`, Edge Functions `refresh`,
`nightly`, `collect`) was deployed on 4 Dec 2026; full design and deploy steps are in `docs/ENGINE.md`
section 11, and the app's calls are in `docs/server-api.md`. The AI writer receives no name, birth
details or account id (5 Dec 2026).

## 9. Data contracts

### 9.1 Chart contract v1 (`docs/chart-contract-v1.md`, examples in `mocks/`)

- **NatalChart** (once at signup): `birth` (date, time, `time_precision` exact|range|unknown, place
  with lat, lon, IANA tz, UTC, offset used, tz flags), `sun_sign_tropical`, `moon` (sign, longitude,
  nakshatra, pada), `moon_sign_options` (two signs when unknown time and the Moon changed sign),
  `lagna` (null when time unknown), `planets` (nine bodies, `Moon` null when unknown), `dasha`
  (Vimshottari maha and antar dates). Engine settings: Lahiri, mean node, 365.25-day dasha year,
  whole-sign houses.
- **DailyContext** (per user per day, for the current city): `city`, `sun` (sunrise, sunset, next
  sunrise), `panchang` (vara, tithi, paksha, yoga, karana, Moon nakshatra and its lord, when it ends,
  Moon sign and when it changes), `windows` (rahu kaal, yamaganda, gulika, abhijit, 24 horas with
  ruling planet, 16 choghadiyas with good|neutral|bad), `transits` (all nine), `current_dasha`,
  `personal` (tara index and name, Moon house from natal Moon).

Rules: times are ISO in the city's offset and shown as is; unknown time means null lagna and Moon
and maybe two Moon sign options; windows can be empty near the poles. Mock quirk: tara names use
alternate spellings (Pratyari, Sadhaka, Vadha); key on `index`.

### 9.2 Reading contract v0 (`docs/reading-contract-v0.md`)

What home shows: `confidence` (high|low), `tone` (strong|good|steady|careful|rough|split),
`headline_area`, `hard`, `notification`, and under `home`: `headline`, `summary` (the line under),
`chapters` (label, text), `areas` (area, band, lean, text), `window_lines` (best and avoid, with
start, end, text), `segments` (coarse Moon segments), `why` (reason id, title, text), `remedies`
(planet, kind, title, text, why), `remedy_callback`, `remedy_heading`, `remedy_intro`, and the v0.5
layer: `theme`, `headlines` and `unders` (before, during, after), `tomorrow`, `parts`, `areas_now`,
`areas_evening`, `why_tagged`; plus `home_third` for someone else's day; older fields `during`
(line while inside the hour), `later` (headline and summary once it has passed). Every clock time in prose must exist in
`window_lines`.

## 10. The reading engine

### 10.0 The app wired to the real engine (branch `app-engine`, 4 Dec 2026)

The real engine runs on Supabase (Edge Functions `refresh`, `nightly`, `collect`; design in
`docs/ENGINE.md` and the API in `docs/server-api.md`, both from the engine branch). The app never
computes a chart or a reading. `services/engine.dart` (`Engine`) is the whole client:

1. **Save** the person's own details to their `profiles` row: `first_name`, `birth` (BirthInput:
   date, `time_precision` exact, range or unknown, the time or the range, and the birth place with
   its IANA zone), `city` (where they are now) and `consent_at`. It updates first and inserts only
   if there is no row, because the app may not write `user_id` on an existing row (column grants).
   The last accepted row is remembered, so an unchanged profile is never written twice. Birth time
   ranges map to clock ranges: morning 06:00 to 11:59, afternoon 12:00 to 17:59, evening 18:00 to
   23:59, night 00:00 to 05:59.
2. **Refresh**: `functions.invoke('refresh')` computes the chart (about a second) and writes today's
   reading, plus tomorrow's after 6pm in the city (5 to 15 seconds each, the AI writer runs live).
   Only one refresh runs at a time; a second call joins it. Timeout 75 seconds.
3. **Pull**: reads the chart and `readings` for the phone's date plus or minus two days, and keeps
   both on the phone (`LocalStore.engineCache`), so the day opens at once and works offline.

**Where it shows up:**
- `MockRepository` serves the persona id `Engine.me` from the engine; every other id is still a
  preview persona (people added by hand stay on the phone, D62), with dates clamped into the mock
  week. `DailyContext` for the real day is made from the reading: sunrise is the start of the
  Morning part, the city is the saved current city. Nothing else in it is read by the screens.
- **Dates:** "today" is the city's date, worked out from the UTC offset written in the newest
  reading's own times (never the phone's zone). Yesterday and Tomorrow are tappable only when the
  server has written them: a new user has no yesterday, and tomorrow appears after the nightly run
  from 6pm in their city. Yesterday is always tappable: with no reading on the phone it shows "Your
  first day with Sitara is today. / Yesterday's reading isn't on your phone yet." and "See today"
  (approved by Hitesh 4 Dec 2026; second line changed from "will be here tomorrow" on 5 Dec 2026). The engine writes yesterday on a person's first day, so this is
  mostly the offline case.
- **Onboarding order changes** with the engine on, because the Moon sign needs the birth place:
  name, date, Sun sign, birth time, birth place, current location, a short wait ("Finding your Moon
  sign", with "Try again" if offline), Moon sign, reveal. Tapping Begin under the consent line
  stores `consent_at`. The wait saves the profile, starts `refresh` and polls only for the chart, so
  the reading keeps being written during the Moon sign and the reveal.
- **Home:** if today is not on the phone, it shows "Writing your day / This takes a few seconds."
  while it saves, refreshes and pulls; on failure, the old error line plus "Try again". On a normal
  open it pulls quietly in the background and reloads if anything changed (tomorrow arrived, a day
  was rewritten). The debug persona bar is hidden for the real day.
- **Editing your own details** saves them and rewrites the day ("Saved. Sitara is writing your day
  again."); the server clears the old chart when birth details change.
- **People who set up Sitara on an older build** (details on the phone only) see a one-time sheet,
  "Your day, from your own chart", with the same consent sentence as the intro and Continue or "Not
  now". Not now keeps the preview day and asks again on a later open.
- **Invites** never carry `me`: the inviter's details go with a preview persona, because the friend's
  phone cannot read someone else's server reading (the `pair` function is planned).
- **Delete my data** also clears the engine cache.

**Switch:** from v0.9.0 the engine is on in every build made with the Supabase config
(`--dart-define=SITARA_SYNC=false` turns it off for a preview-data test build). Before that it needed
`SITARA_SYNC=true`, because of rule zero below. The policy, the data safety form and the Delete pages
went live on 4 Dec 2026. Previously: on only in builds made with `--dart-define=SITARA_SYNC=true` plus the
Supabase config. Rule zero (server API): a real person's details are stored only once the consent
line, Delete my data and the privacy policy on sitara.today are all live, so the flag goes on in the
build that ships with the policy. Without the flag the app behaves exactly as before, on preview data.

**Checked on the emulator (4 Dec 2026, test account):** onboarding saved the profile, the real Moon
sign came back in about two seconds, the reading was on screen by the end of the reveal, a relaunch
opened instantly from the phone, Tomorrow and Yesterday were greyed (before 6pm, new account), the
older-build sheet appeared for a saved profile, and Delete my data removed the server account and
returned to the intro.

### 10.1 The mock engine (preview data)

**Production plan** (rules layer doc): pipeline = birth place to coordinates to timezone at birth to
UTC to natal chart (once). Each day: transits and current dasha, the deterministic rules layer scores
the day and produces a small JSON payload, a small LLM (e.g. Gemini Flash-Lite, batched overnight)
phrases it in the voice guide, a validator rejects any time or fact not in the payload, then the push
is scheduled at the user's local time. The LLM never chooses facts, angles or remedies.

**Real engine:** `engine/src/rules.ts` and `engine/src/reading.ts` are an exact TypeScript port of the mock script below (same output for all 35 mock days); see `docs/ENGINE.md` section 11. The app is not wired to it yet.

**Mock engine today:** `tools/make_readings.py` (Python 3, stdlib) reads `mocks/natal_*.json` and
`mocks/daily_*.json` and writes `mocks/readings/reading_<user>_<date>.json`. It follows the rules
doc closely enough to feel real:

1. **Segments:** split 06:00 to 23:00 at Moon nakshatra and sign changes. Valence per segment =
   chandra score (Moon house from natal Moon) + tara score (time known only). Starting scores are the
   rules doc's guesses (`TARA_SCORE`, `CHANDRA_SCORE`).
2. **Tone:** band of the hours-weighted mean (rough < careful < steady < good < strong), or `split`
   when neighbouring segments differ by 4 or more.
3. **Areas:** score per area from coupling to the day's valence plus tara flavour. Health and mind
   merge into "feel". Only areas with |score| > 1 are shown, top 3.
4. **Best hour:** the highest scoring hora between 07:30 and 20:00 that avoids rahu kaal, yamaganda and
   gulika, sits in the stronger part of a split day (relaxed only if nothing qualifies, in which case
   the split story is dropped), and is scored on segment valence, the hora lord's friendship with the
   lagna lord (or Moon sign lord), karaka match and a good choghadiya.
5. **What the hour suits:** from the hora lord via `HOUR_SUITS` (Mercury: talking things through;
   Jupiter: asking for help or advice; Venus: people you care about; Sun: speaking up; Mars: getting
   moving; Saturn: steady work; Moon: family). Only when the lord is friendly. Never an invented task.
6. **When it gets better:** a first pass marks which days are not hard; a hard day's copy ends with
   "Tomorrow starts lighter" or "{Weekday} looks lighter" when such a day exists.
7. **Leave empty:** rahu kaal, only if after 07:30 and not overlapping the best hour.
8. **Unknown birth time:** no tara, one segment, the hour widens to a two-hour window on round hours,
   the birth time note appears on the first day only.
9. **Copy:** templates in `make()` follow the voice guide (headline angles: second hard day, heavy
   start, strong until, slower day, strong, good, ordinary). Why has three plain reasons. Remedies are
   picked deterministically per planet (`REMEDIES`), the callback refers to yesterday by pattern.

Run it after any change to mocks or templates, then `flutter test` (which checks every reading
parses, has at most 3 areas, 0 or 3 chapters, and that the push and headline share the hour).

## 11. Backend and APIs (planned)

Most of this is not built yet. Network calls today: fonts, Supabase auth and the friend loop.

| Piece | Plan | Status |
| --- | --- | --- |
| Backend and DB | Supabase (free tier in dev, Pro before real users) | planned |
| Auth | No login at first open (D16). Supabase anonymous accounts (P4) | **live**; Google link pending |
| Friend links | `invites` and `friend_links` tables with RLS (`supabase/0001_friend_links.sql`) | **built**; SQL to run once |
| Push | Firebase Cloud Messaging, scheduled at the user's local 7am | planned |
| Calculations | **D61 (2 Dec 2026): no astrology API.** Our own engine in `engine/` on astronomy-engine (MIT), matching Swiss Ephemeris to about 2 arcseconds on the Moon across the 53-chart baseline. Natal chart and dasha (step 1), day facts (step 2) and rules v1 with the template writer (step 3, identical to the approved mock readings) built; AI writer next. Full guide: `docs/ENGINE.md`. Plan: https://claude.ai/artifact/HaC6XWy2AeoHgM3zSozwsy | in progress |
| Calculations (superseded) | Astrology API with an adapter to chart contract v1. Proposed DivineAPI (about $19/mo) with RoxyAPI as backup (P22). Call it only at signup (natal chart and full dasha table) plus once a day globally; compute sunrise, hora, rahu kaal, choghadiya and tithi in our own code (P23). Validate against Jagannatha Hora first (D8); live vendor test is parked until the UI is ready. Self-host Swiss Ephemeris later if needed (D6, D7: AGPL or CHF 700 licence). | parked |
| Birth place | Bundled GeoNames list + IANA tz database (D11), plus a historical override table for Bombay Time and Calcutta Time and a "before or after the clocks changed?" question for DST hours (P24). `engine/src/time.ts` does the conversion and flags `historical_local_time`, `ambiguous_time` and `nonexistent_time` | engine built, app not wired |
| Copy | Rules layer + small LLM batched overnight, validator, templated fallback | planned |
| Privacy | Birth data is personal data under India's DPDP Act: consent and secure storage from day one (D12) | consent line done |
| Analytics | Fake-door taps, answers, notify sign-ups, notification opt-in, D7 and D30 | not wired |

**Integrating a real backend:** implement `SitaraRepository` (natalChart, dailyContext, reading,
cities, traits) against the backend, keep returning the contract classes, swap `MockRepository()` in
`main.dart`. Replace persona selection in `OnboardingFlow._afterTime` with a real chart request.

## 12. Code reference: every file and public symbol

All paths under `app/lib/`.

**`main.dart`**: sets the system UI style and runs `SitaraApp`, which wraps `MaterialApp` in
`ProfileScope` with a `ProfileController(MockRepository())`. Home is `OnboardingFlow`.

**`core/theme.dart`**: `SitaraColors` (palette), `SitaraType.display/body/label` (Fraunces and Inter
styles), `buildSitaraTheme()` (Material 3 theme), `calmRoute(page)` (fade and rise route),
`SitaraMotion` (durations and curve).

**`core/time_format.dart`**: `LocalClock.fromIso(iso)` reads hour and minute from the string;
`format()` gives "4:05pm" or "4pm". `formatSpan(start, end)` gives "4:05 to 5pm". `formatContractDate`
gives "Tuesday, 1 December". `formatBirthDate`. `sameOffsetAsPhone(iso)` decides whether to label
times with the city. `greetingFor(hour)`. `weekdayOf(date)`, `shiftContractDate(date, days)`,
`ourReadOfYesterday(theme)` ("We read it as a day that leaned towards X."), `pastTheme(theme)` ("Today leans towards X." to "It leaned towards X.", else null).

**`core/zodiac.dart`**: `tropicalSunSign(dob)`, `signElement` (fire, earth, air, water),
`signGlyph` (unused now; glyphs rendered as emoji on Android, replaced by a gold star).

**`data/models.dart`**: `Json` typedef; `TimePrecision`; `Place`; `NatalChart` (with
`moonIsAmbiguous`); `TimeWindow.maybe`; `DailyContext` (with `hasWindows`); `Band` and
`BandLabel.label`; `AreaLine` (area, band, lean, text); `Chapter`; `WindowLine`; `Segment`;
`WhyItem`; `Remedy`; `Reading` (`fromJson`, `personalised(name)`); `areaLabel` map.

**`data/repository.dart`**: `SitaraRepository` interface; `TraitBank` (sun, moon, pair maps);
`MockRepository` (asset loading with a cache, `personaFor`, `personaLabel`, `mockDates`,
`mockDateFor`).

**`state/profile.dart`**: `BirthTimeMode` (exact, range, unknown); `BirthTimeRange` with `label` and
`hint`; `ProfileController` fields: `name`, `dob`, `timeMode`, `birthTime`, `birthRange`,
`birthPlace`, `currentPlace`, `moonSign`, `moonSignUserPicked`, `personaId`, `mockDate`,
`onboarded`, `notificationsAccepted`, `soundOn`, `notifyAsks`, `notifyAskedThisSession`,
`birthTimeNoteShown`, `people` (list of `Person`), `activePersonId`, `activePerson`, `getSitaraShown`,
`protectPromptShown`, `debugMinutes`, `fakeDoorTaps`, `fakeDoorNotify`, `fakeDoorAnswers`; `update()`; `reset()` (back to a fresh install, used by Delete my data);
`timeKnown`. `Person` holds name, date, time mode, time, place and its mock `personaId`. `ProfileScope.of/read`.

**`widgets/common.dart`**: `SitaraButton` (pill, dark or light, haptic), `QuietButton` (text),
`FadeRise` (staggered entrance), `StepLayout` (onboarding question layout with back and dots),
`SignChip` (labelled sign).

**`content/planets.dart`**: `Glossary.load()` (called in `main`) reads `assets/content/glossary.json`
(21 entries: 9 planets, 12 signs; id, kind, name, aliases, line, body, url) and exposes `byTerm`.
The file comes from the website project so app and site say the same thing.

**`services/local_store.dart`**: `LocalStore` (shared_preferences): visit count, notification asks,
arc hint seen, daily note time, `resetHints()`, yesterday check-ins (`checkIn`, `setCheckIn`),
Ask Sitara questions (`askQuestions`, `addAskQuestion`), `clearAll()` (Delete my data), `consentAt`, `engineCache`. Loaded in `main`.

**`widgets/constellation.dart`**: `Constellation`, the 12 sign patterns.

**`services/invites.dart`** (v0.7.0): `InviteService`: `readInstallReferrer`, `newCode`, `playLink`,
`parse`, and best-effort `create`, `get`, `accept`, `joined`, `forget` against `supabase/0001_friend_links.sql`.
`LocalStore` also keeps the profile (`loadProfile`, `saveProfile`, `clearProfile`) and `pendingInvite`.

**`content/pairs.dart`** (v0.7.0): `pairLine(moonA, moonB)`, one line per element pair.

**`features/people/friend_screen.dart`** (v0.7.0): `FriendScreen`, `SharedDay`, `sharedDayFor`,
`askFriend`, `inviterDetails`. **`invite_consent.dart`**: `applyDetails`, `showInviteConsent`.
**`features/home/share_card.dart`**: `showShareCard`.

**`services/engine.dart`** (app-engine): `Engine` (`init`, `on`, `servesSelf`, `me`, `save`, `refresh`,
`pull`, `ensureToday`, `startAndWaitForChart`, `resync`, `clear`, `cityToday`, `birthOf`, `reading`, `daily`,
`generation`). **`features/home/engine_consent.dart`**: `showEngineConsent`.

**`services/auth.dart`**: `AuthService`, `LocalAuthService` (offline fallback), `SupabaseAuthService`
(anonymous sign-in; `deleteAccount` via the `delete_my_account` RPC; `linkGoogle` pending). `main.dart` picks one from the `--dart-define` config.

**`features/people/`**: `details_form.dart` (`BirthDetails`, `openDetailsForm`, `describeBirth`),
`day_for_sheet.dart` (`showDayForSheet`, `showProtectPrompt`).

**`features/settings/settings_sheet.dart`**: `showSettingsSheet`, `linkGoogleAccount`.
**`features/settings/delete_data.dart`**: `showDeleteDataSheet`.

**`widgets/starfield.dart`**: `Starfield` (sparse twinkling points, `CustomPainter`).

**`widgets/intro_stars.dart`**: `IntroStars(target, color)`, the intro's twinkle-then-gather into the Bindu at `target`.

**`features/onboarding/`**: `onboarding_flow.dart` (`OnboardingStep`, `OnboardingFlow` with history
stack, `_afterTime` picks persona and loads the natal chart, `_finish` goes to the reveal);
`intro_step.dart` (`IntroStep`, `NameStep`); `birth_steps.dart` (`DobStep`, `TimeStep`,
`TimeUnknownStep`, `PlaceStep.birth/current`, `_ChoiceTile`, `_PlaceTile`); `sign_reveal_steps.dart`
(`_RevealLayout`: back arrow, footnote and button fixed, only the sign and its lines scroll (v0.9.0, so small
phones and large text never push the button off screen), `SunRevealStep`, `MoonRevealStep`, `_MoonPicker`).

**`features/reveal/reveal_screen.dart`**: `RevealScreen`, `_OrbitPainter`.

**`features/home/home_screen.dart`**: `HomeScreen` (loads the active person's reading, daily and natal
chart; notification ask on scroll; edit details), `HourState`, `cityMinutesNow`, `hourStateFor`,
`_ReadingView` (the layout in 8.3, with `day` -1, 0 or 1), `_GetSitara`, `_TopBar`, `DaySwitch` (the Yesterday, Today, Tomorrow pill), `_YesterdayCheck`, `checkInReply`,
`_DebugBar`, `_NotifyAsk`.

**`features/home/ask_sitara.dart`**: `AskSitaraTile(questions)`, the Ask Sitara door, its typing placeholder and its sheet; `askExamples(v5, friends, nowMinutes)`.

**`features/home/home_widgets.dart`**: `bandColor`, `SectionLabel`, `timeSpans` (violet times),
`HourBlock`, `ChapterList`, `AreaList`, `ExpandSection`, `WhyContent`, `RemedyContent`,
`PlanetText`, `showPlanetSheet`, `FakeDoorTile`, `showFakeDoorSheet` and `_FakeDoorSheet`.

**Assets:** `assets/content/traits.json` (Sun and Moon sign nickname and line, 16 element-pair lines;
warm or neutral only, never a flaw, D42), `assets/content/glossary.json`; `assets/content/cities.tsv` (GeoNames cities15000, CC BY 4.0, credit in Settings, Licences; rebuild with `python3 -I tools/make_cities.py <folder>`); `assets/mocks` (symlink).

**Android:** `android/app/src/main/AndroidManifest.xml` sets label "Sitara", the INTERNET permission
(fonts only) and a `<queries>` entry for https links (url_launcher). **Application id
`today.sitara.app`** (2 Dec 2026): the reverse of sitara.today, permanent once on Play, and the id
the site's `assetlinks.json` uses. The Kotlin namespace stays `app.sitara.sitara`.

**Tests:** `test/core_test.dart` covers time formatting, Sun sign boundaries, parsing of every mock,
the unknown-time persona, and the one-story rule.

## 13. Conventions and hard rules

- No em dashes anywhere (copy, docs, code strings).
- UI reads only the contracts. Vendors get adapters.
- Times shown in the city's zone, read from the ISO string, never converted.
- Always label signs. Unknown birth time is a first-class path on every screen.
- Copy follows `docs/voice-guide.md`. Discuss copy changes with Hitesh first.
- Small, focused commits. Commit messages say what and why. Update this handbook in the same commit.
- Single quotes in Dart, `const` where possible, lints from `flutter_lints` plus a few extras
  (`analysis_options.yaml`).
- No secrets in the repo (`key.properties`, keystores and `local.properties` are gitignored).

## 14. Known gaps, debt and open questions

**Built 2 Dec 2026 (v0.3.0, decisions D47 to D53 in the log):** intro subheading, name-only
greeting, time-of-opening states, notification ask moved down, remedy bridge and no planet labels,
tappable planet and sign explainers, edit details, morning-or-night question, "This day is for"
people sheet, account interface (stub), no prices, warm-only trait lines, application id
`today.sitara.app`.

**Built 2 Dec 2026 (v0.5.0):** the approved daily reading redesign, the slow motion theme, honest
notification copy, Coming soon moved to Settings, and Supabase anonymous accounts.

**Parked until the real engine exists** (from the redesign): "Ask about: Love, Family, Travel, Study"
and an optional evening question "Anything on tomorrow?" that tomorrow's reading answers.

**Built 2 Dec 2026 (v0.4.0, from Hitesh's phone review):** Bindu logo as the app and notification
icon, small wordmark on the intro with "How is your day?" as the headline, footer wordmark, Edit per
row in "This day is for", the "Get Sitara" visibility fix, third-person readings for other people.

**Still to decide or do:** wire Supabase auth (setup steps in 8.5);  the in-depth remedies review with Hitesh; the "How you feel" area label on someone else's day
(still second person).

**iOS (4 Dec 2026, branch `ios-setup`):** runs on the iPhone simulator and a signed App Store IPA
builds. On the reveal screen the text runs about 30 points past the bottom on an iPhone 17 sized
screen (402 by 874 points), which debug builds show as a yellow and black stripe; it is shared code,
so small Android phones may hit it too. Open: record the D4 change in the decisions log; invites from and to iPhones (8.4);
push, Sign in with Apple and Associated Domains
capabilities; whether to support iPad.

**Engineering debt:**
- The profile and people are kept on the phone (v0.7.0) but not synced; a new phone starts over.
- The inviter learns a friend joined only on their next open (snackbar); push needs FCM.
- Fonts fetched at runtime; bundle them before release.
- Release signing not configured.
- Real notification permission and scheduling not built.
- No historical timezone handling yet (Bombay Time, Calcutta Time, P24). Mock times stay in the mock city's zone, so the header shows your city's name only when its zone matches (`cityLabel`).
- `make_readings.py` still contains unused tables from earlier iterations (`ACTIONS`, `AREA_GUIDE`,
  `AREA_STRONG`, `AREA_WEAK`, `AREA_LINE`, `SPLIT_FEEL`, `TARA_PLAIN`, `TOPIC` flavour text) and
  `Reading.dayShape` / `day_shape` is no longer produced. Safe to remove in a cleanup commit.
- `signGlyph`, `bandColor` and `Reading.dayShape` are now unused.
- Remedies still show raw mantra names as titles and planet labels; pinned for Hitesh's review.

**Open product questions (decisions log):** brand voice details; English only or Hindi too (P14);
first 1,000 users plan; fake-door tap targets; sidereal vs tropical signs for Western users; numeric
score or bands only; five areas or fewer; anonymous auth (P4); markets and ad setup (P18 to P20);
API pick (P22 to P26); content philosophy (P27).

## 15. History

| Date | Tag | What changed |
| --- | --- | --- |
| 30 Nov 2026 | | Repo set up: CLAUDE.md, PRD, contracts, mocks, accuracy kit, Flutter scaffold written before Flutter was installed |
| 1 Dec 2026 | v0.1.0 | First run on emulator; Android folder generated; copy and layout iterations from Hitesh's reviews |
| 1 Dec 2026 | v0.1.1 | After Grok's review: one story per day, type-only hour block, chapters, only moved areas, plain Why, wider window for unknown birth time, coming-soon follow-up question |
| 1 Dec 2026 | v0.2.0 | Forecast-first voice ("It's the sky, not you, and it passes"), voice guide, what-the-hour-suits, when-it-gets-better look-ahead |
| 1 Dec 2026 | | App named "Sitara" on the home screen; INTERNET permission for fonts; release APK side-loaded on Hitesh's phone; this handbook |
| 5 Dec 2026 | v0.9.1 | Fixes from Hitesh's v0.9.0 review: Yesterday on day one says why, "Even all day" shown once instead of three labels, "A slow patch", new "Leave empty" line; the engine now writes yesterday on a person's first day |
| 4 Dec 2026 | v0.9.0 | Real readings from the Sitara engine on the server (D83): profile sync after the consent line, Moon sign after the birth place, "Writing your day", readings kept on the phone, Delete my data, one-time consent for older profiles, sign reveal screens keep the button on screen on small phones |
| 4 Dec 2026 | | App Store listing prepared: subtitle, promotional text, keywords, review notes, age rating (override 18+) and App Privacy answers, header asset, 8 screenshots at 1320x2868 (`store/appstore/`) |
| 4 Dec 2026 | | Google Play store listing: short and full descriptions, 512 icon (mark scaled for Play), feature graphic, 8 framed screenshots of real v0.8.0 screens (`store/play/`) |
| 4 Dec 2026 | | iOS signing (team U74B27F6Y8) and the first signed App Store IPA, 0.8.0 build 9 (6, "Signing and TestFlight") |
| 4 Dec 2026 | | iOS project prepared on branch `ios-setup`: bundle id `today.sitara.app`, iPhone only, iOS 15, Bindu paper icon, paper launch screen, privacy manifest, Play Install Referrer guarded to Android (6, "Building for iOS") |
| 4 Dec 2026 | v0.8.0 | Yesterday · Today · Tomorrow on home, yesterday check-in, Ask Sitara door, "The day" tag, intro stars gather into the Bindu, then the home declutter (day pill, date above the headline, no drift on reading screens, Ask Sitara after the day, reworked check-in, "Add someone close") |
| 3 Dec 2026 | v0.7.1 | GeoNames city search, your city in the header, Licences, grants SQL, Settings tidy |
| 3 Dec 2026 | v0.7.0 | Friend loop (add a friend, You and Riya, Ask on WhatsApp, invite and consent, shared hours), saved profile, share card, Coming soon back on the reading |
| 2 Dec 2026 | v0.6.0 | Faster drift, constellation on sign reveals, nudge never on first visit, tappable day arc, Daily note time and reset hints in Settings |
| 2 Dec 2026 | v0.5.0 | Daily reading redesign (time-aware headline, theme line, day in parts, moved areas, one remedy, tagged Why), slow motion theme, honest notification copy, Supabase anonymous accounts |
| 2 Dec 2026 | v0.4.0 | Bindu logo and wordmark, intro headline fix, Edit in the people sheet, Get Sitara fix, third-person readings for others |
| 2 Dec 2026 | v0.3.0 | Phone feedback round: time-of-opening states, people sheet, edit details, morning-or-night question, remedy bridge, glossary explainers, account interface, notification ask on scroll, application id `today.sitara.app` |
