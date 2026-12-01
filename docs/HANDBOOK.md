# Sitara developer handbook

Everything a new developer needs to work on Sitara without asking anyone. Keep it current: **every
commit that changes behaviour, copy rules, data shapes or setup updates this file in the same commit.**

Last updated: 1 Dec 2026, app version 0.2.0 (tag `v0.2.0`).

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
  what it suits. On ordinary days it gives permission ("If nothing needs it, that's fine too").
- **Push (7am):** same hour, written the same way. Leads with a real use of the hour, or else the
  forecast.
- At most two times on the main screen: the best hour, and a window to leave empty when real.

**Never:** orders in the headline; invented life details ("the call you've been putting off");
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

**Motion** (`SitaraMotion`): `quick` 280ms, `calm` 520ms, `slow` 900ms, curve `easeOutCubic`.
Every route change uses `calmRoute()` (crossfade with 2% rise). Text enters with `FadeRise`
(staggered fade and small rise). Haptics: light impact on primary buttons, selection clicks on
pickers and chips, medium impact on reveals. Sound is off by default with a toggle (D32); no audio is
wired yet.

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
  mocks/                    chart contract v1 mocks, 5 users x 7 days (1 to 7 Dec 2026)
    readings/               reading/v0 mocks generated by tools/make_readings.py
  tools/
    make_readings.py        mock reading generator (stand-in for rules layer + LLM)
    api-eval/               astrology API accuracy kit (Swiss Ephemeris baseline, 53 charts)
  app/                      the Flutter app
    pubspec.yaml
    lib/ ...                see section 12
    assets/content/         traits.json (reveal copy), cities.json (placeholder city list)
    assets/mocks            symlink to ../../mocks
    android/                generated by flutter create, plus our manifest edits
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
| Unit tests | `flutter test` |
| Run on emulator or phone | `flutter run` (press `r` to hot reload, `q` to quit) |
| Debug APK | `flutter build apk --debug` |
| Release APKs (small, per CPU) | `flutter build apk --release --split-per-abi` (use `app-arm64-v8a-release.apk` for phones) |
| Static analysis | `flutter analyze` (may need the xattr fix above) |
| Regenerate reading mocks | `python3 tools/make_readings.py` (from repo root, stdlib only) |

**Running on a real phone:** enable Developer options (tap Build number 7 times), turn on USB
debugging, plug in, allow the prompt, then `flutter run`. Or install a release APK directly.

**Debug-only tools on home:** a purple "Preview data" line shows which mock persona is behind the
screen (tap to cycle personas) and chips for 1 to 7 Dec (tap to switch day). Hidden in release.

**Versioning:** `version:` in `app/pubspec.yaml` stays in step with annotated git tags at stable
milestones (`v0.1.0`, `v0.1.1`, `v0.2.0`). Tag with `git tag -a vX.Y.Z -m "..."`, push with
`git push origin main --follow-tags`, only after Hitesh's OK.

**Release signing:** not set up. Release builds currently use the debug key (fine for side-loading,
not for the Play Store). Before the store: create an upload keystore, `android/key.properties`
(gitignored), and configure `signingConfigs` in `android/app/build.gradle`.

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
| Intro | `IntroStep` | Wordmark "Sitara", line "How is your day?", a subheading (**being rewritten**: no "calm words", no "morning"), Begin button, and one quiet DPDP consent line (D12). Faint starfield. |
| Name | `NameStep` | Single text field, Fraunces 30, autofocus. Continue enabled when non-empty. |
| Date of birth | `DobStep` | Cupertino wheel (day, month, year), 1920 to today, default 15 Jan 1995. Saves `dob`. |
| Sun sign reveal | `SunRevealStep` | Tropical Sun sign from `tropicalSunSign`, gold star mark, nickname and trait line from `traits.json`. |
| Birth time | `TimeStep` | Cupertino time wheel (12-hour). "I don't know my birth time" goes to the next row. Saves `timeMode = exact`, `birthTime`. |
| I don't know | `TimeUnknownStep` | Choose a rough range (morning, afternoon, evening, night) or "I have no idea". Saves `timeMode = range` or `unknown`. |
| Moon sign reveal | `MoonRevealStep` | Loads the persona's natal chart. Shows Moon sign, nickname, trait line, and Sun and Moon sign chips side by side (D28). If `moonSignOptions` has two signs and none is picked, shows `_MoonPicker`: "The Moon changed sign on the day you were born", two cards, tap to pick (D43). |
| Birth place | `PlaceStep.birth` | Search over `cities.json` (placeholder for GeoNames + IANA, D11). |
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

### 8.3 Home (`features/home/`)

Top to bottom:

1. **Top bar:** date ("Friday, 4 December") and city, sound toggle (off by default).
2. **Debug bar** (debug builds only).
3. **Greeting** "Good morning, {name}" (**known bug**: always morning; fix pending, likely drop time
   of day).
4. **Headline** in Fraunces 34, times highlighted in dusk violet (`timeSpans`).
5. **Line under it** (`reading.summary`).
6. **Hour block** (`HourBlock`): "Best hour" with the time in violet and what it is good for, and
   "Leave empty" when real. "Times in {city}" only when the phone's offset differs from the city's.
   Polar fallback text when there is no sunrise.
7. **How the day runs** (`ChapterList`): until your hour, your hour, after that.
8. **Areas** (`AreaList`): only the 2 or 3 that moved, under "Lean into" and "Go easy on". Empty
   groups hidden. Areas: work, money, love (Love and family), feel (How you feel).
9. **What can you do?** (`ExpandSection` + `RemedyContent`): optional callback line, remedy cards.
   **Pending:** a bridge so it continues the story, and removing planet labels like "KETU".
10. **Why this prediction for you?** (`ExpandSection` + `WhyContent`): Moon sign and Sun sign chips,
    then 2 or 3 plain reasons (your Moon, why the day changes, why this hour).
11. **Coming soon** (`FakeDoorTile` x2): "When should you do the big thing?" and "What will you two be
    like on an ordinary Tuesday?". Tap opens `showFakeDoorSheet`: one follow-up question (what the big
    thing is, or their first name), then "Launching soon" and an optional "Notify me". Taps, answers
    and notify sign-ups are stored in `ProfileController` (not sent anywhere yet). No prices (Hitesh,
    1 Dec 2026; this changes D3, pending his final call on showing a price after the tap).
12. **Make this more yours** (`_MakeItPersonal`), only when birth time is unknown.
13. Footer wordmark.

**Notification ask** (`_NotifyAsk`, D30): a dark card "Get this every morning at 7?" slides up 2.6s
after the first reading. Yes or Not now; stored in `notificationsAccepted`. **Pending:** move it
further down the page so only engaged readers see it, and frame it around their hour. No real
permission request or scheduling yet.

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
(planet, kind, title, text, why), `remedy_callback`. Every clock time in prose must exist in
`window_lines`.

## 10. The reading engine (mock today, real later)

**Production plan** (rules layer doc): pipeline = birth place to coordinates to timezone at birth to
UTC to natal chart (once). Each day: transits and current dasha, the deterministic rules layer scores
the day and produces a small JSON payload, a small LLM (e.g. Gemini Flash-Lite, batched overnight)
phrases it in the voice guide, a validator rejects any time or fact not in the payload, then the push
is scheduled at the user's local time. The LLM never chooses facts, angles or remedies.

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

Nothing below is built. The app makes no network calls except font fetching.

| Piece | Plan | Status |
| --- | --- | --- |
| Backend and DB | Supabase (free tier in dev, Pro before real users) | planned |
| Auth | No login at first open (D16). Anonymous auth under the hood is proposed (P4) | open |
| Push | Firebase Cloud Messaging, scheduled at the user's local 7am | planned |
| Calculations | Astrology API with an adapter to chart contract v1. Proposed DivineAPI (about $19/mo) with RoxyAPI as backup (P22). Call it only at signup (natal chart and full dasha table) plus once a day globally; compute sunrise, hora, rahu kaal, choghadiya and tithi in our own code (P23). Validate against Jagannatha Hora first (D8); live vendor test is parked until the UI is ready. Self-host Swiss Ephemeris later if needed (D6, D7: AGPL or CHF 700 licence). | parked |
| Birth place | Bundled GeoNames list + IANA tz database (D11), plus a historical override table for Bombay Time and Calcutta Time and a "before or after the clocks changed?" question for DST hours (P24) | planned |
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
times with the city. `greetingFor(hour)`.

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
`onboarded`, `notificationsAccepted`, `soundOn`, `fakeDoorTaps`, `fakeDoorNotify`,
`fakeDoorAnswers`; `update()`; `timeKnown`. `ProfileScope.of/read`.

**`widgets/common.dart`**: `SitaraButton` (pill, dark or light, haptic), `QuietButton` (text),
`FadeRise` (staggered entrance), `StepLayout` (onboarding question layout with back and dots),
`SignChip` (labelled sign).

**`widgets/starfield.dart`**: `Starfield` (sparse twinkling points, `CustomPainter`).

**`features/onboarding/`**: `onboarding_flow.dart` (`OnboardingStep`, `OnboardingFlow` with history
stack, `_afterTime` picks persona and loads the natal chart, `_finish` goes to the reveal);
`intro_step.dart` (`IntroStep`, `NameStep`); `birth_steps.dart` (`DobStep`, `TimeStep`,
`TimeUnknownStep`, `PlaceStep.birth/current`, `_ChoiceTile`, `_PlaceTile`); `sign_reveal_steps.dart`
(`_RevealLayout`, `SunRevealStep`, `MoonRevealStep`, `_MoonPicker`).

**`features/reveal/reveal_screen.dart`**: `RevealScreen`, `_OrbitPainter`.

**`features/home/home_screen.dart`**: `HomeScreen` (loads reading, daily, natal; notification ask
timing), `_ReadingView` (the layout in 8.3), `_TopBar`, `_DebugBar`, `_MakeItPersonal`, `_NotifyAsk`.

**`features/home/home_widgets.dart`**: `bandColor`, `SectionLabel`, `timeSpans` (violet times),
`HourBlock`, `ChapterList`, `AreaList`, `ExpandSection`, `WhyContent`, `RemedyContent`,
`FakeDoorTile`, `showFakeDoorSheet` and `_FakeDoorSheet`.

**Assets:** `assets/content/traits.json` (Sun and Moon sign nickname and line, 16 element-pair lines;
draft copy); `assets/content/cities.json` (39 cities, placeholder); `assets/mocks` (symlink).

**Android:** `android/app/src/main/AndroidManifest.xml` sets label "Sitara" and the INTERNET
permission (fonts only). Application id `app.sitara.sitara`.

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

**Pending Hitesh's go (discussed 1 Dec 2026):** intro subheading (options: "What the day ahead is
like, and when it turns." or "How today looks, from the sky you were born under."); greeting without
a time of day; behaviour when opened after the best hour; notification ask moved further down and
framed around their hour; a bridge into "What can you do" and removing planet labels from remedies;
softer "See you tomorrow at 7"; showing prices after a tap or not at all (D3).

Also agreed in the project chat on 1 Dec 2026, still waiting for the go to build:
- **Edit your own details:** in "Why this prediction for you?" show "Based on: born <date>, <time>,
  <place>. Edit". After an edit, say "Your reading has been updated". If birth time was skipped, show
  "Know your birth time? Add it for sharper hours" in the same spot. Also an edit option per person
  in the "Whose day?" sheet if that is built.
- **Unknown birth time and Moon sign certainty:** if the Moon stays in one sign all day on the birth
  date (in the birth timezone), read normally with two-hour windows. If it changes sign that day
  (about 40 to 45% of dates), ask one soft question, "Were you born closer to morning or night?". If
  still unknown, read from the more likely sign (the one the Moon held for more of the day) and say
  once that adding a birth time sharpens it. Same logic for the Moon's nakshatra. Note: this replaces
  the current "pick between two signs" screen, which is D43, so the decisions log needs updating.

Proposed, not confirmed: a "Whose day?" sheet (tap the name on home) for readings of other people,
with a DPDP consent line when adding someone; an A/B test of the two intro subheadings.

**Engineering debt:**
- No persistence: the profile is lost when the app closes.
- Fonts fetched at runtime; bundle them before release.
- Release signing not configured.
- Real notification permission and scheduling not built.
- City list is a placeholder; no historical timezone handling yet.
- `make_readings.py` still contains unused tables from earlier iterations (`ACTIONS`, `AREA_GUIDE`,
  `AREA_STRONG`, `AREA_WEAK`, `AREA_LINE`, `SPLIT_FEEL`, `TARA_PLAIN`, `TOPIC` flavour text) and
  `Reading.dayShape` / `day_shape` is no longer produced. Safe to remove in a cleanup commit.
- `signGlyph` and `bandColor` are now mostly unused.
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
