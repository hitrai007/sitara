# Sitara PRD (MVP)

Snapshot distilled from the product decisions log, last synced 2 Dec 2026 (app v0.3.0).
**Source of truth:** https://claude.ai/artifact/2RwUaSZw56HJjbosanY6w1. If this file and the log
disagree, the log wins. D-numbers are decided, P-numbers are only proposed.

## 1. Product

**Sitara: How is your day?** An Android-first app for anyone, anywhere, that tells people how
their day will go from their name, date, time and place of birth. Vedic astrology (sidereal,
Lahiri ayanamsa) is the engine; the words are plain and need no knowledge of dasha or kundli.
A morning push carries a one-line reading. The home screen holds today's full reading, why it
applies to this user, and easy things they can do about it. (D27, D46)

**Audience:** global, premium only, in every market. Positioning: soothing, protected,
comfortable. First phase goal: 100 to 500 users worldwide to see how regions respond. (D44, D45)

## 2. Goals and success bar

MVP is the free daily prediction only (D1). Thresholds fixed before launch (D5):

| Metric | Target |
| --- | --- |
| Notification opt-in | above 60% |
| D7 retention | above 25% |
| D30 retention | above 10% |
| Fake-door tap rate | set per feature (open) |

Monetisation later through event-driven, low-price purchases: muhurat, compatibility, specific
questions (D2). MVP measures interest with "coming soon" cards that ask one follow-up question and
lead to "Launching soon, notify me" (D3). **No prices anywhere for now** (Hitesh, 2 Dec 2026: a price
is friction, add it only when it brings value). The weekly remedy plan fake door is dropped (D40).

## 3. User flow

Ad ("know how your day will go") to Play Store to install (D15). No login at first open (D16).
Under the hood every install is an anonymous account, with optional Google sign-in to protect it
across phones (P4 accepted 2 Dec 2026). People open the app at any hour (a bad day, a decision,
curiosity), not only after the 7am push, so nothing is anchored to mornings.

### Onboarding (D17, D31, D41, D43)

One input per screen, with small reveals between them.

1. **Intro.** "Sitara", "How is your day?", "See how today is likely to feel, and the hour that suits you
   best.", then Begin. The consent line for birth data (D12) is on the date of birth screen since 1.0.5.
2. **Name.**
3. **Date of birth**, then a **Sun sign reveal** (Western Sun sign from the date, labelled "Sun sign").
4. **Time of birth**, with an **"I don't know"** path. Fallback ladder from the rules doc: exact
   time, a rough range (morning, afternoon, evening, night), then date only. Then a **Moon sign
   reveal**. If time is unknown and the Moon changed sign that day (about 40 to 45% of dates), ask
   "Were you born closer to morning or night?"; if they are not sure, use the likelier sign and say
   once that a birth time will make it certain (D43, updated 2 Dec 2026).
5. **Place of birth.** Bundled GeoNames city list plus IANA tz (D11). Historical offsets must be
   right (D10).
6. **Current location.** Feeds sunrise-based time windows. Kept on purpose (P3 rejected).
7. **Reveal screen** (D29, D42): about 4 to 6 seconds. Motion that clearly signals processing,
   slow to fast, then a done state (inspiration: CRED and Razorpay payment animations, calmer).
   Text from a fixed, hand-written trait bank per Sun sign, Moon sign and pair, warm or neutral
   only, never a flaw.
8. **Home** with the first reading. The notification ask ("Want your good hour each day?", a note
   at 7am) appears only once the user has read down to the remedies, at most once per session, and
   never as a cold OS prompt during onboarding (D30).

### Home screen (D22, D23, D35, D38)

One screen, one gesture.

- **Greeting with your first name** at the top ("Good evening, Hitesh", by the city's clock; D53 changed 7 Dec 2026). From 1.0.2 it notices the moment on your own Today ("Happy birthday", "Nice to meet you", "Good to see you", "Good timing", "Up late?", "Up early?", "No rush today" on a slower day) and lands before the rest of the reading (handbook 8.3). Tapping it opens **"This day is for"**: your own day, people
  you added, or "Someone else" (short form, DPDP consent line). Their reading keeps "the sky, not
  them", and once per person shows "you can have it on your own phone".
- **Headline:** a forecast of the day with the exact best hour (voice guide). The line under it says
  what to make of it.
- **Time of opening:** before the good hour, the normal reading; during it, "You're in your good hour
  now"; after it, it says when the hour was, how the rest of the day runs, and tomorrow's hour.
- **Best hour and a window to leave empty**, as plain type. Then **how the day runs** in three
  parts, and only the 2 or 3 **areas** that moved. No "read more" button; scroll reveals it.
- **"Why this prediction for you?"** expands in place. Plain, causal. Built from the top 2 or 3
  score drivers passed as fixed facts; the AI only phrases them (D24, D33, D34, D39). Shows the Sun
  sign next to the Moon sign (D28). No "dosha" on the default screen. Ends with "Based on: born
  <date>, <time>, <place>. Edit", plus "Add your birth time" if it was skipped; after an edit, "Your
  reading has been updated".
- **Remedies** expand in place under a bridge heading that continues the story ("To make the heavy
  part lighter" / "To make the most of it") and one plain line naming the cause. No planet labels;
  planet and sign names are tappable and open a short explainer with "Read more on sitara.today".
  Easy, free remedies (mantra, water, colour), each with a short explanation, in a gentle,
  story-like voice (D25). Deeper content review pending with Hitesh. Variation comes from the engine with a
  reason, never from the AI (D36, D37). Past remedies are referred to conversationally (D26).
- **Coming soon** at the bottom: "Planning something big? Find the best day for it." (fake door, D3,
  no price) and "See your day with someone you love", which opens the people sheet.
- **Friends (D62, launch feature, in the app only):** add a friend with what you know; "You and
  Riya" shows how you feel together (Moon signs, warm or neutral), both Moon signs and the part of
  today you both find easier. Their birth time unlocks the exact shared hour. "Ask Riya" opens
  WhatsApp with an editable message and a Play Store link; the friend is asked once, after
  onboarding, to share their easy hours, and both then appear as joined. Home shows "Shared hours
  today". Share today's headline as a 9:16 card. Never: contacts upload, "friend is having a bad
  day", percentages, streaks, invite-to-unlock.

## 4. Readings and tone

- Simple, motivating, positive language (D18). Predictions can be negative; framing is gentle:
  "this may happen, and that is okay" (D21).
- Notification copy matters more than the in-app analysis: specific and actionable, for example
  "Good day for money talks. Avoid decisions after 3pm" (D19).
- Main levers against repetition: brand voice and actionable time windows (D20). The rules doc adds
  angle rotation, action seeds and slower layers.
- Always label "Moon sign" or "Sun sign" (D27).
- Content philosophy: **"It's the sky, not you, and it passes"** (P27). Full rules in
  `docs/voice-guide.md`.

## 5. Look and feel (D14, D32)

Logo: **Bindu on paper** (chosen 2 Dec 2026), a serif "s" with a lavender dot on a cream tile; the
lowercase "sitara" wordmark sits small, never as a big title. Sources in `design/`.


Polished, soft, minimal colour, fluid animations and transitions. Text, its movement and the font
are the hero; nothing else. Background music off by default with a subtle sound toggle; haptics and
motion carry the soothing feel. No em dashes in any copy.

## 6. Engine and data

Pipeline: birth place to lat/long to timezone at birth to UTC to natal chart (once, stored). Each
morning: the day's transits plus current dasha, the rules layer scores the day, a small LLM writes
the notification and home text, then push.

- Calculations: astrology API first, self-hosted Swiss Ephemeris later if needed (D6, D7). Validate
  against Jagannatha Hora before choosing (D8). Proposed: DivineAPI, API only at signup plus once a
  day globally, windows computed in our code (P22, P23). Live vendor test is parked until the UI is
  built on mocks.
- The UI reads only **chart contract v1** (`docs/chart-contract-v1.md`) and the draft
  **reading contract v0** (`docs/reading-contract-v0.md`).
- Remedy history stored per user from day one (D13).
- Birth data is personal data under India's DPDP Act: consent and secure storage from day one (D12).

## 7. Planned stack (open to challenge)

| Layer | Plan |
| --- | --- |
| Mobile | Flutter (chosen by Hitesh, 30 Nov 2026) |
| Backend and DB | Supabase |
| Auth | Supabase anonymous accounts; optional Google sign-in (P4 accepted) moves to phase 2 with payments (5 Dec 2026) |
| Push | Firebase Cloud Messaging |
| Calculations | Astrology API (proposed DivineAPI), adapter to chart contract v1 |
| Prediction copy | Rules layer scores, small LLM (e.g. Gemini Flash-Lite) phrases, batch overnight |

## 8. Out of scope for MVP (parked)

iOS (until retention is proven, D4), paid features, social sharing (do not design it out), live
vendor accuracy test (must happen before public launch).

## 9. Open questions (from the log)

- Readings for someone else: "you" or their name.
- English only, or Hindi too (affects the hero font, P14).
- First 1,000 users plan.
- Fake-door tap rate targets.
- Sidereal vs tropical signs for Western users.
- Rules layer weights, numeric score vs bands only, five areas or fewer.

## 10. What the current build covers

v0.7.0 (3 Dec 2026): everything in v0.5.0 and v0.6.0 plus the friend loop (D62), the share card and
a saved profile (kept on the phone between launches). Readings, remedies and pair lines are still
driven by mocks. Supabase holds anonymous accounts and invites only; details a user adds about a
friend never leave the phone. Notifications and fake doors are still UI only. Android app id
`today.sitara.app`. Developer detail: `docs/HANDBOOK.md`.
