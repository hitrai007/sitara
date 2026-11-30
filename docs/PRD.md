# Sitara PRD (MVP)

Snapshot distilled from the product decisions log on 30 Nov 2026.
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
questions (D2). MVP measures willingness to pay with fake doors that show a price and lead to
"Launching soon, notify me" (D3, D40).

## 3. User flow

Ad ("know how your day will go") to Play Store to install (D15). No login at first open (D16).

### Onboarding (D17, D31, D41, D43)

One input per screen, with small reveals between them.

1. **Intro.** Name and promise. One quiet consent line for birth data (D12).
2. **Name.**
3. **Date of birth**, then a **Sun sign reveal** (Western Sun sign from the date, labelled "Sun sign").
4. **Time of birth**, with an **"I don't know"** path. Fallback ladder from the rules doc: exact
   time, a rough range (morning, afternoon, evening, night), then date only. Then a **Moon sign
   reveal**. If time is unknown and the Moon changed sign that day (about 44% of dates), say so and
   let the user pick between the two signs.
5. **Place of birth.** Bundled GeoNames city list plus IANA tz (D11). Historical offsets must be
   right (D10).
6. **Current location.** Feeds sunrise-based time windows. Kept on purpose (P3 rejected).
7. **Reveal screen** (D29, D42): about 4 to 6 seconds. Motion that clearly signals processing,
   slow to fast, then a done state (inspiration: CRED and Razorpay payment animations, calmer).
   Text from a fixed, hand-written trait bank per Sun sign, Moon sign and pair.
8. **Home** with the first reading. Then ask "Get this every morning at 7?" for notifications,
   never a cold OS prompt during onboarding (D30).

### Home screen (D22, D23, D35, D38)

One screen, one gesture.

- **Headline:** 1 to 2 sentences, big. The first reading is clearly personal: the user's name, one
  specific time window and one concrete action.
- **Longer reading** directly below in smaller type, revealed by scrolling. No "read more" button.
- **"Why this prediction for you?"** expands in place. Plain, causal. Built from the top 2 or 3
  score drivers passed as fixed facts; the AI only phrases them (D24, D33, D34, D39). Shows the Sun
  sign next to the Moon sign (D28). No "dosha" on the default screen.
- **"What can you do?"** expands in place. Easy, free remedies (mantra, water, colour), each with a
  short explanation, in a gentle, story-like voice (D25). Variation comes from the engine with a
  reason, never from the AI (D36, D37). Past remedies are referred to conversationally (D26).
- **Fake door** under remedies: "Get a remedy plan for this week" with a price (D40). Others:
  "Find a muhurat", "Check compatibility" (D3).

## 4. Readings and tone

- Simple, motivating, positive language (D18). Predictions can be negative; framing is gentle:
  "this may happen, and that is okay" (D21).
- Notification copy matters more than the in-app analysis: specific and actionable, for example
  "Good day for money talks. Avoid decisions after 3pm" (D19).
- Main levers against repetition: brand voice and actionable time windows (D20). The rules doc adds
  angle rotation, action seeds and slower layers.
- Always label "Moon sign" or "Sun sign" (D27).

## 5. Look and feel (D14, D32)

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
| Push | Firebase Cloud Messaging |
| Calculations | Astrology API (proposed DivineAPI), adapter to chart contract v1 |
| Prediction copy | Rules layer scores, small LLM (e.g. Gemini Flash-Lite) phrases, batch overnight |

## 8. Out of scope for MVP (parked)

iOS (until retention is proven, D4), paid features, social sharing (do not design it out), live
vendor accuracy test (must happen before public launch).

## 9. Open questions (from the log)

- Brand voice (leaning warm and calm).
- English only, or Hindi too (affects the hero font, P14).
- First 1,000 users plan.
- Fake-door tap rate targets.
- Sidereal vs tropical signs for Western users.
- Rules layer weights, numeric score vs bands only, five areas or fewer.

## 10. What the current build covers

Onboarding, reveal and home screen driven entirely by mocks. No backend, no notifications sent,
no network calls. Fake doors and the notification ask are UI only.
