# Sitara: How is your day?

Context file for anyone (human or AI) working in this repo. Read it before writing code.

## What this is

Sitara is an Android-first Flutter app that tells people how their day will go, from their
birth details. Vedic astrology (sidereal, Lahiri) is the engine underneath; every word the user
reads is plain, calm, universal English. Global, premium audience. Built solo by Hitesh with AI
coding tools.

## Sources of truth (read in this order)

1. **Product decisions log** (Claude Docs, source of truth for every product decision):
   https://claude.ai/artifact/2RwUaSZw56HJjbosanY6w1
   Decided (D-numbers) are rules. Proposed (P-numbers) are suggestions only; do not build them as
   rules. Parked items: do not build, do not design out.
2. **Daily rules layer design**: https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb
   How a day is scored, the bands, windows, anti-repetition and the LLM prompt contract.
   Draft; weights are guesses.
3. **Astrology API pick**, including chart contract v1:
   https://claude.ai/artifact/NP4z3RMELBbnKvWkL3LMA8

`docs/PRD.md` is a distilled snapshot of the log for quick reading. If the PRD and the log
disagree, the log wins; fix the PRD.

## Repo map

| Path | What |
| --- | --- |
| `docs/HANDBOOK.md` | **Developer handbook: start here.** How everything is built and why |
| `docs/SCREENS.md` | The agreed name of every screen, sheet and section (use them in feedback and tickets) |
| `docs/voice-guide.md` | Content philosophy and voice rules for all copy |
| `docs/daily-note.md` | The daily note: push notifications, time picker, `notify` job, Firebase setup |
| `docs/pair-view.md` | "You and Riya" with substance, the pair card, pull to refresh (1.0.3; rubber band, pair day line and plain words in 1.0.4): what, why, the rules |
| `docs/NEXT-BUILD.md` | Changes approved for the next build during the feature freeze, with the why |
| `docs/PRD.md` | Product requirements distilled from the decisions log |
| `docs/RELEASE-1.0.md` | The 1.0.0 public release checklist (both stores): owner, status, date, console steps |
| `docs/chart-contract-v1.md` | The only shape the app reads for astro data (NatalChart, DailyContext) |
| `docs/reading-contract-v0.md` | Draft shape for the written reading (headline, why, remedies) |
| `mocks/` | Chart contract v1 mocks: 5 users, 1 to 7 Dec 2026, real Swiss Ephemeris values |
| `mocks/readings/` | Reading mocks generated from the chart mocks by `tools/make_readings.py` |
| `tools/api-eval/` | Accuracy kit: 53 test charts, Swiss Ephemeris baseline, compare script |
| `tools/make_cities.py` | Builds `app/assets/content/cities.tsv` from GeoNames |
| `tools/make_readings.py` | Templated stand-in for the rules layer plus LLM, used only to make mocks |
| `design/` | Logo sources, brand kit (`design/brand/`), every approved mockup with PNG renders, screenshots; index in `design/README.md` |
| `store/` | Google Play (`store/play/`) and App Store (`store/appstore/`) listing text, images and the reasons |
| `app/` | The Flutter app |
| `supabase/` | SQL for the Supabase project (run in the SQL Editor) and the Edge Functions |
| `engine/` | Our own chart engine, rules and AI writer (`docs/ENGINE.md`) |

## Hard rules

- **No em dashes** anywhere in product copy, docs or code strings. Use commas, full stops or "to".
- **The UI reads only the contracts** (`docs/chart-contract-v1.md`, `docs/reading-contract-v0.md`),
  never a vendor's raw response. Vendors get an adapter that fills the contract.
- **Times are shown in the city's own zone** exactly as the ISO string says. Never convert with
  the phone's zone (a traveller's phone can lag). See `app/lib/core/time_format.dart`.
- **Always label signs**: "Sun sign" or "Moon sign", never a bare "Leo". Vedic readings lead with
  the Moon sign (D27, D28).
- **Unknown birth time** is a first-class path: `lagna` null, `planets.Moon` null,
  `moon_sign_options` may hold two signs (D9, D31, D43). Every screen must handle it.
- **Copy tone**: simple, warm, positive framing of honest readings. No scary words (no "death",
  "accident", "loss", "altercation"). No medical, legal or investment advice (D18, D21).
- **"Why this" is plain and causal**; the dreamy, story-like voice is for remedies only (D39).
- **Remedies are easy and free**: a mantra, water, a colour. No gemstones (D25).
- **Design**: type is the hero. Soft, minimal colour, fluid motion. Nothing decorative (D14).
- **No sound in the app** (D32; the Settings toggle was removed in v0.9.4). The daily note plays its bowl tone.
- Birth data is personal data (DPDP Act): consent line before anything is stored. Since D83 your own
  birth details and chart live in your own Supabase row (row-level security); details you add about
  someone else stay on the phone; to show their day, the app sends their birth details without a name to
  the `person` function, which stores nothing (5 Dec 2026). The AI writer never receives a name, birth details or account id.

## Working in this repo

- Small, focused commits. Ask Hitesh before pushing to GitHub and before anything destructive.
- **Update `docs/HANDBOOK.md` in the same commit** as any change to behaviour, copy rules, data shapes or setup.
  Write docs so a new developer, or the CEO, understands what was built and why with no one explaining it (Hitesh, 4 Dec 2026).
- Discuss copy, design and flow changes with Hitesh before coding them; he reviews on a real phone.
- When a product decision changes, update the decisions log first, then `docs/PRD.md`.
- Readings come from our own engine (`engine/`, Supabase Edge Functions; `docs/ENGINE.md`); the mocks
  remain for previews and tests. Supabase holds anonymous accounts, profiles, readings and the friend
  loop's invites (`supabase/`); details a user adds about a friend are stored only on the phone (the `person` function works out their day without storing anything). Other network use: the daily note's push token (Firebase, `docs/daily-note.md`) and
  "Read more" pages on sitara.today. Fonts are bundled in `app/assets/google_fonts/` (v0.9.7); the app never fetches them. Planet and sign explainers come from `app/assets/content/glossary.json`,
  which is generated by the website project; update both together.
- Nothing anchors to mornings: people open the app at any hour.

## Running the app

Current version on the App Store: 1.0.4 (build 29, live 12 Dec 2026; Play closed track). Built on branch `claude/project-thread-ijce7r`: 1.0.5, build 30, 15 Dec 2026 (`docs/CHANGELOG.md`, `docs/NEXT-BUILD.md` 1.0.5). `supabase/0012_build_105.sql` ran on the live database 16 Dec 2026 (about 1:05pm IST, verified); `person` (v13), `events` (v8) and `notify` (v6) deployed from the branch the same day; build 30 uploaded to TestFlight 16 Dec 2026 1:14pm IST. **Build 31** (app changes only, no server change; from commit eb8462a on `claude/project-thread-bh63nt`) uploaded to TestFlight 17 Dec 2026 1:03am IST; it replaces 30. Not merged, tagged or submitted to a store. Android application id `today.sitara.app` (permanent once on
Play; matches sitara.today's assetlinks.json). Flutter (Homebrew) and Android Studio are installed on
Hitesh's Mac (1 Dec 2026), with an emulator `Medium_Phone_API_37.0`. From `app/`: `flutter test`, `flutter run --dart-define-from-file=config/supabase.json` (config is gitignored;
copy `config/supabase.example.json`). See `app/README.md`.
iOS: `app/ios/` (bundle id `today.sitara.app`, iPhone only, iOS 15, team U74B27F6Y8) builds with Xcode on the Mac; see `docs/HANDBOOK.md` section 6, "Building for iOS".
`flutter analyze` currently fails to start on this Mac (macOS blocks the analyzer snapshot); use
`flutter test` and `flutter build apk --debug` to catch errors.
