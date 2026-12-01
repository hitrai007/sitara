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
| `docs/voice-guide.md` | Content philosophy and voice rules for all copy |
| `docs/PRD.md` | Product requirements distilled from the decisions log |
| `docs/chart-contract-v1.md` | The only shape the app reads for astro data (NatalChart, DailyContext) |
| `docs/reading-contract-v0.md` | Draft shape for the written reading (headline, why, remedies) |
| `mocks/` | Chart contract v1 mocks: 5 users, 1 to 7 Dec 2026, real Swiss Ephemeris values |
| `mocks/readings/` | Reading mocks generated from the chart mocks by `tools/make_readings.py` |
| `tools/api-eval/` | Accuracy kit: 53 test charts, Swiss Ephemeris baseline, compare script |
| `tools/make_readings.py` | Templated stand-in for the rules layer plus LLM, used only to make mocks |
| `app/` | The Flutter app |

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
- **Sound is off by default** with a subtle toggle (D32).
- Birth data is personal data (DPDP Act): consent line on intro, nothing leaves the device yet (D12).

## Working in this repo

- Small, focused commits. Ask Hitesh before pushing to GitHub and before anything destructive.
- **Update `docs/HANDBOOK.md` in the same commit** as any change to behaviour, copy rules, data shapes or setup.
- Discuss copy, design and flow changes with Hitesh before coding them; he reviews on a real phone.
- When a product decision changes, update the decisions log first, then `docs/PRD.md`.
- The app currently runs fully on mocks. No backend, no network calls.

## Running the app

Flutter (Homebrew) and Android Studio are installed on Hitesh's Mac (1 Dec 2026), with an emulator
`Medium_Phone_API_37.0`. From `app/`: `flutter test`, `flutter run`. See `app/README.md`.
`flutter analyze` currently fails to start on this Mac (macOS blocks the analyzer snapshot); use
`flutter test` and `flutter build apk --debug` to catch errors.
