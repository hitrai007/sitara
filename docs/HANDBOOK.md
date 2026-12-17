# Sitara developer handbook

Everything a new developer, product lead or CEO needs to understand, run and change Sitara without
asking anyone. It explains what was built, how, and **why**. Keep it current: **every commit that
changes behaviour, copy rules, data shapes or setup updates this file in the same commit** (project
rule, Hitesh, 4 Dec 2026).

Last updated: 17 Dec 2026 (IST): 1.0.5 (build 31) merged to `main`, tagged `v1.0.5`, live on the
App Store and in Google Play review; reading lines v2 live on the server and merged to `main` (PR 25, 17 Dec 2026, 8:40pm IST).
Covers everything built or decided up to decision D101 in the
decisions log, plus the approved items listed in `docs/NEXT-BUILD.md`. `main` now matches the live server
functions: all six can be deployed from `main`.

Companion documents (read them when you work in that area; this handbook summarises each):

| Document | What it covers |
| --- | --- |
| `docs/ENGINE.md` | The calculation engine, rules, AI writer and server, with the astrology explained from zero |
| `docs/server-api.md` | Exactly how the app talks to the server |
| `docs/daily-note.md` (daily note branch, see 12) | Push notifications end to end, with the Firebase setup steps |
| `docs/voice-guide.md` | How every sentence in the product is written |
| `docs/chart-contract-v1.md`, `docs/reading-contract-v0.md` | The only data shapes the app reads |
| `store/play/README.md`, `store/appstore/README.md` | Every store listing field and why it says what it says |
| `docs/RELEASE-1.0.md` | The 1.0.0 public release checklist: every step to launch on both stores, owner, status, date |
| `design/README.md` | Index of every logo file, brand asset, mockup and screenshot |

---

## Contents

0. [Start here: Sitara in five minutes](#0-start-here-sitara-in-five-minutes)
1. [What Sitara is](#1-what-sitara-is)
2. [Sources of truth and how decisions are made](#2-sources-of-truth-and-how-decisions-are-made)
3. [Content philosophy and voice](#3-content-philosophy-and-voice)
4. [Design system, brand and mockups](#4-design-system-brand-and-mockups)
5. [Repository layout and branches](#5-repository-layout-and-branches)
6. [Setup, build, run, test, release](#6-setup-build-run-test-release)
7. [App architecture](#7-app-architecture)
8. [Screens, one by one](#8-screens-one-by-one)
9. [Data contracts](#9-data-contracts)
10. [The reading engine](#10-the-reading-engine)
11. [Backend: Supabase, server functions, secrets](#11-backend-supabase-server-functions-secrets)
12. [The daily note (push notifications)](#12-the-daily-note-push-notifications)
13. [iPhone (iOS) and smart links](#13-iphone-ios-and-smart-links)
14. [Stores, testing, privacy and the road to 1.0.0](#14-stores-testing-privacy-and-the-road-to-100)
15. [The website, sitara.today](#15-the-website-sitaratoday)
16. [Code reference: every file and public symbol](#16-code-reference-every-file-and-public-symbol)
17. [Conventions and hard rules](#17-conventions-and-hard-rules)
18. [Known gaps, open questions and who owes what](#18-known-gaps-open-questions-and-who-owes-what)
19. [History](#19-history)
20. [Glossary](#20-glossary)

---

## 0. Start here: Sitara in five minutes

**The product.** Sitara ("star" in Hindi) is a mobile app that answers one question every day: *How
is your day?* From a person's birth date, time and place, it says how today is likely to feel and,
most usefully, **the good hour**: the stretch of the day, to the minute, that suits them best, plus
what it suits ("good for talking things through"). Underneath is Vedic astrology (a centuries-old
Indian system that uses the Moon heavily); on top, every word is plain, calm English that makes sense
in Mumbai, London or Texas. Positioning: premium, soothing, never scary.

**The habit.** One short notification a day at a time the person picks (the "daily note", 7am by
default), then a home screen with today's reading. People can also look at yesterday and tomorrow,
add someone close and see the hour they share, and ask questions (an "early access" door for now).

**Where things stand on 17 Dec 2026:**

| Area | State |
| --- | --- |
| iPhone app | **Public on the App Store** since 11 Dec 2026 (app id 6842907706; 1.0.1 first, then 1.0.4 live 12 Dec 2026, 9:34am IST). **1.0.5 (build 31) is live** since 17 Dec 2026: submitted 1:18am IST, approved and released the same morning (App Store Connect shows "Ready for Distribution"), with the new listing (14.3, 19). |
| Android app | 1.0.5 (build 31) uploaded to Google Play's **closed test** and sent for review by Hitesh on 17 Dec 2026, 1:20am IST, with the new listing. Production cannot be applied for until the 14-day, 12-tester closed test ends, about **19 Dec 2026** (14.1). The website shows "coming soon" for Android until then. |
| What 1.0.5 adds | A welcome screen that says what Sitara does (the stars gather into the bindu, then "How is your day?"); consent on the birth date screen; the daily note can come when your good hour starts; kinder words on "You and Riya"; friend fixes; times kept on one line; accounts unopened for 12 months deleted (8, 12, 19, `docs/NEXT-BUILD.md`). |
| Engine (server) | Writes a reading **when the app is opened** ("write on open", D96 to D99) with Claude Sonnet 5.5. Since 17 Dec 2026 the **reading lines v2** are live: one story per reading, every line passes the "misread test", with Fable's copy audit fixes (10.6). That code is on `main` (PR 25, merged 17 Dec 2026). |
| Daily note (push) | Live: one note a day at a time the person picks, or when their good hour starts (1.0.5); Firebase for Android, Apple push for iPhone (12). |
| Privacy | Policy updated 17 Dec 2026 (sitara-web PR 10): the note's timing and the 12-month deletion rule (14.2). |
| Launch | Launch posts went out on 12 Dec 2026, about 2:27pm IST. sitara.today's install buttons point to the App Store. |
| Website | https://sitara.today is live: privacy policy, /delete page, App Store links, smart install and invite links (15). |
| Next build | The queue after 1.0.5 lives in `docs/NEXT-BUILD.md`. |
| Markets | Every country except China mainland, **EU included from day 1** (Hitesh, 5 Dec 2026), on both stores (14.3). |
| Money | Free for launch. Two one-off purchases are designed and priced for Phase 2 (D63 to D79). |

**Who.** Built solo by Hitesh Rai Rajwania (founder; legal name used on the stores) with AI coding
tools, working in parallel "threads" (one per area). Hitesh and Claude are the testers; Richa's iPhone
is the iPhone test device. Hitesh decides; nothing is a rule until it is in the decisions log as a
D-number.

**Accounts and services** (all owned by the project Google account `sitaratoday@gmail.com`):

| Service | What for | Notes |
| --- | --- | --- |
| GitHub `hitrai007/sitara` | App, engine, server SQL, docs, store copy | Private. `hitrai007/sitara-web` holds the website |
| Supabase project `kjnpvzagetqrtottsiql` (Mumbai) | Anonymous accounts, database, server functions, scheduled jobs | Free tier while building, Pro ($25 a month) at launch |
| Anthropic Console | API key for the AI writer (Claude Sonnet 5.5) | Production key lives only in Supabase secrets |
| Resend | Alert emails to hello@sitara.today | Free tier |
| Google Play Console | Android app `today.sitara.app`, developer name "Sitara Today" | Personal account, $25 paid |
| Apple Developer (Individual) | iPhone app, Team ID `U74B27F6Y8` | $99 a year paid |
| Firebase | Push notifications (FCM, and APNs for iPhone) | Project "Sitara", set up 5 Dec 2026 with the Apple push key for both environments (12) |
| Cloudflare | DNS for sitara.today, website hosting (Pages), email forwarding | Domain registered at GoDaddy |
| Meta | Future ads | Not used yet |

Email: hello@, privacy@ and grievance@sitara.today forward to the project Gmail.

**Read next:** section 1 for the product, 3 for the voice (it decides most arguments), 10 for how a
reading is made, 14 for how the app reaches users, 18 for what is still open.

## 1. What Sitara is

**Sitara: How is your day?** A Flutter app for Android and iPhone that tells a person how their day
will go, from their name, date, time and place of birth. The name was chosen on 30 Nov 2026 (D46)
after "Tara" turned out to clash with a registered astrology trademark in the US and UK; "How is your
day?" is the tagline and the ad hook.

- **Engine:** Vedic astrology (sidereal zodiac, Lahiri ayanamsa, whole-sign houses, Vimshottari
  dasha; all defined in 20). The user never needs to know any of that. We compute everything
  ourselves on a free astronomy library (D61), no paid astrology API.
- **Surface:** plain, warm, universal English. Readable in Mumbai, London or Texas (D27). Astrology
  words appear only as tappable explainers and in "Why this reading?".
- **Audience:** global, premium only, adults 18 and over (D44, D45). First phase: 100 to 500 users
  to see how regions respond. Proposed first markets: India metros, UK, then US (P19, not decided).
  Hitesh expects most early users to be on iPhone, which is one reason iOS ships in parallel (D70).
- **Business:** free at launch (D1). Phase 2, after the first release (D79): two one-off purchases,
  "Planning something big?" (find the best day for a move, launch, signing; ₹499 / $7.99 / £6.99)
  and "How you two really are together" (a deeper read on a pair; ₹299 / $4.99 / £4.99). The daily
  reading, yesterday, tomorrow, one added person and the shared hour stay free forever (D63). A
  subscription ("Sitara Plus") comes only once repeat buyers exist (D66). Payments will be built
  in-house, no RevenueCat (D74). Designs: 14.5.
- **Success bar** set before launch (D5): notification opt-in above 60%, D7 retention above 25%,
  D30 above 10%. "D7 retention" means the share of people who open the app again 7 days after
  installing.
- **Governing principles** (bind every decision): **G1** value before friction: add a step, prompt,
  login or data ask only where it creates real value for the user and for Sitara; no dark patterns,
  never force anything. **G2** login only when it is worth it to both sides.
- **Built by** Hitesh (founder) with AI coding tools.

When people open it: the daily note is the habit (D30, D88), but people also open it on a bad day,
before a decision, or out of curiosity, at any hour. **Sitara is not a morning app.** Do not anchor
copy or behaviour to mornings; the note's time is the person's choice.

**Where the name, look and voice came from, in one line each:** the name from a trademark check
(D46); the Bindu logo, a serif "s" with a lavender dot, from four explored concepts (D55, 4.4); the
voice from Hitesh's years at Astrotalk, where hope kept people and blame drove them away (3).

## 2. Sources of truth and how decisions are made

**Documents** (the claude.ai links are private to Hitesh's account; ask him to share any you cannot
open). Mockup pages also have a copy in `design/mockups/` with a rendered PNG, so the repo alone is
enough to see them.

| Source | What it holds | Where |
| --- | --- | --- |
| **Product decisions log** | Every product decision. D-numbers are decided (rules). P-numbers are proposals (not rules). Parked items: do not build, do not design out. Has a change history at the bottom | https://claude.ai/artifact/2RwUaSZw56HJjbosanY6w1 |
| `docs/PRD.md` | Short snapshot of the log. If it disagrees with the log, the log wins | repo |
| `docs/CHANGELOG.md` | What changed in each app version, in user terms | repo |
| `docs/voice-guide.md` | The voice and the writer's prompt rules | repo |
| `docs/chart-contract-v1.md`, `docs/reading-contract-v0.md` | The only data shapes the app reads | repo |
| `docs/ENGINE.md`, `docs/server-api.md` | Engine and server (branch `engine-v1`) | repo |
| `CLAUDE.md` | Rules for AI agents working in the repo | repo |
| Daily rules layer design (30 Nov) | First design of how a day is scored. Superseded in detail by the built rules (`docs/ENGINE.md` 11), still useful for the reasoning | https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb |
| Astrology API pick (30 Nov) | Vendor comparison and the accuracy kit. Its conclusion was overturned by D61 (own engine); chart contract v1 came from here | https://claude.ai/artifact/NP4z3RMELBbnKvWkL3LMA8 |
| Daily engine plan (2 Dec) | Why and how we built our own engine | https://claude.ai/artifact/HaC6XWy2AeoHgM3zSozwsy |
| Engine step 5: server plan (4 Dec) | Storage options compared; why D83 stores charts on the server | https://claude.ai/artifact/X5YkGZkjfHSt8nZnH7LMyG |
| Good hour lines (4 Dec) | The "what the hour suits" lines Hitesh reviewed (D81) | https://claude.ai/artifact/RQGvkAg5g3q5JQWQtV5hxu |
| Reading template lines, round 2 (4 Dec) | Template copy after Grok's review | https://claude.ai/artifact/ETvgDv7FnzeN76uMRuNZ2w |
| Writer blind tests (4 Dec) | Haiku vs Sonnet, judged blind (D82). Results also in the project files `engine/blindtest/RESULTS.md` | https://claude.ai/artifact/NRw7EnCNh5eNHtuieDxxm8 , https://claude.ai/artifact/Fs3CNUDnY6bcj27KSRhUBN |
| Jagannatha Hora 8-chart check | Planned cross-check against desktop astrology software; skipped (no Windows PC), engine checked against Swiss Ephemeris instead | https://claude.ai/artifact/8W3P5zkSHmyiq7mttjyT3Y |
| Sitara on iPhone: launch plan (3 Dec) | iOS plan, App Store risks (4.3(b)), first-party invite matching | https://claude.ai/artifact/HBVtnmxZAAyBKMoLR9hLpd |
| Pricing and payments plan v1 (3 Dec) | Monetisation reasoning, costs, in-house payments | https://claude.ai/artifact/9EyAWqmNQRrieh7ftdV4mT |
| sitara.today website plan (1 Dec) | Website structure and SEO plan | https://claude.ai/artifact/PUNe1HacVZajeo9VRN1EE1 |
| Friend angle on sitara.today (3 Dec) | Proposed website section for the friend loop (queued, not built) | https://claude.ai/artifact/GEnBYoR2dp5Pqya8TDUvxo |
| Mockups (all approved unless noted) | Reading redesign, home declutter, storage consent, daily note, note tones, paid flows, logo concepts, Bindu refinements | 4.5 (links and images) |

**Rules of the road**

- Only Hitesh moves a decision into Decided. If you disagree with a D-number, raise it; do not code
  around it. When referring to a decision by number, always add a few words saying what it is.
- When a decision changes: update the decisions log first, then `docs/PRD.md`, then this handbook.
- Discuss before changing copy, design or flows. Make a mockup for UI changes first; Hitesh reviews
  on a real phone and gives a go. No code changes without his final go.
- Ask Hitesh before pushing to GitHub, merging, and before anything destructive. Work on the
  Mac runs through a Remote Control session and needs his exact words (for example "push").
- Hitesh often gets a second opinion from Grok (xAI's model). When a Grok review comes back, reconcile
  it point by point rather than adopting it wholesale.

### 2.1 Every decision so far, one line each (as of D101, 5 Dec 2026)

This is an index so a newcomer knows what exists. The log has the reasoning and alternatives; when the
two differ, the log wins.

**Principles:** G1 value before friction, no dark patterns. G2 login only when worth it to both sides.

**Scope and business (30 Nov):** D1 MVP is the free daily reading. D2 monetise later through
event-driven, high-intent purchases. D3 fake-door buttons to measure interest, no price shown (two of
them became real purchases, D64 and D65). D4 Android first (changed by D70: iOS in parallel, may
release first). D5 success thresholds (opt-in 60%, D7 25%, D30 10%).

**Calculations and data (30 Nov):** D6 start with an API (superseded by D61). D7 Swiss Ephemeris
licence rule (moot after D61). D8 validate accuracy against a trusted reference. D9 support unknown
birth times. D10 correct historical time zones. D11 bundled GeoNames city list plus IANA time zones.
D12 birth data is personal data under India's DPDP Act (changed by D83). D13 store remedy history
from day one.

**Experience (30 Nov):** D14 soft, minimal, type-led design. D15 ads to Play listing to download.
D16 no login at first open. D17 one question per onboarding screen. D18 simple, positive language.
D19 notification copy must be specific. D20 voice plus time windows fight repetition. D21 honest
but gentle framing, no scary words. D22 headline plus deeper reading below. D23 "Why this" and "What
can you do" at the bottom. D24 "Why this" explains the logic simply. D25 easy, free remedies only, no
gemstones. D26 remedies may repeat and are referred back to. D27 global audience, always label signs.
D28 show the Western Sun sign next to the Vedic Moon sign. D29 a reveal screen while the first
reading loads.

**Accepted proposals (30 Nov):** D30 notification ask after the first reading, 7am default. D31 "I
don't know" birth time path. D32 sound off by default. D33 no "dosha" in "Why this". D34 "Why this"
comes from the real scoring. D35 scroll, no "read more". D36 remedy variation comes from the engine.
D37 remedy bank per planet. D38 first reading is clearly personal. D39 plain "Why this", dreamy
remedies. D40 remedy-plan fake door. D41 small reveals between onboarding screens. D42 hand-written
trait lines, 4 to 6 second reveal. D43 "closer to morning or night?" for ambiguous Moon signs.

**Audience and name:** D44 global launch, 100 to 500 users first. D45 premium only. D46 the name
Sitara.

**1 Dec:** D47 invisible anonymous account, consent as one quiet line. D48 tappable planet
explainers plus pages on sitara.today. D49 "This day is for" sheet with other people. D50 "Get
Sitara" link once per added person. D51 Google sign-in only in Settings and after a second person.
D52 intro subheading. D53 no time-of-day greeting (changed 7 Dec 2026: the name row greets by the city's clock, 8.3). D54 reading changes before, during and after the
good hour.

**2 Dec:** D55 Bindu logo on a paper tile. D56 intro leads with "How is your day?". D57 Edit per
person. D58 someone else's reading uses their name. D59 daily reading redesign. D60 motion theme
(slow drift where there is no reading, stillness on readings). D61 own engine, no astrology API.

**3 Dec:** D62 friend loop as a launch feature, in the app only. D63 free forever list. D64
"Planning something big?". D65 "How you two really are together". D66 Sitara Plus later. D67 home
declutter. D68 Yesterday and Tomorrow viewable. D69 Ask Sitara early-access door. D70 iOS in
parallel. D71 intro dots gather into the Bindu. D72 "The day" label. D73 "Add someone close". D74
payments in-house. D75 one free date change per plan. D76 pair read details. D77 paid flows mockup
approved. D78 prices. D79 paid integration in Phase 2.

**4 Dec:** D80 slower days about 1 in 7. D81 99 good-hour lines, no repeat within 7 days, quieter
Night part. D82 writer model Claude Sonnet 5.5. D83 birth details and charts stored on the server
in each person's own row. D84 the engine writes yesterday on a new user's first day. D85 day-part
labels match what is inside each part. D86 one "Even all day" line when all parts match. D87
stuck-stretch copy "Better to hold fresh starts and big decisions until after." D88 daily note via
FCM and APNs with a time picker. D89 custom "bowl" notification tone, no vibration. D90 reveal keeps
both the Western Sun and the Vedic Moon chips. D91 EU included from day 1 on both stores. D92 no EU
or UK GDPR representative at launch (appoint at about 100 EU or UK users or the first sale). D93
Google sign-in moves to Phase 2. D94 Ask Sitara badge reads "Coming soon". D95 social links in the
website footer only. D96 write on open, never rewrite (a reading is written once and never changes,
except after a birth-details or city edit). D97 the 6pm batch writes tomorrow only for people who
opened in the last 3 days, or 7 with the daily note on. D98 "Still ..." for a repeated day-part
label. D99 the writer's system prompt is cached. D100 real days for people added by hand: their
birth details (no name) go to the `person` function, which works out their day and the shared hour
and stores nothing (changes D62's "stays on the phone" to "used to work out their day, never stored"). D101 "One small thing" replaces the remedies (90 items,
14-day no-repeat, mantras only in India after 14 days and at most once in 10, daylight items swap after sunset).

**Still proposals, not rules:** P14 a hero font with Devanagari if Hindi comes; P18 geo-split ad
sets; P19 markets India metros plus UK first; P20 target high-end Android; P21 store title (done)
and early trademark filing; P24 historical time zone overrides (built in the engine anyway); P25
match reference conventions; P27 "It's the sky, not you, and it passes" (followed everywhere, still
formally proposed).

**Parked (do not build, do not design out):** social sharing of remedies; "Ask about" taps on the
reading; "Anything on tomorrow?" evening question; the trust mirror (5.4 of the declutter mockup).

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
- **Daily note (push):** same hour, written the same way. Leads with a real use of the hour, or else
  the forecast. If the note arrives during or after the good hour, it uses the reading's "during" or
  "after" line instead, so it never points at a time already gone (12.3).
- At most two times on the main screen: the best hour, and a window to leave empty when real.
- **Say what an hour suits, never what will happen.** "A good hour for talking things through", not
  "a conversation will go well". Anything unplanned carries an "if" ("If guests come by, ..."). Every
  section agrees with the headline.
- **Lead with the good hour** in every surface that sells the app (store listings, website, ads),
  then the shared hour with someone close. Astrology jargon stays out of anything visible up front.

**Wording fixed by decisions** (use these exact words):

| Thing | Words | Decision |
| --- | --- | --- |
| The best stretch of the day | "good hour" everywhere (app, engine, notes, friend loop). Never "easy hour" or "kinder hour" | v0.8.0, 4 Dec |
| The line under the headline, as a Why tag | "The day" | D72 |
| Add a person | "Add someone close" / "Partner, family or a friend" | D73 |
| A rough stretch inside a part of the day | Card copy: "Better to hold fresh starts and big decisions until after." (replaced "No fresh starts. No big decisions.", which read as a ban on the whole day) | D87 |
| A part holding that stretch, otherwise even | "A slow patch" | D85 |
| All three parts the same feel | One line, "Even all day", instead of three repeats | D86 |
| A Night part | Shown only when the Moon changes sign overnight, worded "A turning point" | D81 |
| Ask Sitara pill | "Early access", not "Beta" (beta suggests broken; early access suggests you got in first) | D69 |

**Never:** orders in the headline; invented life details ("the call you've been putting off");
personality words (sharp, confident, lucky); predicting other people; talking to a type ("Scorpio
Moons"); astrology terms on the main screen (signs other than in onboarding and Why this, houses,
star names, planets, periods); medical, legal or money instructions; em dashes; scary words (death,
accident, loss, altercation); guilt, streaks or score-keeping about yesterday.

**Signs:** always labelled "Sun sign" or "Moon sign" (D27, D28). Vedic readings lead with the Moon
sign. The Sun sign shown is the **Western (tropical)** one, from the date of birth alone, on purpose:
it is the sign people already know, and seeing it confirmed is a trust signal that the app knows
something about them (D90, 4 Dec 2026). The Vedic (sidereal) Sun usually falls one sign earlier
(for example Pisces in Western terms, Aquarius in Vedic terms for 7 March); we never show the Vedic
Sun, and nothing in a reading depends on the Western sign. An engine review suggested dropping or
relabelling the chip because a Vedic-literate user may find the mix odd; Hitesh chose to keep it.

**One small thing** (replaced "remedies" on 5 Dec 2026, D101; the word "remedy" is not used): one
easy, free action a day tied to a planet in today's sky, under "One small thing" with "Suits today's
<Planet>" (planet tappable). 90 items, 10 per planet (`engine/src/content.ts`). Never repeats within
14 days; mantras only for people in India, never in their first 14 days, at most once in 10 days;
daylight-only items swap for an after-dark one after sunset. Safety rule: nothing involving
unfamiliar places, strangers, physical strain, or food or health claims; wording must be "dumb
proof" (one obvious action, no idioms, nothing that fails at night). On 9 Dec 2026 the whole bank and
the good-hour lines were reviewed against these rules after Hitesh could not act on "Name how you feel
right now in one word."; 47 lines changed, ids kept, server only. Every change and why:
`docs/review/small-things-2026-12-09.md`. Details: `docs/ENGINE.md` section 11, rule 12.

## 4. Design system, brand and mockups

### 4.1 Principles, colour and type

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
- **Fonts are bundled in the app since v0.9.7** (`app/assets/google_fonts/`: Fraunces and Inter, each
  in Light, Regular, Medium and SemiBold, the exact files `google_fonts` would download, with their
  SIL Open Font Licence texts). `main.dart` sets `GoogleFonts.config.allowRuntimeFetching = false`,
  so the app never calls Google for fonts and the right font is there from the first frame, offline
  too. **Why:** before this, the first open drew each screen in a fallback font, then re-laid it out
  when Fraunces and Inter arrived from the network. Hitesh saw that as a stutter on the name and date
  screens (Galaxy S24 Ultra, v0.9.6). Bundling removed the font swap, but the stutter stayed: its main
  cause was the keyboard moving during screen fades, fixed in 1.0.2 (4.2). The licences show under Settings, About Sitara, Licences. To add
  a weight, drop the file named `Family-Variant.ttf` into that folder (the package finds it by name).
  If Hindi comes, pick a hero face with Devanagari (P14).

### 4.2 Motion

**Motion theme** (approved 2 Dec 2026, D60, D71): slow motion where there is no reading, stillness where
there is. `Starfield` dots drift a few pixels per second on independent slow paths (45 to 110 second
periods since v0.6.0, about 40% quicker than v0.5.0), as if through a thick liquid, on
onboarding. **The intro** (next build, approved by Hitesh 3 Dec 2026, after Richa read the old drift
as dirt on the screen) uses `IntroStars` instead: 16 soft dots with a faint glow, only above the
headline, twinkle in at staggered times from the first fraction of a second (1.3 s), then glide on a gentle curve
to one point on the left (1.7 s), each leaving at its own moment but all arriving together. **The stars
make the Bindu**: they stay lit all the way in, nothing shows at that point before they meet, and the
Bindu grows as each star joins it. Then it breathes on a 4.5 s cycle. (Until 16 Dec 2026 the stars faded
out on the way while the Bindu was already fading in; Hitesh saw that it broke the story.) **The words
arrive one at a time, after the Bindu** (build 31, Hitesh 17 Dec 2026). Times are from when the screen opens:

| When | What arrives | Look |
| --- | --- | --- |
| 0 s | The wordmark and the stars, nothing else | |
| 2.9 s | "How is your day?", the headline, as the Bindu forms (`IntroStars.meetAt`) | Fraunces, 8.4% of the screen's width (about 33), ink |
| 4.1 s | "See how today is likely to feel," | Fraunces, 5.1% of the width (about 20), line height 1.4, soft ink |
| 4.85 s | "and the hour that suits you best." | the same |
| 5.85 s | Begin | in place by about 7 s |

Each fades in and rises by 2.5% of the width over 1.1 s (`Cubic(.2, .7, .2, 1)`), and all run on one clock
(`_clock` in `intro_step.dart`), so an invite whose words load late does not start the wait again. Sizes stop
growing at a width of 480. Why: in the first build 31 the question was a small line over a four-line
promise in headline size, and everything came together at 2.7 s. On his phone Hitesh saw "this whole block of text
coming at once". Now the question leads, the promise is its quieter answer, and each has a moment alone.
There is no word-by-word reveal (parked, `docs/NEXT-BUILD.md` 1.0.5 item 9). **The two invite versions keep their own
words but use the same look and times**: the small "from Riya" line comes with the headline, the explanation at
4.1 s, "Riya won't see your birth time" at 4.85 s. **A tap anywhere skips to the end**: the stars hurry and the
rest follows in the same order within half a second; Begin cannot be pressed while it is unseen. With Reduce Motion or
a screen reader on, the finished screen shows at once. The text is left-aligned under the Bindu, and the group is
centred about 40% down the screen, because lower down the space the stars left behind looked empty. Build 30 had
centred the words and showed them before the Bindu. The stars took 2.6 s and 2.4 s before; they are shorter because the words wait, and
Hitesh asked for both to be a bit quicker (16 Dec 2026). With "remove animations" on, only the still Bindu shows. On the Sun and Moon sign reveals the dots form that sign's constellation (`Constellation`,
simplified real star patterns in `widgets/constellation.dart`), centred in the open space directly
above the sign word: they drift in, settle, link up, hold a beat, then soften. The text stays clean. Loading uses `ConvergingDots`. Home
has the `DayArc` with the Bindu dot at now and no drifting dots at all (removed 4 Dec 2026: on
Hitesh's phone they drifted over the headline, which breaks D60); the reading itself never moves. Guardrails: honours Android's Remove animations and
iPhone's Reduce Motion (`lessMotion(context)` in `core/theme.dart`; Flutter reports the two separately,
and before 1.0.0 the app only checked the Android one, so iPhones were ignored), tickers stop when the app is not drawing, no new text animation.

**Transitions** (`SitaraMotion`): `quick` 280ms, `calm` 520ms, `slow` 900ms, curve `easeOutCubic`; for
coming back to Today (8.3) `arrive` 400ms, `glide` 500ms and `reduced` 150ms.
Every route change uses `calmRoute()` (crossfade with 2% rise). Text enters with `FadeRise`
(staggered fade and small rise; with Reduce Motion one 150ms fade, no rise, no stagger). Haptics: light impact on primary buttons, selection clicks on
pickers and chips, medium impact on reveals.

**The keyboard never moves while a screen is fading** (1.0.2, 9 Dec 2026). On Android the page resizes
on every frame of the keyboard sliding up or down (`adjustResize`, `resizeToAvoidBottomInset`). That is
cheap on its own, but during a screen change the onboarding cross-fade (520ms) draws two whole screens at
once, and the two together dropped frames on Hitesh's Galaxy S24 Ultra (120Hz, so about 8ms a frame).
He saw it as a stutter "when the keyboard moves" on the name and birth date screens, from v0.9.6 to
1.0.1, while city search (same keyboard, same page, but nothing else animating) was always smooth. So:
a screen that wants the keyboard asks for it only after it has arrived (the name screen focuses its
field 600ms in instead of `autofocus`), and a screen that is leaving closes the keyboard and waits until
it is fully down (at most 1 s) before the next screen fades in. Read the keyboard's height with
`View.of(context).viewInsets`, never `MediaQuery.viewInsetsOf` inside a Scaffold: a Scaffold that resizes
for the keyboard hides the keyboard from its body's MediaQuery (always 0), which is why v0.9.7's
"wait for the keyboard" never waited. Any new screen with a text field follows the same rule.

**Wrap anything costly to draw that rises in with `FadeRise` in a `RepaintBoundary`** (1.0.2, 10 Dec
2026). The rise moves its child by repainting it on every frame. Text is cheap; the date and time wheels
(three 3D cylinders with a magnified middle row) are not, and redrawing them every frame of the ~1 s rise
dropped frames on the S24 Ultra once the keyboard stutter was gone. `_wheelTheme` in `birth_steps.dart`
now wraps both pickers, so the rise moves a picture drawn once. `test/onboarding_wheels_test.dart` fails
if the wheels lose that boundary or are redrawn during the rise.

### 4.3 Logo in the app, layout, sound

**Logo and wordmark** (chosen 2 Dec 2026): **Bindu on paper**, a serif "s" in ink with a lavender
dot above it on a cream tile. Sources, usage table and the explored concepts are in `design/`
(`design/README.md`, mockups in `design/mockups/`). In the app: launcher icon (adaptive, with a
themed monochrome layer), notification icon `ic_stat_sitara`, and the lowercase "sitara" wordmark
image (`assets/brand/wordmark.png`) small at the top of the intro and faded in the home footer. The
brand never appears as a big title, so nothing reads like the user's name.

**Layout:** 28px side padding. Generous vertical space; uneven spacing is deliberate (big gap after
the headline block, tighter inside pairs). Avoid stacks of rounded cards on home. Every screen must
survive small phones and large system text: the Sun and Moon sign screens keep the button fixed
and scroll only the sign (v0.9.0, after the text ran about 30 points off an iPhone 17 screen).

**Sound** (D32, D89): no sound inside the app. The Settings switch was removed in v0.9.4 because no
audio was ever wired and none is planned soon (Hitesh, 5 Dec 2026). The daily note is different: it plays Sitara's own ~1 second "bowl" tone with no
vibration, because a silent note mostly goes unseen and the phone's default ping is jarring (12).

### 4.4 Brand kit (`design/brand/`)

Made 3 Dec 2026 from the decided logo files, so every platform shows the same mark. Full table of
files and where each goes: `design/brand/README.md`. Preview of everything:

![Brand kit contact sheet](../design/brand/contact-sheet.png)

| Token | Hex | Note |
| --- | --- | --- |
| Paper | `#F6F2EC` | Background of the app, icons and covers |
| Ink | `#1F1B2E` (logo), `#1F1D2B` (app text) | The two inks differ very slightly; both are fine |
| Lavender | `#6F5FA8` | The Bindu dot and the i-dot in the wordmark |
| Dusk | `#7B6FAE` | The app's accent, only on exact times of day |
| Rule | `#E3DCD1` | Thin lines on covers |
| Dark mode ink / dot | `#EFEBF5` / `#AB9CE0` | For the wordmark on dark backgrounds |

- **Wordmark:** lowercase "sitara", Fraunces 500 with the SOFT axis at 100, lavender dot on the i
  (outlined in the SVG, so no font is needed to use it).
- **Folders:** `01-logo` (icons at 512, 1024, 2048; transparent mark; light and dark wordmarks;
  SVG sources), `02-profile-pictures` (Instagram, Facebook, LinkedIn, X, YouTube, WhatsApp Business,
  generic), `03-covers` (LinkedIn, Facebook, X, YouTube banners, with safe areas checked in
  `_previews/`), `04-dev-and-store` (Play icon, feature graphic and developer page, App Store icon,
  Google OAuth consent logo, Supabase, Meta, GitHub avatars).
- All non-transparent PNGs have no alpha channel, because stores reject transparent icons.
- Rebuild: `node design/brand/_source-generate.js <out-folder>` (Playwright).
- The logo itself (D55): serif "s" in ink with a lavender dot above it, the *bindu* (a point of
  light, and the dot that makes "s" read as "si"), on a cream paper tile. Chosen 2 Dec 2026 over a
  dark ink tile, which read like the app Co-Star. A sturdier small "s" is used at 32px and below and
  in the status bar. Runner-up concept: "Turning day" (a dot on a day arc), whose motion became the
  home screen's day arc (D60).
- **Notification icon** (`ic_stat_sitara`): the small "s" **with** the dot, white on transparent (Android
  requires that). Reconfirmed by Hitesh on 5 Dec 2026: the daily note mockup drew a plain dot only as
  a stand-in, and the lone dot was rejected because at 24px it reads as a generic "unread" dot.
- **Asset pack and tracker** (5 Dec 2026): `/mnt/project-files/assets/Sitara-Brand-and-Store-Assets.zip`
  (in the shared project files, not the repo) gathers the brand kit, logo SVGs, app and notification
  icons, the bowl tone, every Play and App Store image, the mockups and an archive of unused options,
  with `Sitara-Asset-and-Listing-Tracker.xlsx`: every listing field word for word, keywords, store
  settings, a register of every file with its status, and a change log. On any listing or asset
  change: log a row, update the tracker and the repo (`store/`, `design/`), and rebuild the zip.

### 4.5 Mockups (every approved design, viewable from the repo)

Each mockup is an HTML page in `design/mockups/` (open in a browser; it loads Google Fonts) with a
full-page render in `design/mockups/png/`. The claude.ai link is the live original. Mockups show
sample data written by hand, not engine output.

| Mockup | What it decided | Live link |
| --- | --- | --- |
| `logo-concepts.html` | Four logo directions (Arc, Bindu, Moon, Window); Bindu chosen (D55) | https://claude.ai/artifact/F1ZBngjDfTJCU7f96Th9UF |
| `bindu-refinements.html` | Paper tile, small sizes, wordmark | https://claude.ai/artifact/EA2EwStTVbWXuzf4pdbPE1 |
| `daily-reading-redesign.html` | The home reading before, during and after the good hour (D54, D59) | https://claude.ai/artifact/WvYJgVphWDRbEMZLZy3wvs |
| `home-declutter.html` | Yesterday · Today · Tomorrow pill, Ask Sitara placement, yesterday check-in, "Add someone close" (D67 to D73) | https://claude.ai/artifact/5t2hvpe8oYsh2MaaXSbdpn |
| `data-consent-and-delete.html` | Consent line on the intro and the Delete my data sheet (D83) | https://claude.ai/artifact/GFGK26k3ghZdifxYs93jhF |
| `daily-note.html` | The notification ask, time sheet, Settings states and the note itself (D88) | https://claude.ai/artifact/X1LmauiwV7cXxruEDZEJya |
| `daily-note-explainer.html` | "Your daily note" sheet with a sample note, the home card sample, the Settings lines (approved 5 Dec 2026, built in v0.9.5) | https://claude.ai/artifact/MCYqC9WsLSPjRBvjjFYAii |
| `good-wish-and-invite.html` | The good wish (weekly card in Jupiter's hour, writing sheet, sent card), the one people space after your reading, the share menu, both invite messages with their link preview cards, the joining friend's screens (approved 6 Dec 2026, built in v0.9.5, 8.4 and 8.6) | https://claude.ai/artifact/6EQYJjaEtfErMTNUYSin4p |
| Error plan (a document, not a mockup) | What the user sees and what we log when something fails: offline, slow, AI credits out, server down, old app; Hitesh's five decisions (11.7) | https://claude.ai/artifact/VTrcW3fVdovEnij5DRpB7a |
| Note tones (audio page, not copied) | Three synthesised tones; Hitesh picked "bowl" (D89). Files in `design/sounds/` on the daily note branch | https://claude.ai/artifact/3Q4bJQCMvYwCM2uzsqBS4M |
| `paid-flows.html` | Both Phase 2 purchases step by step (D64 to D77) | https://claude.ai/artifact/FuJYbhy92Z1qZc3HBK4ttE |

**The daily reading, three times of day** (the core screen, D54 and D59):

![Daily reading redesign: before, during and after the good hour](../design/mockups/png/daily-reading-redesign.png)

**Home declutter** (current home layout, D67):

![Home declutter mockup](../design/mockups/png/home-declutter.png)

**Consent and Delete my data** (D83):

![Storage consent and delete mockup](../design/mockups/png/data-consent-and-delete.png)

**Daily note** (D88):

![Daily note mockup](../design/mockups/png/daily-note.png)

**Daily note explained** (sheet, home card, Settings lines):

![Daily note explainer mockup](../design/mockups/png/daily-note-explainer.png)

**Good wish, people space and invites** (v0.9.5):

![Good wish and invite mockup](../design/mockups/png/good-wish-and-invite.png)

**Paid flows** (Phase 2, D64 to D77):

![Paid flows mockup](../design/mockups/png/paid-flows.png)

**Logo concepts and refinements** (D55): `design/mockups/png/logo-concepts.png`,
`design/mockups/png/bindu-refinements.png`.

### 4.6 Screenshots from real builds (`design/screenshots/`)

Phone screenshots taken during development, kept so anyone can see how the app evolved. Names start
with the build: `sitara-*` (v0.1 to v0.2: first home, voice tests, coming soon), `v3-*` (after the
hour, morning or night question, remedies, someone else's day, Why with Edit), `v4-*` (intro,
Get Sitara, Richa's day, people sheet), `v5-*` (the redesign at morning, afternoon, evening),
`v6-*` (constellation reveal, day arc sheet, Settings). The store screenshots in `store/play/` and
`store/appstore/` show v0.8.0 (14.1, 14.3).

## 5. Repository layout and branches

Two repositories: **`hitrai007/sitara`** (this one: app, engine, server, docs, store copy, design)
and **`hitrai007/sitara-web`** (the website, section 15). On Hitesh's Mac the app repo is at
`~/Projects/sitara`, with extra git worktrees `~/Projects/sitara-engine` (engine deploys) and
`~/Projects/sitara-ios` (iOS work).

```
sitara/
  CLAUDE.md                 rules for AI agents (read first if you are one)
  README.md                 short entry point
  docs/
    HANDBOOK.md             this file
    ENGINE.md               engine, rules, writer, server (engine-v1)
    server-api.md           how the app calls the server (engine-v1)
    daily-note.md           push notifications (daily note branch)
    PRD.md                  product snapshot
    CHANGELOG.md            user-facing changes per version
    voice-guide.md          voice, philosophy, writer prompt rules
    chart-contract-v1.md    NatalChart and DailyContext shapes
    reading-contract-v0.md  Reading shape (what home shows)
    review/                 prompts used for external second opinions (Grok)
  design/                   everything visual, indexed in design/README.md
    logo/                   decided Bindu SVGs (app icons are generated from these)
    brand/                  brand kit: icons, profile pictures, covers, store and dev assets (4.4)
    mockups/                approved mockups as HTML, renders in mockups/png/ (4.5)
    screenshots/            phone screenshots from builds v0.1 to v0.6 (4.6)
    sounds/                 notification tones (daily note branch)
  store/
    play/                   Google Play listing (14.1)
    appstore/               App Store listing (14.3)
  engine/                   the calculation engine, rules and AI writer, TypeScript (engine-v1, 10.3)
  supabase/                 SQL migrations and Edge Functions (11)
  mocks/                    chart contract v1 mocks, 5 users x 7 days (1 to 7 Dec 2026)
    readings/               reading mocks (preview data for people added by hand)
  tools/
    make_readings.py        old mock reading generator (superseded by engine/scripts/make_readings.ts)
    make_cities.py          builds app/assets/content/cities.tsv from GeoNames
    api-eval/               accuracy kit (Swiss Ephemeris baseline, 53 charts)
    store-screens/          retakes store screenshots from a web build of the app (steps: store/play/README.md)
  app/                      the Flutter app
    pubspec.yaml            version (0.9.0+10)
    lib/ ...                see section 16
    assets/content/         traits.json (reveal copy), glossary.json (from the website), cities.tsv (GeoNames, 34,258 cities)
    assets/mocks            symlink to ../../mocks
    config/                 supabase.json, firebase.json (both gitignored; *.example.json templates)
    android/                generated by flutter create, plus our edits (manifest, signing, icons, channel)
    ios/                    generated by flutter create (4 Dec 2026), plus our edits (13)
    test/                   unit tests (flutter test)
```

**Branches on 4 Dec 2026** (this matters: several pieces live on branches until Hitesh says merge):

| Branch | What is on it | State |
| --- | --- | --- |
| `main` | Everything: app v0.9.1, the engine and server (`engine/`, `supabase/0004` to `0006`, Edge Functions), the iOS project, both store listings, this handbook | All merged on 5 Dec 2026, in this order: `app-engine`, `engine-v1` (PR #1), `ios-setup`, the App Store listing (PR #4), this handbook (PR #3) |
| `claude/project-thread-dt3xqp` | Daily note: `services/push.dart`, time sheet, `0007_push.sql`, `notify` function, tones, `docs/daily-note.md` | Not pushed; a git bundle is in the project files (`daily-note/daily-note.bundle`). Merges next, once Firebase is set up (12) |

Why so many branches: separate AI threads work at once, and each piece waits for Hitesh's review.
Once merged, a branch is deleted so there is one codebase for Android and iOS. The server code lives on main now, so deploy from main (11.6).

## 6. Setup, build, run, test, release

**Toolchain** (on Hitesh's Mac, an M2 Pro): Flutter 3.50.1 stable (Homebrew cask), Android Studio
with SDK 36 and command-line tools, emulator `Medium_Phone_API_37.0` (1 Dec 2026); macOS 27.2.1
with Xcode 27.2 and the iOS 27.2 simulator (4 Dec 2026). Dart SDK constraint `>=3.5.0 <4.0.0`. The
engine needs Node.js 22 or later; deploying the server needs the Supabase CLI (11).

**Build-time config** (all gitignored, copy the `*.example.json` next to each):
- `app/config/supabase.json`: Supabase URL and publishable key. Without it the app has no account,
  no friend loop and no engine, and runs on preview data.
- `app/config/firebase.json`: Firebase values for the daily note (12). Without it, no push. Every
  release build passes both files (`--dart-define-from-file` twice); a build without `firebase.json` ships with
  no daily note (caught while building 1.0.2, 9 Dec 2026).
- `SITARA_SYNC`: from v0.9.0 the engine is on whenever Supabase is configured;
  `--dart-define=SITARA_SYNC=false` builds a preview-data test build.
- Never put a secret or service-role key in the app. The publishable key and Firebase values are
  not secret (they ship inside every app) but stay out of git anyway.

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
| Release APKs (small, per CPU) | `flutter build apk --release --split-per-abi --dart-define-from-file=config/supabase.json --dart-define-from-file=config/firebase.json` (use `app-arm64-v8a-release.apk` for phones) |
| Static analysis | `flutter analyze` (may need the xattr fix above) |
| Regenerate preview readings | `cd engine && node scripts/make_readings.ts` (the Python `tools/make_readings.py` is superseded) |
| Engine tests | `cd engine && npm install && npm test` |
| Debug build without the engine | add `--dart-define=SITARA_SYNC=false` |

**Running on a real phone:** enable Developer options (tap Build number 7 times), turn on USB
debugging, plug in, allow the prompt, then `flutter run`. Or install a release APK directly.

**`flutter analyze`** fails to start on Hitesh's Mac (macOS blocks the analyzer snapshot even after
the xattr fix); use `flutter test` and `flutter build apk --debug` to catch errors instead.

**Debug-only tools on home:** a purple "Preview data" line shows which mock persona is behind the
screen (tap to cycle personas) and chips for 1 to 7 Dec (tap to switch day). Hidden in release and
hidden on your own real (engine) day.

**Versioning:** `version:` in `app/pubspec.yaml` stays in step with annotated git tags at stable
milestones (`v0.1.0` ... `v0.9.0`). The number after `+` is the build number (Android
`versionCode`, iOS build number), shared by both platforms and raised on every store upload (9 was
v0.8.0, 10 is v0.9.0). The first public release will be **1.0.0** (14.6). Tag with `git tag -a vX.Y.Z -m "..."`, push with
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
- Build: `flutter build appbundle --release --dart-define-from-file=config/supabase.json --dart-define-from-file=config/firebase.json` gives
  `build/app/outputs/bundle/release/app-release.aab`. Every upload needs a higher `versionCode` (the
  number after `+` in `pubspec.yaml`).
- The Play app already exists as "Sitara: How is your day?" (package `today.sitara.app`, free,
  en-US, created 3 Dec 2026). First closed-test upload: v0.8.0 (version code 9), 4 Dec 2026.
- v0.9.0 (version code 10) is the real-engine build. The privacy policy (sitara.today/privacy),
  sitara.today/delete and the updated data safety form were live before it was uploaded.
- **Shipping the real-engine build (v0.9.0) was one step with three parts:**
  the privacy policy on sitara.today goes live, the Play data safety form is updated (birth details
  and the chart are now stored on the server in the person's own account, deletable in the app),
  and the new bundle is uploaded. The v0.8.0 form only declared details sent with a friend invite.
  The same rule holds for every future change in what is stored: policy, forms and build together.
- Target SDK 36, min SDK 24 (Flutter defaults). The Play Install Referrer carries invites through
  install (8.4); it only works for installs from Play, so test the invite on the closed track.

**Store listings and testing tracks:** section 14.

**Building for iOS** (prepared and first built 4 Dec 2026 on branch `ios-setup`; overview in 13):

Why now: D4 said iOS comes after retention is proven. D70 (3 Dec 2026, from Richa's feedback)
changed that: iOS is built in parallel with Android and may release first if Apple approves first.
The decisions log and PRD record it.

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
`flutter build ipa --release --dart-define-from-file=config/supabase.json --dart-define-from-file=config/firebase.json` for TestFlight.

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
- **Launch screen:** `Runner/Base.lproj/LaunchScreen.storyboard` shows the Sitara mark, still, centred on
  paper (`#F6F2EC`, `SitaraColors.paper`), from `Assets.xcassets/LaunchMark.imageset` (132pt, made with
  `rsvg-convert` from `design/brand/01-logo/svg/mark.svg`). Android matches it. See "How Today arrives" in 8.3.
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
  you give, kept with your row and with an invite), Other User Content (your own birth details, in
  your own row since D83 and sent with an invite), Coarse Location (the city you say you are in now,
  stored so the server can time your day; added 5 Dec 2026 for v0.9.4) and Device ID (the daily
  note's push token, stored per account; added 5 Dec 2026). Required reason API: UserDefaults,
  reason `CA92.1` (the app reads and writes its own settings through `shared_preferences`). Plugins,
  Firebase included, ship their own manifests for the APIs they use, so nothing extra is listed for
  them; Xcode merges them into the app's privacy report at archive time. When data use changes,
  update this file, the App Privacy answers in App Store Connect and Play's Data safety form together.
- **Play Install Referrer** is Android only. `InviteService.rawInstallReferrer` returns `null` on
  anything but Android before touching the plugin. iPhones learn an invite or an install source from
  sitara.today's claim instead (13.3; `docs/analytics.md` section 6a).
- **Associated Domains (added 5 Dec 2026, smart invites):** `Runner/Runner.entitlements` holds
  `applinks:sitara.today`, wired in all three build configurations; the website serves the matching
  `apple-app-site-association` file, the iOS twin of `assetlinks.json` (13.3). Before every
  TestFlight upload the archive must be signed with the entitlements file first (the `codesign` line in
  "Signing and TestFlight" below); the export then turned Associated Domains on for the App ID by
  itself on 5 Dec 2026.
- **Not added yet, on purpose:** Push Notifications and Sign in with Apple. Each needs the capability
  turned on for `today.sitara.app` at developer.apple.com first, or signing fails. When it is, add it
  in Xcode (Runner target, Signing & Capabilities, "+ Capability"), which adds it to
  `Runner/Runner.entitlements`.

*Signing and TestFlight* (set up 4 Dec 2026). **Unlock the Mac before exporting the IPA** (16 Dec 2026): with the screen locked, macOS will not let Xcode read the Apple sign-in from the keychain, and the export fails with "No Accounts" and "No signing certificate". Unlock and run the export again; if macOS asks to let Xcode or codesign use the keychain, enter the Mac password and choose Always Allow. The Apple Developer account is an Individual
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
flutter build ipa --release --no-codesign --dart-define-from-file=config/supabase.json --dart-define-from-file=config/firebase.json
sed 's|<string>development</string>|<string>production</string>|' ios/Runner/Runner.entitlements > /tmp/prod.entitlements
codesign -f -s - --entitlements /tmp/prod.entitlements \
  build/ios/archive/Runner.xcarchive/Products/Applications/Runner.app
xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive \
  -exportOptionsPlist ios/export/ExportOptions.plist -exportPath build/ios/ipa -allowProvisioningUpdates
```

The middle `codesign` line (added 5 Dec 2026) matters: an archive made with `--no-codesign` carries
no entitlements, and the export copies only what the archived app asks for. Without that line the
IPA silently loses `applinks:sitara.today` and invite links stop opening the iPhone app. To check
an IPA, unzip it and run `codesign -d --entitlements - Payload/Runner.app`; the list must include
`com.apple.developer.associated-domains`. The first export with it switched Associated Domains on
for the App ID by itself (`-allowProvisioningUpdates`). Build `0.9.1 (12)` was the first made this
way (`--build-number 12` on the first line, since 11 is the Android version code of 0.9.1).

The result is `build/ios/ipa/Sitara.ipa`. `ios/export/ExportOptions.plist` says: method
`app-store-connect`, team `U74B27F6Y8`, automatic signing, keep our own version and build numbers.
Every upload needs a higher build number (the number after `+` in `pubspec.yaml`, shared with
Android's `versionCode`). Leave out `--dart-define-from-file` and the build has no Supabase, so
accounts and the friend loop stay off. Once a real iPhone is registered, plain
`flutter build ipa --release --dart-define-from-file=config/supabase.json --dart-define-from-file=config/firebase.json` also works.

Upload with Apple's free **Transporter** app (Mac App Store): sign in, drag in `Sitara.ipa`, Deliver.
Or upload straight from the archive with Xcode's signed-in account (how 0.9.5 (15) went up, 6 Dec 2026):
run the same `xcodebuild -exportArchive` with a copy of `ExportOptions.plist` whose `destination` is
`upload` instead of `export`.

**Push entitlement (v0.9.5).** `Runner.entitlements` says `aps-environment` `development` for Xcode
debug runs. The re-sign step above uses a copy set to `production`, because the export keeps whatever
the archived app asks for, and a TestFlight or App Store build with `development` gets no daily note.
Check the IPA: `aps-environment` `production`, `applinks:sitara.today`, `get-task-allow` false, and
`sitara-bowl.caf` inside `Runner.app`.
Or with Xcode: Window, Organizer, select the archive, Distribute App, App Store Connect, Upload.
Processing takes 5 to 30 minutes. Then, in App Store Connect under TestFlight, fill in Test
Information (a short beta description, feedback email `hello@sitara.today`), add internal testers
(people on the developer account), and the build is installable from the TestFlight app. External
testers need a Beta App Review first. Export compliance is already answered by
`ITSAppUsesNonExemptEncryption = false`.

## 7. App architecture

**The whole system in one picture** (as of v0.9.0):

```
 Phone (Flutter app)                         Supabase (Mumbai)                          Outside services
 -------------------                         -----------------                          ----------------
 Onboarding -> consent -> save profile --->  profiles row (RLS: only you)
             -> invoke `refresh` --------->  refresh: chart + today's reading  -------> Anthropic API
 Home <- pull readings (cached on phone) <-  readings rows (yesterday..tomorrow)           (Claude Sonnet 5.5)
                                             pg_cron hourly: `nightly` writes tomorrow -> Message Batches API
                                             pg_cron 15 min: `collect` checks batches,
                                               validates, alerts by email ------------> Resend -> hello@
 Daily note (built, not live) <------------  pg_cron 15 min: `notify` --------------> Firebase FCM / APNs
 Friend loop: invites, friend_links  <---->  RPCs get_invite / accept_invite
 Delete my data -> delete_my_account() --->  deletes the auth user, everything cascades
```

Inside the app:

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
  state with `controller.update((p) { ... })`, which notifies listeners. The profile and people are
  saved on the phone (`LocalStore`, v0.7.0); your own details also go to your server row (v0.9.0).
- **Data:** all reads go through the `SitaraRepository` interface. `MockRepository` serves your own
  day from the engine (persona id `Engine.me`, via `services/engine.dart`) and the preview people from
  bundled JSON. With the engine on, people you add get their real day from the `person` function
  (`services/person_days.dart`, v0.9.4); preview builds still use the preview people for them.
- **Contracts:** the UI only knows `NatalChart`, `DailyContext` (chart contract v1) and `Reading`
  (reading contract v0). Never a vendor's raw response.
- **Navigation:** onboarding is one widget with an internal step stack and an `AnimatedSwitcher`
  crossfade; Android back pops a step (`PopScope`). Screen-to-screen moves use `calmRoute`.
- **Time:** the contract gives ISO timestamps in the city's own offset. We read the wall clock from
  the string (`LocalClock.fromIso`) and never convert to the phone's zone.

**How preview (mock) data is wired.** Used for people you add by hand (their details never leave
the phone, D62), for builds without Supabase, and for `SITARA_SYNC=false` builds. After the birth time step,
`MockRepository.personaFor` picks a persona: unknown time always gives `u_priya` (whose Moon changed
sign that day, so the user sees the pick-between-two screen); otherwise the date of birth hashes to
`u_asha`, `u_rohan`, `u_meera` or `u_james`. The Sun sign is computed from the real date of birth.
Home shows that persona's reading for today's date clamped into 1 to 7 Dec 2026
(`mockDateFor`), with the persona's first name swapped for the user's (`Reading.personalised`).

## 8. Screens, one by one

**Screen names.** Every screen, sheet and section has one agreed name, listed with how you reach it and its code file in [`docs/SCREENS.md`](SCREENS.md) (approved by Hitesh, 11 Dec 2026). Use those names in feedback, tickets and commits, for example "Home > Yesterday > Yesterday check-in", and update that file in the same commit whenever a screen or section is added, removed or renamed.

### 8.1 Onboarding (`features/onboarding/`)

**Order with the real engine (v0.9.0, every build with Supabase):** welcome (intro), name, date of
birth (consent, since 1.0.5), Sun sign reveal, birth time (or "I don't know"), birth place, current location, a short wait
("Finding your Moon sign", with "Try again" if offline), Moon sign reveal (or "closer to morning or
night?"), then the reveal screen. The Moon sign moved after the places because a real Moon sign
needs the birth place and its time zone. During the wait the app saves the profile, starts the
server's `refresh` and polls only for the chart (about two seconds), so the first reading keeps being
written during the Moon sign and the reveal and is usually ready when home opens.

**Order on preview data** (no Supabase, or `SITARA_SYNC=false`; D17, D31, D41, D43): intro, name,
date of birth, Sun sign reveal, birth time, Moon sign reveal, birth place, current location, reveal.
One question per screen. No login (D16). Progress dots at top right (5 steps).

**Why the real Moon sign matters:** before v0.9.0 the Moon sign came from one of five preview people
chosen by hashing the birth date, so Hitesh's own phone showed Aquarius for a Cancer Moon (4 Dec
2026). Since v0.9.0 the Moon reveal reads the real chart from the server (`profiles.natal`),
including `moon_sign_options` when the birth time is unknown.

| Step | Widget | What it does |
| --- | --- | --- |
| Intro (the welcome screen) | `IntroStep` | Since 1.0.5 (approved 15 Dec 2026; `docs/NEXT-BUILD.md` 1.0.5 item 9): small "sitara" wordmark at the top left, the stars gathering into the bindu, then one at a time the headline "How is your day?", the smaller promise "See how today is likely to feel," / "and the hour that suits you best." and Begin (sizes and times in 4.2; changed in build 31, when the promise stopped being the headline). Nothing else: the old line "What the day ahead is like, and when it turns." did not say what the app does, and people from the store quit here. The two invite versions keep their own words ("Riya asked for your birth time", "Riya wants to find your shared hour"). No consent line here any more, and nothing is logged. |
| Name | `NameStep` | Single text field, Fraunces 30. The keyboard opens 600ms after the screen appears (once the cross-fade is over), not on its first frame; tapping the field sooner works as usual. Continue enabled when non-empty. Continue and Back first close the keyboard and wait until it is fully down (at most 1 s, read from `View.of(context).viewInsets`) before moving on, so the keyboard never moves while a screen fades (1.0.2, the real stutter fix; 4.2 explains why and why v0.9.7's wait did nothing). `test/onboarding_keyboard_test.dart` covers both. |
| Date of birth | `DobStep` | Cupertino wheel (day, month, year), 1920 to today, default 15 Jan 1995. Saves `dob`. Since 1.0.5 the one quiet consent line (D12, D83) sits under Continue, centred, body 12: "By continuing, you agree that your birth details are kept in your private account so Sitara can write your day. Delete them any time in Settings." ("Settings" tinted dusk, not a link). This is the first screen that asks for a birth detail, so its Continue is the agreement. Since v0.9.7 turning the wheel only stores the date; it no longer rebuilds the screen on every tick (the same for the birth time wheel). |
| Sun sign reveal | `SunRevealStep` | Western (tropical) Sun sign from `tropicalSunSign`, computed on the phone from the date alone; gold star mark, nickname and trait line from `traits.json`. Western on purpose (D90, section 3). |
| Birth time | `TimeStep` | Cupertino time wheel (12-hour). "I don't know my birth time" goes to the next row. Saves `timeMode = exact`, `birthTime`. |
| I don't know | `TimeUnknownStep` | Choose a rough range (morning, afternoon, evening, night) or "I have no idea". Saves `timeMode = range` or `unknown`. |
| Moon sign reveal | `MoonRevealStep` | Loads the natal chart (from the server; the preview persona's on preview data). Shows Moon sign, nickname, trait line, and Sun and Moon sign chips side by side (D28). If birth time is unknown and the Moon changed sign that day (`moonSignOptions` has two signs), first asks `_MorningOrNight`: "Were you born closer to morning or night?" (morning: the earlier sign, night: the later sign, not sure: the likelier sign, said once). Replaces the old pick-a-sign screen (D43 updated 2 Dec 2026). |
| Birth place | `PlaceStep.birth` | `searchCities` over GeoNames (`data/cities.dart`): name prefix first, home country first, old names (Bombay, Bangalore) map to new. |
| Current location | `PlaceStep.current` | Same list plus "Same as where I was born". Explains it drives the day's hours. Kept on purpose (P3 rejected). |

Every reveal step uses `_RevealLayout`. Since v0.9.0 the back arrow, footnote and button are fixed
and only the sign and its lines scroll, so small phones and large system text never push the button
off screen (the text ran about 30 points past the bottom on an iPhone 17, 402 by 874 points).

**Consent:** tapping Continue on the birth date screen, under the consent line, stores `consent_at`
on the phone (once; Back and Continue again keeps the first time) and, with the profile, on the
server. Until 1.0.5 this was Begin on the intro. The same tap starts usage counting: before it nothing
is logged at all, from it setup events are sent as they happen (`docs/analytics.md` 5a). The server's `refresh` refuses to run without it (403), so no birth details are processed
before consent (D83).

### 8.2 Reveal (`features/reveal/reveal_screen.dart`)

About 5.4 seconds on deep indigo (D29, D42). `_OrbitPainter` draws 12 points orbiting with trails
that speed up (easeInCubic), collapse into one gold star with a glow, then a check mark draws. Trait
lines fade in one by one: Sun sign with nickname, Moon sign with nickname, the Moon trait line, and
the element-pair line. The lines sit in a box at least 230 points tall that grows when long sign
names wrap (v0.9.3; a fixed 230 let the last line run 30 points past it on a normal Android phone).
Since v0.9.7 the whole column sits in a `FittedBox(fit: BoxFit.scaleDown)`: if it is ever taller than
the screen (a small phone with large text), it shrinks slightly instead of running off the edge.
`app/test/reveal_layout_test.dart` checks the reveal and the Sun sign reveal on an iPhone SE, iPhone 17,
iPhone 17 Pro Max and Galaxy S24 Ultra at text sizes 1.0, 1.3 and 1.6 (25 checks, all pass, no
overflow); a deliberately tiny screen in that test proved it does catch overflow.
At 70% a medium haptic fires; then "Your day is ready, {name}." The reading
and daily context are pre-loaded so home opens instantly. Sets `onboarded = true` and replaces
itself with `HomeScreen(firstReading: true)`. The Sun and Moon chips stay side by side here and in
"Why this" (D28, reaffirmed by D90).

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
     (on someone else's day it is a read, not a question to you: "How yesterday read for Riya.", v0.9.4,
     with no check-in). Every part of yesterday shows as done; Night, which runs past midnight, was
     wrongly marked NOW before v0.9.4, the line under says what we read
     (`ourReadOfYesterday`: "We read it as a day that leaned towards the people around you."; it also reads the mind theme's "leans inward, towards ...", which left the line blank about one day in five before v0.9.5), then
     Easy, Mixed, Hard as three equal pills (own day only, `_YesterdayCheck`, saved as `checkin_<date>`).
     Before a tap there is no line under the pills (1.0.4, Hitesh 11 Dec 2026). It used to say "One tap helps Sitara learn how your days really go. Only you see your answers.", untrue while answers never leave the phone; no law asks for a notice here because nothing is collected, so the line was dropped rather than reworded. If check-ins are ever sent to the server (planned for phase 2), the consent line and privacy policy must cover it first
     After a tap, a warm reply card (`checkInReply`, using the engine's `tone` for that day): "Hard" on a
     day we read as rough or careful says "Sorry it was a hard one. The heavy part was the sky, not you.";
     "Easy" on such a day says "Easier than we read it. Good."; never an argument, never guilt. "Hard" on
     a day we did not read as heavy says "Sorry yesterday was hard. Thank you for sharing." (1.0.4; it
     used to add "It helps us read your days better", untrue while check-ins stay on the phone; sending
     them to the server is planned for phase 2, Hitesh 11 Dec 2026). Then
     "Today is a new one." and "See today →". Parts are folded; no hours, areas, remedy, Ask or Why.
     **Not built yet, on purpose:** the "trust mirror" (how many of your last five days Sitara matched).
     It waits until the real engine's hit rate has been checked on testers, so it can never show a
     misleading score (parked).
     **First day (D84, built in v0.9.1):** a brand-new user has no yesterday in the
     database, so the engine now also writes yesterday's reading when it first computes a person's
     chart (about $0.009 more per new user). If that reading is not on the phone (mostly when offline),
     Yesterday shows "Your first day with Sitara is today." / "Yesterday's reading isn't on your
     phone yet." with "See today →" (`_NoYesterdayView` in `home_screen.dart`; approved by Hitesh 4 Dec
     2026, second line changed from "will be here tomorrow" on 5 Dec because the screen now mostly shows offline).
     **Yesterday asks the server (build 24, 9 Dec 2026).** The server writes yesterday only *after* it has
     answered with today, in the background (a few seconds of AI writing). Until build 23 the phone
     fetched readings only when today was missing or when the app came back to the front, so on every new
     install Yesterday showed the first-day line for the whole first visit, although the reading was on
     the server seconds later. Hitesh saw it on 9 Dec 2026, and saw yesterday appear once a permission
     prompt had made the app check in. Now tapping Yesterday with no reading on the phone always asks the
     server (`Engine.ensureYesterday`) and keeps asking every 2 seconds for up to 30 seconds
     (`Engine.yesterdayWait`, `waitForReading`) while the screen shows "Putting yesterday in words" with
     "Back to today", the same wait screen as Tomorrow. It stops at once if the server cannot be reached.
     Tests: `test/yesterday_wait_test.dart`.
     **A skipped day (1.0.4, Hitesh 11 Dec 2026).** A reading is written only when the app is opened, so
     someone who used Sitara on Monday, skipped Tuesday and came back on Wednesday had no Tuesday reading,
     and Yesterday told them "Your first day with Sitara is today." Now `refresh`, after answering an open
     of today, checks whether yesterday has a reading and, if not, writes it in the background, exactly as
     on day one (about one writer call, roughly Rs 1, per return after a gap; a reading still never
     changes once written). So the app waits for it on every account, not only new ones (the old
     10-minute "brand new" rule, `newAccountFor`, is gone). If it still is not there (offline),
     `_NoYesterdayView` says "Your first day with Sitara is today." only when the account started today
     (consent time), and otherwise "Yesterday's reading isn't here yet." / "Check your connection, then
     come back to this tab."
     With the engine, all three days are always tappable. Tomorrow
     with no reading on the phone asks the server to write it there and then, at any hour, and shows
     "Writing tomorrow" with "Back to today" while it does (v0.9.3; before, Tomorrow opened only after
     6pm in the person's city, and Hitesh read the greyed tab as broken).
   - The notification ask shows only on Today.
2. **Debug bar** (debug builds only, hidden on your own engine day): persona switcher, time override (Now, 9am, 1:30pm, 7pm), days.
3. **Day arc** (`DayArc`): a thin arc from sunrise to 10pm with the lavender Bindu dot at "now",
   moving with time (checked once a minute). Tap it for `showDayArcSheet`: the time now (city time),
   today's good hour (ahead, now or earlier) and tomorrow's, under the title "Where you are today" (1.0.5;
   it said "Your day" before, which clashed with the Greeting's own "Your day" when no name is set). No caption under it (the old "your day"
   hint went in the declutter).
   While you are away the dot stays where you last saw it; when you come back it waits 300ms (the
   phone's own opening animation) and glides to now in 500ms (1.0.0; before, 2 seconds).
4. **Greeting** with your first name and a chevron, opening the People sheet, titled "Your people" (8.4). On your own Today
   it notices the moment ("Happy birthday", "Up late?", "No rush today") and lands first (1.0.2). See
   "How Today arrives" below. Someone else's day says "Riya's day".
5. **Headline** (Fraunces 31), one per state from the engine: before ("A good day that gets better
   from 2:46pm."), during ("The clearest part of your day is now, until 3:38pm."), after ("A quiet
   evening."), or, after the hour but before 5pm, the afternoon ("A slower afternoon. Keep it light.").
   A past hour never leads. Times in dusk violet.
6. **The line under it:** what the day suits, by the day's area and its direction (17 Dec 2026, engine
   only: "A good day to sort out money, like paying a bill or planning this month's spending." or "A day
   to spend only on what you need. If a big purchase can wait, another day suits it better."). It always
   points the same way as the first row of What moved today, and the part of the day holding the good
   hour names the same area with a time. Until 17 Dec it read "Today leans towards <area>...", which
   people took as a prediction and which could sit above a hold-back row for the same area. Why and how:
   `docs/review/reading-lines-2026-12-17.md`, `docs/ENGINE.md` ("One story per reading"). In the evening
   the engine sends a whole evening line ("This evening suits spending only on what you need.").
   **Theme carry-over (v0.9.6, Hitesh's v0.9.5 review):** the Moon stays about 2.25 days in a sign, so
   the same area (people, work, money...) often leads two or three days running, and the old line
   read word for word the same on Yesterday, Today and Tomorrow, which felt broken. Now, when the area
   repeats, the line says so and adds what is different: "Today is still a people day, but quieter
   than yesterday." (or "and easier than yesterday", from the day's tone) plus a new angle from
   `THEME_ANGLES` (4 per area, e.g. family rather than friends). The Yesterday tab shows
   `home.theme_past` ("We read it as another people day."). The headline also never repeats
   yesterday's shape (`headlineShape`, times ignored): templates pick an alternative, and the AI
   writer gets `yesterday_headline` with rule 14 and a validator check. Readings never change once
   seen; only the day words follow the tab (`dayWords`: "Today is still" reads "Tomorrow is still"
   on the Tomorrow tab, "than yesterday" reads "than today").
7. **Hours** (`HoursBlockV5`): before, "Good hour" plus "Slow patch" (called "Leave empty" until 1.0.2) if still ahead; during, the hour
   with a thin progress bar and "N min left"; after the hour but before 5pm in the city (state
   `after_day`, 6 Dec 2026), "Good hour, earlier" (not accented) plus "Slow patch" if still ahead;
   from 5pm, one quiet line, "Your good hour was 2:55 to 3:48pm." ("Riya's good hour" on someone else's
   day, "good window" without a birth time), and a "See tomorrow" link that opens the Tomorrow tab. A day
   with no good hour shows only the link from 5pm, once no slow patch is ahead. **Why (1.0.1, Hitesh 8 Dec
   2026):** tomorrow's hour used to sit here in full and repeated the Tomorrow tab, so late in the day
   Today had nothing of its own. Each tab now shows its own day; the sheet behind the day arc still
   lists tomorrow's hour. Mockup: `design/mockups/late-day-today.html`. **Why 5pm:** until 6 Dec the block switched to tomorrow the
   minute today's good hour ended, so a morning good hour (say 9 to 10am) put tomorrow's hour on top
   at 10am and hid a Leave empty window still ahead that afternoon. 5pm matches the headline's own
   afternoon state (`after_day`). Hitesh left the call to Claude. "What moved today" turns to its
   evening lines at the same moment.
   One word for this everywhere the reader sees it: "good hour" (Hitesh left the call to Claude, 4 Dec 2026;
   the mockup's "easy hour" became "good hour" to match the hours block, Why tags, notification copy and
   the friend loop, which used to say "easy hour").
8. **The day in parts** (`DayPartsV5`): Morning, Afternoon, Evening, plus Night only when the Moon
   changes sign overnight ("A turning point", D81). Each has a feel word in italic Fraunces and one
   line. Now is shaded with a NOW tag; past parts fold to one dimmed line marked "done" (tap to reopen).
   **Labels that match their contents (D85, D86, built 5 Dec 2026, server functions v3 and app v0.9.1):** a part's feel word used to follow only the slow Moon-based score, so on 57% of days
   (100% with an unknown birth time) all three parts said the same word, often "Even", while the lines
   underneath talked about a slow patch ("stuck stretch" until 9 Dec 2026) and the clearest part of the day. Hitesh saw "Even, Even,
   Even" on his own Saturday and read it as broken demo content. New rules: the part holding the good
   hour is at least "Easy"; the part holding the slow patch (Rahu kaal) is never
   above "Even", and an otherwise even part with it reads "A slow patch"; when all three still match,
   one "Even all day" line replaces the three repeated labels and the part lines carry the
   difference. The slow-patch row said "Better to hold fresh starts and big decisions until
   after." (D87) until 9 Dec 2026; see "Slow patch, one name" below.
   **Slow patch, one name (9 Dec 2026, server only, Hitesh approved):** Rahu kaal had three names on one
   screen: the "Leave empty" row, "stuck stretch" in the part line, and "A slow patch" in the label and
   headline. Hitesh could not tell what "stuck stretch" or "Leave empty" meant, and "Otherwise, things may
   take longer than you want." after it pointed at nothing. Now the server says "slow patch" everywhere
   and each mention says what the time suits: the part line "A slow patch from 12:26pm to 1:49pm, better
   for routine things than for starting something new. The rest of the afternoon is slower, so plan
   fewer things for it." (or "Before 4:33pm, the afternoon is ..." when the patch ends the part), the row
   line "Better for routine things. New starts and big decisions fit better after 1:49pm.", and the
   "Why this reading?" tag "Slow patch". The app's own row label says "Slow patch" too from 1.0.2
   (`reading_v5.dart`, `home_widgets.dart`), and the preview mocks (`tools/make_readings.py`) use the same words. Every change and why: `docs/review/reading-copy-2026-12-09.md`.
   In the app (v0.9.1), when the engine sends `parts_summary` (the three parts share
   one label, such as "Even all day"), it shows once under the section label and the per-part labels
   are hidden. The slow patch row's text comes from the server; the preview mocks use the same line. See 10.4.
   **Evening and afternoon headlines follow the rows (fixed 6 Dec 2026, Hitesh on the emulator at
   10:19pm):** the headline shown after the good hour ("An even evening.") was picked from the sky's
   reading at one moment (7:30pm for the evening, 2:30pm for the afternoon), while the Evening row
   follows the whole part with the slow-patch cap, so "An even evening." sat above "A slow patch",
   and a "warm, easy evening" above it was possible. Now both headlines take their mood from the part
   as shown, and a part holding the slow patch says so in the headline: "An even evening, with a
   slow patch until 5:56pm." (or "from 4:26pm to 5:51pm" when it starts inside the part), worded to
   read right before and after it. "Tonight is the best of it" under the headline follows the same rule.
   The AI writer must keep those times (its validator rejects a version that drops one).
   `engine/test/reading.test.ts` checks agreement on 3 charts x 2 cities x 45 days.
   **v0.9.6 fixes (Hitesh's v0.9.5 review):** part lines never presume something the person may not
   have: "The awkward task feels lighter early on." became "If there's a task you've been putting
   off, the morning suits it." (and "If something hard is waiting, the morning is a good time for
   it."); every part line was audited for "the X" presumptions. Lines that only echoed their label
   ("Easy" / "An easy start", "Even" / "Even and workable.") now say something useful ("Small tasks
   go quickly this morning.", "Fine for routine work and small jobs."). A slow patch that starts in
   one part and runs into the next (for example 4:33 to 5:56pm, Afternoon into Evening) now shows in
   both: the first part names it, the next says "The slow patch runs on until 5:56pm.", and the
   first part's label is capped at "Even" (overlap, not the stretch's midpoint, decides).
   From v0.9.3 each part also carries its engine `band` (strong, good, steady, careful, rough). A
   label can now repeat with "Still" in front ("Still clear and bright"), so code that needs to know
   whether a part is slow (the shared "easier evening" with a friend, the Ask Sitara example) reads
   `DayPart.hard`, which uses the band, never the words. Preview data has no band and falls back to
   the old list of slow labels.
8b. **Ask Sitara** (`ask_sitara.dart`, own day, Today and Tomorrow): since 6 Dec 2026 it sits after
   "Why this reading?", so your own reading reads in one go (Hitesh disliked it in the middle of the
   reading; agreed 6 Dec). Before, it sat right after the day parts. "Ask Sitara" in Fraunces with a "COMING SOON" pill (was "Early access" until
   5 Dec 2026; Hitesh chose "Coming soon" because answers are not open to anyone yet), the line "Talk through your day, the
   people in it, or your home.", and a field whose placeholder types example questions (`askExamples`):
   "Why does today feel heavy?", "Why did that talk go wrong?", "Is this a good week to decide?" and "Is
   tonight good to talk to Riya?" (the first person on your list, else "Is tonight good for a hard
   conversation?"). Since build 19 (Hitesh, 7 Dec 2026) these are the real reasons people come; before,
   they were built from the reading. A tap on the field counts which one was showing (`docs/analytics.md`
   5), never what is typed. It types, holds 1.8 s, erases, and stops while the field
   has focus or text; with remove-animations on, whole questions swap every 3.5 s. Sending (arrow or the
   keyboard's send key) keeps the question on the phone (`ask_questions`, D12) and opens an honest
   sheet: the question, then "Not open yet." and "You're on the list, and we'll tell you here when it
   opens." (5 Dec 2026; the old "we'll reply here" promised an answer we cannot give yet). No price. Answers are not built yet; when they are, the saved questions get
   answered first.
9. **What moved today** (`MovedAreasV5`): at most three areas (People, Work, Money, How you feel),
   a positive one first, each with a short italic word and one sentence. Evening uses its own lines
   and drops Work.
10. **One small thing** (`SmallThingV5`, 6 Dec 2026, D101): the engine's `home.small_thing`, its text,
    then "Suits today's <Planet>" ("tomorrow's" or "yesterday's" on those tabs, v0.9.6; planet tappable) and the why line. A daylight-only item swaps for
    `small_thing_after_dark` once the city's clock passes `until` (sunset). Readings written before
    5 Dec still carry `remedies` and show the first one with the old `OneRemedyV5`.
11. **Why this reading?** (collapsed, `WhyTaggedV5`): Moon and Sun sign chips, then lines tagged with
    what they explain (THE DAY, MORNING, GOOD HOUR, LEAVE EMPTY, NIGHT; tags name what the reader sees, never an internal slot), then "Based on ... Edit".
12. Someone else's day: the "Get Sitara" invite (once per person, counted only when seen).
13. **The people space** (`PeopleSpace` in `good_wish.dart`, Today only, 6 Dec 2026): one space about
    other people, after your own reading, that shows one thing:
    - nobody added: the tile "See your day with someone you love" (opens 8.4), exactly as before;
    - people added: "Your people today", at most two people (the ones switched on under "Shown on
      your Today screen" in 8.4), each "You and Riya" with the shared hour ("6:10 to 7:05pm") or the
      broad line ("An easier evening"), then "See everyone's day →". With nothing shared left today:
      "No shared hours left today.";
    - on a good wish day: the good wish card (8.6) with one line of shared hours under it.
    Yesterday and Tomorrow keep the plain tile. **Why:** Hitesh's rule "read about me first". The old
    shared hours line sat under the headline and grew with every person added, so with three or four
    people it was a long line about others inside your own reading. Settings would bury it; one space
    after the reading keeps Today the same length every day.
    Then **Coming soon** with "Planning something big? Find the best day for it." (fake door, no
    price, D3). In Phase 2 this card becomes the real purchase (14.5).
14. Footer wordmark.

**The share icon** beside the name (own day, Today only) opens the share menu (`showShareMenu`, 6 Dec
2026): "Send a good wish" (8.6), "Find our hour" (the invite for a friend you have not added, 8.4) and
"Share today's card" (`showShareCard`, a 9:16 card). **Since v0.9.6** the card is in the first
person with clock times and the date: "SATURDAY, 6 DECEMBER" / "My clearest hour today: 9:40 to
10:35am." ("window" without a birth time), and the share carries one line of text with the
person's own invite link: "Sitara shows the best hour in each day. Find yours: sitara.today/i/CODE?f=Name&s=d".
**Why:** the old card used the live headline ("The clearest part of your day is now, until 10:35am"),
which the receiver read as THEIR day, and "now" was wrong by the time they opened it; and an image
with no link grew nothing. Each share makes a fresh "find our hour" invite (story `new`), so a
friend who joins from it is linked. The `share_card` event is logged when the share sheet confirms. The menu gives
the icon a job instead of adding rows to Today. The old `SharedHoursLine` under the headline was
removed on 6 Dec 2026 (its job moved to the people space). The day arc sheet says "Good for the same kind of thing." when tomorrow's line
would repeat today's. Its foot line names the dot: "The bindu, our little dot, shows where you
are in the day, from sunrise to night." (v0.9.4).

Coming-soon doors (`showFakeDoorSheet`) carry the same "COMING SOON" pill as Ask Sitara and the daily
note row, and end with "Want a quiet note when it's ready?" (v0.9.6; the old "Launching soon" label
and "We are putting the finishing touches on this" overclaimed, since these are phase 2 and not
built). Each asks its own question first: Planning
something big? asks "What is the big thing?"; "How you two really are together" asks "What would you
most like to know about you two?" (Where we click, Where we clash, Our best days, The pattern over
time). Before v0.9.4 the pair card fell through to the Planning question.

While loading, `ConvergingDots` replaces a spinner. With the engine, if the day is not on the phone yet,
home shows "Putting your day in words" (or "Putting tomorrow in words") with "Just a moment." The server
sends the engine's facts first, in about a second, and the screen then fills in the good hour (time
and its line) and how each part of the day feels, under "Your good hour is already here." (kept at
"Just a moment." when there is no good hour or today's is over), until the written
reading arrives and fades in (`_WritingDay`, v0.9.3). On a normal open it tells the server and pulls
quietly in the background, and reloads if anything changed. No dots drift on
reading screens (removed 4 Dec 2026, D60). The words changed in build 20 (Hitesh, 8 Dec 2026): "Writing
tomorrow" and "The rest is on its way" described our machinery and made people count the wait. The code
and other parts of this handbook still call this screen the writing view, or "Writing your day".

**How Today arrives (1.0.0, approved by Hitesh 7 Dec 2026).** Why: Richa said that coming back to
Sitara felt like looking at old content, because nothing on the screen said "this is for now".

- **Launch mark.** Both phones open on the Sitara mark, still, centred on paper. iPhone:
  `LaunchScreen.storyboard`. Android 12 and later: `windowSplashScreen*` in `values-v31` and
  `values-v33/styles.xml` with `drawable/splash_mark.xml`. Older Android: `drawable/launch_background.xml`
  with `launch_mark.xml`. Flutter's first frames draw the same mark in the same spot (`LaunchMark`,
  `widgets/launch_mark.dart`, in a 132 point box), then it fades out in 400ms over the reading. It adds no wait. If a
  new day is still being written after 2 seconds, "Writing your day" takes over. To change the size,
  change all of these together or the mark jumps. Dark mode opens on paper too (there is no
  `values-night`), and `MainActivity` removes Android's own splash exit animation.
- **Greeting** (`core/greeting.dart`, picked by `greetingNow` in `features/home/greeting_line.dart`).
  **1.0.2 (chosen by Hitesh 9 Dec 2026 after reviews by Fable and Grok; canvas
  https://claude.ai/artifact/UVenw1vKsXevRJbJ5aX7qw).** Why: Hitesh wants Sitara to have a personality,
  built from many small moments, after Claude's app greeted him with "Up late, Hitesh?". The greeting is
  the first of those moments. It notices the moment first, then the day's mood, and otherwise is the
  plain hello. On your own Today the app checks, in this order, and shows the first that is true:
  1. Your birthday (the city's date against your birth date; 29 February counts on 28 February in
     other years): "Happy birthday, Hitesh". On 1 January: "Happy New Year, Hitesh".
  2. The first visit after setup (until you leave the app and come back): "Nice to meet you, Hitesh".
  3. Back after 4 or more days away: "Good to see you, Hitesh". It never names the gap.
  4. Inside today's good hour (the same test that marks NOW): "Good timing, Hitesh" or "Well timed, Hitesh".
  5. 11pm to 4am: "Up late, Hitesh?" or "Still up, Hitesh?".
  6. 4am to 5am: "Up early, Hitesh?".
  7. A slower day (the reading's tone is careful or rough), from 4am to 5pm, while today's good hour
     has not started yet (the headline is still on its "before" line, so the slow part is still ahead
     or running), on the first open of the day or once it has already shown today: "No rush today, Hitesh".
  8. Otherwise the plain hello: 4am to noon "Good morning" or "Morning"; noon to 5pm "Good afternoon"
     or "Hello"; 5pm to 11pm "Good evening" or "Evening"; 11pm to 4am "Hi, Hitesh".
  
  Rules, and why:
  - **Plain words.** Hitesh rejected "The quiet hours" and "Early hours" as not relatable: warmth can
    be simple. The only questions are "Up late?", "Still up?" and "Up early?", easy to ignore.
  - **No guesses about feelings, and no lighter-day line.** The reading knows the sky, not how the
    person's day really is. "Enjoy today" on a day that is going badly is the worst thing to read
    (Hitesh), so lighter and even days get no mood line. "No rush today" is still kind on a good day.
    Dropped after review: "Hello again" (counts your opens), "Long day?" (guesses how your day went),
    "Go gently today" (advice that only appeared on hard days).
  - **The headline keeps the facts.** The greeting never gives a time, a band or advice, and never says
    what will happen. It reads the same reading and hour state that picks the headline, so the two
    cannot disagree.
  - **Rare keeps it warm.** The good hour, late, early and "No rush today" lines are capped: each on at
    most 2 days in any 7, and only one of them a day (`capAllows`, log in `LocalStore.greetingLog`, on the
    phone only). Birthday, New Year, the first visit and coming back are rare already and not capped.
  - **One greeting per visit.** The choice is kept for the whole visit (`LocalStore.greetingMemo`, keyed by
    visit and date): switching tabs, the reading landing after the writing view, the good hour starting
    or 11pm passing never swap it. If the reading was not on the phone when the greeting showed (a day
    still being written), the mood is unknown, so that visit keeps the plain hello. A new visit, or a new
    day while the app is open, picks again. Why: Hitesh saw "Nice to meet you" turn into "Up late?" in
    one sitting on build 22 (9 Dec 2026), because an overlay counted as a new open and a visit was only
    a minute long; both fixed in build 23.
  - **Visits.** A visit starts with a launch, or a return to the app after at least 30 minutes away
    (`LocalStore.newVisitAfter`, `recordOpen`, `recordLeave`). Only a real leave counts (the app paused):
    the notification shade, Control Center, a permission prompt or a call banner only make the app
    inactive, so they are never a return. "Back after 4 days" and "first open of the day" measure from
    when the app was last on screen before this visit.
    **Visits count only after setup** (build 25, Hitesh found it 10 Dec 2026): the first visit starts at
    "Begin" on the reveal screen (`LocalStore.startFirstVisit`), and `visits` goes up only on a new visit
    by the rule above, once the profile is saved. Before build 25 every launch counted, setup included, so
    closing and reopening the app on the date wheel made the first Today look like a third visit: no
    "Nice to meet you", and the daily note card (from visit 2) showed on the very first Today. The same
    count drives the day arc hint (first 3 visits).
  - **Names.** First name only. With no name, the same words without it. If the line would not fit
    on one line, `GreetingText` drops the name rather than cutting it.
  - **Ink.** Special lines are a shade darker (`inkSoft`) than the plain hello (`muted`), same size.
  - **Where it shows.** Your own Today only. Yesterday, Tomorrow and someone else's day keep the plain
    hello or "Riya's day": the greeting is for you now, not for the day you are looking at.
  - **Never** "Good night" (it can read as "go away"), "Welcome back" (points at the gap), festivals,
    "you usually open at", sleep, health, counts, jokes. No server call, no AI, nothing stored on the
    server, no cost.
  - Times follow the city in your profile (where you are now), like every time in the app.
- **Greeting first (1.0.2, approved by Hitesh 9 Dec 2026; motion mockup
  https://claude.ai/artifact/8AV4qHSiokSfyYb6qqqSdv).** Why: the greeting should be the first thing you
  notice, and it needs nothing from the server, so it can fill the wait while a new day is written.
  On a fresh open or a new day with your own Today and motion on, the day switch, the arc and the greeting
  show as the launch mark fades; the rest of the reading follows as one piece 300ms after the mark has
  gone (`_AfterGreeting`, `SitaraMotion.greetingBeat`). If your own Today is still being written, the
  writing view now puts the day switch, the arc and the greeting at the top, in the same places as on the
  reading (`_writingHeader`), the launch mark goes at once, and "Putting your day in words" joins after a
  second (so a fast server never flashes it). When the reading lands, the greeting stays put and the rest
  fades in under it. Coming back during the same visit moves nothing. Each arrival plays once (an arrival
  number, so the minute tick never replays it). With Reduce Motion everything appears at once. It adds
  about 300ms on a fast open and nothing when the server is slow.
- **One piece.** On a fresh start or a new day the whole reading arrives together. The line by line
  entrance (`FadeRise`) stays for the first reading after onboarding and for changing tab or person.
- **Midnight.** While the app is open, home checks the city's clock once a minute. At midnight it moves
  to the new day's Today, from the top, by itself (also under an open sheet). The same check keeps the greeting, headline and
  NOW in step with the clock.
- **Someone else's day** that is not on the phone yet shows "Putting their day in words" with "Back to your day"
  (`WritingTheirDay`). Before, the last reading stayed on screen for up to 30 seconds.
- **Left out on purpose:** a "settle" of the headline and jumping to the top after a gap (Hitesh did not
  notice either in the mockup, https://claude.ai/artifact/EpdG4uFjudAihTwJHBmHyT), spinners, haptics, sound.

**Notification ask** (`_NotifyAsk`, D30, revised 2 Dec 2026): never on the first visit, which is
about a good first impression. On a later visit it appears once the reader scrolls past "Now" to the
remedy divider, only on a day with something still ahead (not after the good hour), at most once per
session and twice in total, never on someone else's day, and never when the note is already on (`store.noteOn`,
1.0.0; before, turning it on from Settings did not stop the card). Honest copy until notifications
exist: "Daily notes are almost ready. Say yes and yours will start with your good hour, around 7am,
as soon as they switch on." On yes: "Thank you. We'll start your daily note as soon as it's ready."
In builds with the daily note (12) the card becomes "Want your good hour each day?" / "One short note
a day with your good hour. You choose when it comes." / "Yes, please" or "Not now", and people who
said yes to the old card get "Your daily note is ready" once.

**Someone else's day** uses the engine's `home_third` copy ("it isn't Richa", "the people around
them"), swapped in by `Reading.personalised` (since 1.0.0 in the good hour lines too; before, they could show a raw "{name}"); "How you feel" becomes "How Richa feels".

**Pull to refresh (1.0.3, `widgets/pull_refresh.dart`, `core/refresh_lines.dart`; why and all lines in
`docs/pair-view.md` section 4).** Pull Home down past the top (Yesterday, Today, Tomorrow, or someone's
day) and let go: the app checks for friends who joined, your readings on the server, a new day in your
city and, on someone's day, their day again. There is no Material spinner and, since 1.0.4, the page
itself never slides: the day switch stays still (`TopBandPhysics` stops the scroll at the top), the day
line stretches like a rubber band pinned at both screen edges and deepest under the dot ("Line B": a soft
belly with ends that leave their pins at an angle, `DayLine` in `widgets/starfield.dart`), and the
reading below rides down with the dot (`PullFollow`). At a corner (after 10pm, or midnight to sunrise)
the stretch point glides in to 18% from the edge. On release the line snaps straight back with one small
overshoot, never pausing; the dot then breathes in place while the check runs (at least 600ms). A quick
fling to the top gives the line the same springy stretch. Then one line takes the greeting's place for 5 to 6 seconds. Something that really changed comes
first ("Richa joined. Your hour together is ready.", "A new day has started. This is today's reading.",
"Can't connect right now. This is the reading you already have."). Otherwise readings never change, so
Sitara answers in two lines per visit: first "Still today's reading. It stays the same all day.", then a
pointer ("Tomorrow's reading is on the Tomorrow tab, whenever you want it."), which then stays for the rest
of the visit. The pair of lines depends on the moment (slower day, late, after midnight, Tomorrow,
Yesterday, someone's day), never on how often you pull; one count per visit across all screens; a pull
within 2 seconds does not move on. Why two: Hitesh wanted a small conversation, Grok warned that a new
line on every pull is a slot machine (G1). A light haptic tick at the pull threshold; screen readers hear
the line and get a Refresh action; Reduce Motion turns off the stretch and the breathing.

**Today's reveal after the greeting (1.0.4).** On a fresh open of Today the greeting arrives alone as the
launch mark fades, and the reading follows 300ms later (1.0.2). Until 1.0.4 the reading then appeared all
at once: on that path its `FadeRise` lines were marked `still`, so the one-line-at-a-time entrance that
Yesterday and Tomorrow have never showed on Today (Hitesh, 11 Dec 2026). Now `_AfterGreeting` wraps the
reading in `RevealAfter` (`widgets/common.dart`): while the arrival plays, each line waits until the
reading is visible (the launch fade plus the 300ms beat) and then rises in turn (headline, the line under
it, the hours); once that arrival has played, a rebuild shows everything in place. Tests:
`test/pull_band_test.dart`.

### 8.4 People and the friend loop (`features/people/`, v0.7.0)

`showDayForSheet`, the **People sheet**, titled "Your people" (1.0.5, approved by Hitesh 11 Dec 2026; before
that the title read "This day is for", a sentence that could not serve as the sheet's name, so screen and
name now match, `docs/SCREENS.md`): rows for you (labelled "You"), then each friend with an avatar and "Joined" or
"Added by you, only on this phone". Tapping a friend opens `FriendScreen`; Edit and a one-tap
remove (X) sit beside it. Below the people, **"Shown on your Today screen"** (6 Dec 2026): a switch per
person, at most two on (a third stays disabled until one is turned off). The first two people added
start on (`ProfileController.addPerson`; profiles saved before this get their first two switched on).
The line "Pick up to two people. Their shared hours appear under your reading." shows only with three
or more people (Hitesh: with one or two it is noise). Someone switched off is never named on the good
wish card either. The sheet scrolls when the list is long. Remove also calls `InviteService.forget`. The last row is "Add someone close" with the grey line "Partner, family or a friend" (4 Dec 2026), which matches the home card's "Add a partner, family or a friend".

**Adding** (`openDetailsForm(friendMode: true)`): name, date wheel, time starting as unknown with the
nudge "Don't know it? Ask <name>, or skip for now.", optional place of birth, and "Where is <name>
these days?" (default "Same city as you"). The note under it, since 1.0.4: "Their details are saved only
on this phone, just for you." plus, only without a birth time, "Once they join Sitara too, you'll see your
hour together." Until 1.0.4 it read "Only add someone who is happy for you to. ..."; Hitesh found any
"only if they agreed" gate negative and dropped it (11 Dec 2026), knowing it was the consent cover for
someone else's details; the residual risk is low because nothing is stored and no name is sent
(docs/voice-guide.md, "Adding someone"). Never say the details "stay" on the phone: they go, without a
name, to the `person` function to work out the day (v0.9.4). Save is
"See you two", which opens `FriendScreen`. `showProtectPrompt` (hidden until phase 2, see 8.5) offers sign-in once after the
second person.

**Their real day (v0.9.4, D100).** With the engine on, `PersonDays.of(person)` sends the person's
birth details and current city, never the name, to the `person` Edge Function, which returns their
yesterday, today and tomorrow (template wording in the third person, `{name}` filled in on the phone,
no remedies) and the hours you share, and stores nothing. Cached in memory per details and day. Before
this, an added person's day came from one of the five preview people: Hitesh added a friend in Pune
and saw "San Jose time" and a made-up "6 to 8pm" (5 Dec 2026). Only for people who agreed to the
consent line (`Engine.servesSelf`).

**Blank birthplace (fixed 6 Dec 2026, v0.9.6).** The place of birth is optional when you add someone,
but until this fix `PersonDays.of` returned nothing when it was blank, without ever calling the server,
and "You and Riya" showed its loading dots forever (Hitesh added Richa with no birthplace and no time,
6 Dec, 9:47am). Now `PersonDays.birthPlaceFor` uses, in order: their birthplace, where they live now,
your city. Without a birthplace the time is treated as unknown too. Trade-off: with no birth time the
place only sets the time zone the birth date is read in, so someone born in another country than they
live in now can come out a few hours off, which on days near a change can tip their Moon into the next
sign or star. It is an approximation; a line saying which place was used is proposed (not built yet).

**Never an endless wait (6 Dec 2026).** `FriendScreen` gives `sharedDayFor` at most 20 seconds and
catches every error. An empty answer or an error shows "We could not open your day with Riya right now.
Please try again in a moment." with Try again and Back. The reason is printed to the device log
(`Sitara you-two: ...`); the app-wide error plan is being written (see 18).

**Share sheet on iPhone (fixed 6 Dec 2026).** Every share (good wish, invite, today's card) passes
`sharePositionOrigin` (`lib/core/share_sheet.dart`). iOS 26 and later refuse to open the share sheet
without it, not only on iPad: on Richa's iPhone, Send on a good wish flickered "Getting it ready" and did
nothing, because share_plus 10 threw and the error was swallowed. Now a failure shows "Your phone's
share options did not open. Please try again." and logs `Sitara share (where): ...`. Upgrading
share_plus (13.x) is the longer-term fix.

**A close (×) on tall sheets (6 Dec 2026).** An iPhone has no back gesture for bottom sheets, and a sheet
that fills the screen leaves almost no dim strip to tap: on Richa's iPhone there was no way out of "Send a
good wish". `SheetClose` (`lib/widgets/common.dart`) puts a muted × at the top right of the tall sheets:
Send a good wish, the invite composer, the People sheet, Settings and the Coming soon (fake door) sheets.
Short sheets keep the drag handle and the dim strip.

**Invite card in link previews (6 Dec 2026).** The app uploads the card fine (Storage held
`h7dk8pzrsw6s.png`), but sitara.today looked for it with a HEAD request, which came back as not found, so
the preview fell back to the general image. v0.9.6 tried reading one byte with a GET instead; the live
site still showed the general image. **Since v0.9.7 (sitara-web PR 6)** the page never checks: its
`og:image` is always `https://sitara.today/i/CODE/card.png`, a small website route
(`functions/i/[code]/card.png.js`) that fetches the card from Storage when WhatsApp asks for the image
and hands back the general `og.png` if there is none. **Why:** the check ran at the moment the page was
made, a second or so after the upload, and any slow answer made it pick the general picture forever
(WhatsApp keeps a preview per link). Asking only when the image itself is fetched removes the race, and
the image comes from our own domain, which link previewers trust. Test with a fresh invite.

**Someone else's day on home (v0.9.4, Hitesh: "that context needs to change the available cards"):**
no remedy, no Ask Sitara, no "See your day with someone you love" or Coming soon card. At the bottom,
"Back to your day" ("Your own reading, from your own chart.") and "See someone else's day" ("Someone
you added, or add someone new."), under the one-time "Get Sitara" invite. Without their birth time a
card under the headline says "Without Riya's birth time, this is a rougher read. Ask Riya for it, and
the hours get sharper." with "Ask Riya" (the birth-time invite below) and "Add the birth time" (opens
their details). Someone who joined from your invite has no birth time on your phone (below), so their
day instead says "Riya's own hours use Riya's birth time, so only Riya sees those. You see the hour you
share." Today on someone's day also has "Send Riya a good wish" (8.6). The error state offers "Back
to your day".

**`FriendScreen`** ("You and Riya"): JOINED or ADDED BY YOU, `pairLine` (`content/pairs.dart`, by
element pair, warm or neutral, hard pairs say what each person brings, since build 31; "Different rhythms" before), Moon sign chips ("likely" when
unsure), then your hour or time together (the words for every state are in
`hourHeadFor` in `features/people/friend_screen.dart`, the rules and the why in `docs/pair-view.md`) from `sharedDayFor`: an exact good hour when the friend's time is known
or they joined, otherwise the first part of the day still ahead where neither feels low ("An easier
evening for you both."), or "Most of today is done. Check back tomorrow." Below: "Ask Riya" (only
without the exact hour), "See Riya's day", the `pair_deep` fake door, and "Only you can see this.
Riya isn't told unless you send the link." Pair scoring is mock until the engine lands.

**Invites: two stories, two messages** (`invite_compose.dart`, 6 Dec 2026, replacing the WhatsApp-only
draft). The app picks the message by where you tap:

1. **"Ask Riya"** (on `FriendScreen` or Riya's day, when Riya's birth time is missing): story
   `birth_time`. "Hi Riya, I've been using an app called Sitara that shows the best hours in each day. I
   added your birth date to find the hours that suit us both. For the exact hour it needs your birth
   time. Could you add it here? I won't see it. <link>". Riya's birth date and place (typed by you) go
   with the invite as `prefill`, so Riya only adds the time. The greeting uses the **first name only**
   (`InviteService.firstName`, v0.9.7): people type full names when adding someone, and "Hi Hitesh Rai
   Rajwania" read like a form letter (Hitesh, 6 Dec 2026). With no name it says "Hi there".
2. **"Find our hour"** (share menu): story `new`, for a friend not on your list. "I've been using
   Sitara, an app that shows the best hour in each day. My good hour today is 4:40 to 5:35pm. Want to
   find an hour that suits us both? Add your birth details here. I won't see your birth time. <link>".
   Stale-hour rule: today's hour if it has not ended, else tomorrow's ("My good hour tomorrow is..."),
   else the sentence is left out. When that friend joins, they are added to your list automatically.

Why two: Hitesh's review found the old draft ("Apparently we both have an easier evening") broke the
real story, which is "I added you without your birth time, and now I'm asking for it". The sheet
shows the message and a link preview card (`InviteCardImage`, 1.91:1: "OUR HOUR TODAY", your first name
and good hour, "You ?" with "needs your birth time" in story 1; nothing about the friend).
**Since v0.9.7** the card always tries to have an hour: when today's good hour is over and Tomorrow has
not been written yet (it is written only when its tab is tapped, D96), opening the sheet asks for
tomorrow exactly like tapping Tomorrow; the good hour arrives with the facts in about a second, the card
switches to "OUR HOUR TOMORROW" and the message says "My good hour tomorrow is...". Send waits at most
5 seconds for it. With no hour at all (offline, preview builds) the card reads "FIND OUR HOUR" / "The
hour that suits us both" (plus "Needs your birth time" in story 1). **Why:** on a fresh iPhone install at
7pm (6 Dec 2026) the card showed only "You ?", and the same picture became the WhatsApp preview.
`test/invite_card_test.dart` checks the three states. Send uploads
that card to Storage (`invite-cards/<code>.png`, best effort, 6 s) and opens the phone's own share
options with **text only**, because WhatsApp and Instagram may drop the text (and the link) when an
image is attached. The website serves the card as the preview image (13.3, website README). The link
is `https://sitara.today/i/CODE?f=FirstName&s=b|n` (`s` picks the preview's title). Never sends itself. One link works for both phones: the website sends
Android to Play with the invite in the referrer and iPhones to the App Store, or straight into the
app when it is already installed (13.3).

**Joining:** an invite reaches the app in one of three ways, and all three end up as the same
text, `invite=CODE&from=NAME`, in `LocalStore.pendingInvite` (the format the Play referrer always
used, so `InviteService.parse` reads every source the same way):

1. **The app is already installed and the link is tapped** (Android App Link, iPhone Universal
   Link). `main.dart` listens with the `app_links` package (`_watchInviteLinks`), turns the link into
   the raw form with `InviteService.fromLink`, and bumps `InviteService.linkArrived`. If you have
   finished onboarding, home hears that and asks for consent at once; if not, the intro shows it.
   Flutter's own deep-link router is switched off (`flutter_deeplinking_enabled` false on Android,
   `FlutterDeepLinkingEnabled` false on iOS) so the link is never treated as a screen route.
2. **Android, new install from the link:** on first launch `main.dart` reads the Play Install
   Referrer (unchanged).
3. **iPhone, new install from the link:** on first launch `main.dart` calls
   `InviteService.claim` (13.3), which asks `sitara.today/api/claim` whether this phone matches a
   recent tap. Silent, 3 seconds at most, and a miss just means no "<from> added you" line.

Only links of the exact shape `https://sitara.today/i/<code>` (or `www.`) with a code of 8 to 32
lowercase letters and digits are accepted; anything else is ignored. Names are decoded safely, so
"José" works (before 5 Dec 2026 any non-English letter in a name made the invite fail to read).

Then the intro (6 Dec 2026): for story `birth_time` it becomes the join screen, "FROM HITESH", "Hitesh
asked for your birth time", "Add your birth time, and Sitara finds the exact hour that suits you both
today. You also get your own good hours, every day.", "Hitesh won't see your birth time. Hitesh only
sees the hour you share." and the button "Add my birth time". The birth date and place arrive
pre-filled (`get_invite` returns `prefill`), and those steps say "From Hitesh's entry. You can change
it." Other invites show "Hitesh wants to find your shared hour" above "How is your day?". (The design's
"I don't know it" button was left out: the birth time step already has "I don't know".) After
onboarding, home's `_friendLoop` shows `showInviteConsent` once ("Share your hours with Hitesh?",
"Hitesh will see the hour you share each day. Hitesh won't see your birth time."). On yes,
`accept_invite` stores the friend's details for the inviter **without the birth time**
(`joinerDetails`), and the inviter is added on this phone as joined.

**Keeping the birth time private (6 Dec 2026).** Before, a joining friend's full details, birth time
included, were copied to the inviter's phone. The join screen now promises "Hitesh won't see your birth
time", so the time is no longer sent. The exact shared hour still works: for a joined friend the app
calls `person` with `link` (the invite code), and the server works out the shared hour from the
friend's own saved chart, returning only the hour (server API section 5). The inviter's view of the
friend's own day is the version without a birth time. People who joined before this change keep the
details already on the inviter's phone. If the server can't be reached it says "Couldn't connect just now" and adds nothing. The
inviter's app syncs `friend_links` on each open and turns the friend into JOINED with a snackbar.

There is no "paste an invite" option any more (removed 5 Dec 2026): tapping the link does the job
on both phones, and a hand-pasted link was a confusing extra step that few people would find.

**Server:** `supabase/0001_friend_links.sql` plus `0002_grants.sql` and `0003_delete_account.sql` (run each once in the Supabase SQL Editor; this project does not grant new tables to `authenticated` by default): tables
`invites` and `friend_links` with row-level security (each side reads only its own rows), plus
security-definer `get_invite` and `accept_invite`. Every call is best effort (`services/invites.dart`).

**Privacy:** details you add stay on the phone. Your own details go to the server only when you send
an invite; a friend's go only when they say yes. No contacts upload, no "friend is having a bad day",
no percentages, no streaks, no invite-to-unlock.

**"You and Riya" with substance (1.0.3, 11 Dec 2026; full detail in `docs/pair-view.md`).** Hitesh
found the pair view thin on 1.0.2 (25): one generic line, "An easier evening for you both", and no hour
after 8pm. Now: a Today / Tomorrow switch; **your hour together**, large, with what it suits for two
people ("Good for a slow meal, or a long talk with phones away.") and, when the friend lives elsewhere,
their own clock time; after the hour has passed it stays on Today as "Was 6 to 7pm" in grey with a "See
tomorrow's hour together" link (never a jump to Tomorrow, because people read the big time as today's);
**your day together** (Morning, Afternoon, Evening: "Easy for you both", "Even", "Slow for you both";
since 1.0.4 a repeat says "Still easy"); **good for you two** (2 to 3 lines) and **go easy on** (1 to 2
lines, pace and plans only, never a topic such as money or family, so no line can be quoted in an
argument; called "easier another day" until 1.0.4); and **Send this to Riya**, a card that reads as an
invitation ("6 to 7pm. Dinner?", meal words by the clock), never with anything to hold off on, signs or
birth details (since 1.0.4 as tall as its words, at least square, so no empty gap). Since 1.0.4 the top
of the screen has its own day line: the bindu at now, the hour together as a soft violet glow, and once
a day two hollow rings that meet in the glow (`widgets/pair_line.dart`, docs/pair-view.md 4b). All
pair lines had a plain-words pass with Fable's review (docs/pair-view.md, "The plain-words pass"). All the words come from the server (`engine/src/paircontent.ts`, via `person`'s
`shared[].words`), fit any pair (partner, parent, flatmate, friend; never assume you live together) and
are never split per person. Preview data (no engine) uses general stand-in lines.

**A joined friend's day shows your hour together (1.0.3).** Their birth time never reaches your phone, so
their day on your phone is worked out without it, and its "good window" differed from the good hour on
their own phone (Hitesh and Richa, 10 Dec). For a joined friend (`person.joined`, no time on this phone)
the hours block is replaced by `HourTogetherBlock` (your hour together, what it suits, "See your day
together"), with "Riya's own good hours need Riya's birth time, which stays on Riya's phone."

**Consent line (1.0.3).** The join sheet says "Hitesh will see your hour and your day together. Hitesh
won't see your birth time." (was "the hour you share each day"), because the day lines come from both
charts. The joiner's app sends `consent: 2` with its details; the server gives the day lines only to such
links, older links get the hour only. The server also stopped sending each person's own band per part.

**Pull to refresh and the join check on return (1.0.3).** A friend joining used to show only after
restarting the app: the join check (`_friendLoop`) ran only when Home first opened. It now also runs every
time the app comes back to the screen, silently unless someone joined ("Richa joined. Your hour together
is ready.", said under the day arc). Pull to refresh works on the pair view too; see 8.3, "Pull to refresh".

### 8.5 Settings and account (`features/settings/`, `services/auth.dart`)

**Settings rows, top to bottom:** Daily note, then YOUR DATA with Delete my data, then **About Sitara**
at the bottom (v0.9.6; Sound removed in v0.9.4; "Got an invite link?" removed with smart invites).
About Sitara (`showAboutSitara`) shows the version and opens Privacy policy, Terms, Contact us
(hello@sitara.today) and Licences (Flutter's licence page, with the GeoNames CC BY 4.0 credit at the
top). **Why:** a top-level Licences row looked odd to Hitesh and other apps don't do it; CC BY needs
the credit to exist, not to be prominent; and Settings lacked the privacy policy, contact and version
that people do expect. No social links in the app (website footer only, Hitesh 6 Dec 2026). The Daily note row reads "Daily note" with a small "COMING SOON" badge and "A short
note about your day, each day at 7am. Tap to change the time." (the time shown is the one picked; 5 Dec
2026, replacing "7am · starts once notes switch on", which Hitesh found unclear). Tapping opens the
time picker; the time is stored (`LocalStore.dailyNoteMinutes`) for when notes switch on (section 12).

`AuthService` (P4 accepted 2 Dec 2026): every install is an anonymous account, with optional
Google sign-in later so readings survive a new phone. Never say "nothing is lost".

**Hidden until phase 2 (Hitesh, 5 Dec 2026):** Google sign-in comes back with payments. The const
`kGoogleSignIn = false` in `settings_sheet.dart` hides the "Protect this if you change phones" row in
Settings and the one-time prompt after adding a second person (`showProtectPrompt`). Set it to true
when sign-in is built.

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

**A reinstall starts fresh (build 20, 8 Dec 2026).** Hitesh removed the app, installed it again and his day
was already there, even after clearing the app's data. The app has no device id. Android backs up every
app's data to the person's Google account unless the app says no, and puts it back on install; we had
never said no. Two things were wrong with that: birth details, the sign-in and the details of people you
added (which we say stay on the phone, D83) were going to Google's backup, and after Delete my data a
reinstall could bring the details back with an account that no longer existed, stuck on "We could not
open today's reading".

- **Backup is off on Android:** `allowBackup="false"` in `AndroidManifest.xml`, and
  `res/xml/no_backup.xml` for Android 12 and later (Google backup and moving to a new phone). Updating
  the app keeps everything; only removing it starts fresh.
- **The trade-off:** a new phone or a reinstall means entering your details again, and people you added
  do not come back, until Google sign-in is built (D51).
- **iPhone:** removing the app removes its data, so a reinstall already starts fresh. Restoring a whole
  iPhone from a backup can still bring the app's data back, added people included. Not changed in
  build 20, and read from the code, not tried on a device.
- **The account is gone** (an old backup came back, or we removed the account): the app clears the phone
  and opens the start screen. `services/account_gone.dart` reads the sign-in server's answers and acts only
  on "refresh_token_not_found" or "user_not_found". No connection, a busy server or any other error never
  clears anything.
- **Only the sign-in is lost** (the details are still on the phone, the new sign-in has no row): the app
  saves the details again under the new sign-in and opens the day (`Engine.ensureToday`). The old
  account's row stays on the server, because nobody can sign in to it any more. Friend links belong to
  the old account and do not move.
- **Also fixed here:** calls that needed a sign-in at the same moment each made an account (three were
  seen); they now share one. A day that arrived without the birth chart now fetches the chart instead of
  showing the error screen.

**Consent and storage timing.** The intro line now says birth details are kept in your private
account. That is true only once the engine's birth-details table and sync are live, so this build is
not for real users before then; the privacy policy goes live with that storage build. Until then birth
details still stay on the phone. Friends' details stay on the phone (D83).

**Data on the server:** see 10.2 and 11 (profiles and readings from the engine, D83). People added by hand stay on the phone.

**Settings rows today:** daily note time (becomes the four-state row of 12.2 with the daily note),
"Protect this if you change phones" (Google sign-in, pending), sound, reset
hints (debug), YOUR DATA, "Delete my data", and About Sitara (with Licences, v0.9.6).

### 8.6 The good wish and analytics (6 Dec 2026)

Full guides: `docs/good-wish.md` (the feature, its rules and every piece of code) and
`docs/analytics.md` (what Sitara counts). In short:

- **The good wish.** In Vedic tradition each hour of the day (a hora) belongs to a planet, and
  Jupiter's is the hour of blessings and generosity. About once a week, in the people space after your
  reading, a soft card says so, names someone you added (or nobody) and shows Jupiter's hour on its own
  row: "Remind me at 4:08pm" (a local reminder, `services/reminder.dart`) or, during the hour, "Send
  Riya a good wish"; "Not today" hides it. Sending is always possible from the share menu and from each
  person's day. The writing sheet (`showWishComposer`) offers three starters that fit the time of day,
  your own words, and a card preview; Send opens the phone's share options with the card (words
  printed on it) and the words as text. The engine writes the hour and the lines into Today
  (`home.wish`); the phone decides whether the card shows and who it names, so names never reach the
  server. Approved design: https://claude.ai/artifact/6EQYJjaEtfErMTNUYSin4p (Hitesh, 6 Dec 2026).
- **Analytics.** First-party usage counts: the app queues events (`services/analytics.dart`) and sends
  them to the `events` function, which keeps only whitelisted kinds and fields (never names, birth
  details or typed text). Report views live in the `analytics` schema (0009). Every event and why is in
  `docs/analytics.md`.
- **Where installs come from (v0.9.7, Hitesh: "which ad or channel brought each install").** On the first
  launch the app reads the Play install referrer (Android) or asks sitara.today which link this iPhone
  tapped in the last hour (iPhone), and sends one `install` event: how it arrived (invite, our link, ad
  campaign, store, unknown) and the channel labels from the link (for example `instagram`,
  `paid_social`, `dec-launch`). Never an invite's code or sender. `services/install_source.dart`;
  ads link to `https://sitara.today/get?utm_source=...&utm_medium=...&utm_campaign=...&utm_content=...`.
  The `notify` job now also counts notes sent and failed per day (`note_stats`), and the reports split
  by country using the city people picked. Views: `analytics.install_sources` (installs per channel and
  country, and how many finished onboarding, switched the note on and came back), `note_open_rate`,
  `countries` (SQL 0011; website SQL `0004_install_taps.sql`). Full guide: `docs/analytics.md` 6a.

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
start, end, text), `segments` (coarse Moon segments), `why` (reason id, title, text), `small_thing`
and `small_thing_after_dark` (id, planet, kind, text, why, day, until; replaced `remedies` and the
`remedy_*` lines on 5 Dec 2026), and the v0.5
layer: `theme`, `headlines` and `unders` (before, during, after), `tomorrow`, `parts`, `areas_now`,
`areas_evening`, `why_tagged`; plus `home_third` for someone else's day; older fields `during`
(line while inside the hour), `later` (headline and summary once it has passed). Every clock time in prose must exist in
`window_lines`.

Each of `home.parts` is `{id, name, range, start, end, feel, band, line}`. Use `band` (strong, good,
steady, careful, rough) for any logic, never the `feel` text. Since 5 Dec 2026, when a part would
repeat the label of the part before it, it reads "Still ..." instead ("Clear and bright", then "Still
clear and bright"), so the list never looks frozen; this is skipped when `parts_summary` is set. The
`refresh` stream sends the engine-only "facts" (tone, good hour, parts, night times) before the
written reading; they never change when the reading arrives (`docs/server-api.md`).

## 10. The reading engine

### 10.1 How a reading is made, in one page

The full guide, with the astrology explained from zero, is `docs/ENGINE.md`.
This is the summary a newcomer needs.

```
Birth details (date, time, place)          Where the person is today (city)
            |                                          |
   Step 1: Birth chart (once)                 Step 2: Day facts (per person per day)
   where the Moon, Sun and planets were       sunrise, the Moon's position, the 24 planetary
   at birth; dasha periods                    hours, windows to avoid, the person's daily star
            \__________________   ____________________/
                               v v
          Step 3: Rules (code, deterministic): score the day, pick the good hour,
                  choose what it suits, areas, theme, remedy -> a "DayBrief"
                               |
          Step 4: Writer: Claude Sonnet 5.5 rewrites the template's lines; a validator
                  checks every time and word; one retry; else the template stands
                               |
          The reading JSON (reading contract v0) the app shows
```

- **Steps 1 and 2 are astronomy**, done with **astronomy-engine 2.1.19** (MIT licence, free) plus our
  own Vedic layer (Lahiri ayanamsa, nakshatras, dashas, horas). Checked against the Swiss Ephemeris
  (the reference used by serious astrology software) on 53 birth charts: Moon within about 2
  arcseconds, 0 of 424 sign, nakshatra or pada differences; and on 35 reference days. Why our own
  engine (D61, 2 Dec 2026): provable accuracy, ₹0 per call instead of about ₹1,700 a month, birth
  data never goes to a third party, no AGPL or CHF 700 Swiss Ephemeris licence, and control over
  sunrise rules, polar cities, old Indian time zones (Bombay and Calcutta Time) and unknown birth
  times.
- **Step 3 is product judgement written as code.** It always gives the same brief for the same day,
  so it can be tested and backtested. Key tunings: a day reads as "slower" about 1 day in 7 (D80;
  the first draft made it 1 in 4, which is heavy for a soothing app); what the good hour suits comes
  from 99 hand-reviewed lines with time-of-day tags and no repeat within 7 days (D81).
- **Rules v2 (7 Dec 2026, the default) makes readings more personal.** v1 gave most people in a
  city the same few good hours and its Why this line wrongly claimed the hour's planet suited the
  Moon sign (it really tested the rising sign). v2 tests the hour's planet against both the Moon
  sign and the rising sign, adds the planet's strength at birth and the person's current dasha
  "chapter", breaks ties fairly per person, and adds the fast planets' transits counted from the
  birth Moon (Phaladeepika 26). Jupiter and Saturn count only a little, can never on their own make
  a day read as slower, and are never named as transits (no "Sade Sati"). A new "Your chapter" line
  appears under Why this, exact birth times only, only when the chapter planet rules the good hour
  or chose the small thing, at most every 3 days. Each reading also stores what v1 would have said
  (`shadow`, never shown) so the two can be compared with real feedback later. Same-city identical
  hours fell from 26 to 21 percent; slower days stay about 1 in 7 (14.5 percent). Old vs new for 24
  people: https://claude.ai/artifact/WaGtr4zTCi3zKzTjS1VvGF . Full detail: `docs/ENGINE.md`,
  "Rules v2". Guna milan (couple matching) and Ashtakavarga are built and tested in `engine/src`
  but not used by any reading yet.
- **Step 4 is the only AI.** It may only rephrase; it never chooses a fact, time or remedy. Claude
  Sonnet 5.5 was chosen over the cheaper Haiku 5.5 after two blind tests judged by Hitesh (24 and 27
  of 35 days; it also broke fewer rules) (D82). The prompt never sees a name, birth details or an
  account id (since 5 Dec 2026), only the day's facts. Every reading records a `writer` field (model, attempts, fallback,
  problems, tokens) for monitoring.
- **The engine is reusable.** `engine/` imports nothing from the app; the calculation files import
  nothing Sitara specific, so another app can take steps 1 and 2 alone (Hitesh's requirement, 4 Dec).

**Costs:** calculation ₹0. Writer about $0.009 per reading: about ₹16,500 a month at 500 daily users,
about ₹8,300 with the nightly Batch API (which the server uses). D82 sets a review when the writer
bill passes about ₹10,000 a month (roughly 600 users), with a fresh blind test before any switch.

### 10.2 The app wired to the real engine (v0.9.0, branch `app-engine`, 4 Dec 2026)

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
2. **Refresh** (v0.9.3 contract, `docs/server-api.md`): a POST to the `refresh` Edge Function with
   `{day: "today" | "tomorrow", source: "open" | "tab" | "edit" | "note_tap", stream: true, wait_ms}`.
   The app calls the function URL with plain `http` and the session token, not `functions.invoke`,
   because the Supabase client waits for the whole answer and the point is to read it as it comes.
   The answer is one JSON object per line: `{"type":"facts", date, facts}` at once (only when the day
   is being written), then `{"type":"reading", date, status, reading}`, 5 to 15 seconds later if the
   AI writer runs, at once if the day already existed. Facts live only in memory
   (`Engine.facts`); the reading is stored like a pulled one. If the answer has no reading (an older
   server), a pull follows. One refresh per day at a time; a second call for the same day joins it.
   Timeout 75 seconds. Plain `http` does not renew the sign-in the way the Supabase client does,
   so the app renews an expired session token first (after hours idle the server answered 401).
   When it is called:
   - **every open** (cold start, and coming back to the app, at most once a minute;
     `Engine.opened()`): `source: "open"`. This is also how the server knows who is active. It
     answers at once when today exists;
   - **Tomorrow tapped** with no reading on the phone: `day: "tomorrow", source: "tab"`;
   - **own details edited**: `source: "edit"`; the server drops today and later days and rewrites;
   - **a daily note tapped**: `source: "note_tap"` (for when notes are switched on).
   `wait_ms` is how long the last open waited for its reading, sent once with the next call so the
   server can log it. All other logging is on the server (`engine_events`); the app writes none.
3. **Pull**: reads the chart and `readings` for the phone's date plus or minus two days, and keeps
   both on the phone (`LocalStore.engineCache`), so the day opens at once and works offline.

**Where it shows up:**
- `MockRepository` serves the persona id `Engine.me` from the engine; every other id is still a
  preview persona, with dates clamped into the mock week. People added by hand are saved only on the
  phone (D62) and get their real day from `person` (8.4). `DailyContext` for the real day is made from the reading: sunrise is the start of the
  Morning part, the city is the saved current city. Nothing else in it is read by the screens.
- **Dates:** "today" is the city's date, worked out from the UTC offset written in the newest
  reading's own times (never the phone's zone). Yesterday, Today and Tomorrow are always tappable.
  Yesterday with no reading says why (8.3); Tomorrow with no reading is written on the tap. Coming
  back to the app on a new day in the city opens on Today.
- **Onboarding order changes** with the engine on, because the Moon sign needs the birth place:
  name, date, Sun sign, birth time, birth place, current location, a short wait ("Finding your Moon
  sign", with "Try again" if offline), Moon sign, reveal. Tapping Continue under the consent line on
  the birth date screen (Begin on the intro before 1.0.5) stores `consent_at`. The wait saves the profile, starts `refresh` and polls only for the chart, so
  the reading keeps being written during the Moon sign and the reveal.
- **Home:** if the day is not on the phone, it shows "Writing your day" (or "Writing tomorrow") and
  then the engine's facts while the words are written (8.3); on failure, the error line plus "Try
  again", and "Back to today" when on Tomorrow. On a normal open it tells the server, pulls quietly
  in the background and reloads if anything changed (tomorrow arrived, a day was rewritten). The debug persona bar is hidden for the real day.
- **Editing your own details** saves them and rewrites the day ("Saved. Sitara is writing your day
  again."); the server clears the old chart when birth details change.
- **People who set up Sitara on an older build** (details on the phone only) see a one-time sheet,
  "Your day, from your own chart", with the same consent sentence as the intro and Continue or "Not
  now". Not now keeps the preview day and asks again on a later open.
- **Invites** never carry `me`: the inviter's details go with a preview persona, because the friend's
  phone cannot read someone else's server reading.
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

### 10.3 Where the engine runs (server)

All on Supabase (details, SQL and secrets in 11). Since 5 Dec 2026 the rule is **write on open,
never rewrite** (Hitesh): a reading is written once, the first time it is needed, and never changes
after that, because someone who read tomorrow tonight must see the same words tomorrow. Nothing is
written for people who do not open the app.
- `refresh` (called by the app on every open, on a daily note tap, on a Tomorrow tab tap and after an
  edit): writes the asked-for day with a live call only if it has no reading yet. The engine's facts
  (good hour, day-part labels, times) come back at once as the first line of a stream, and the
  written reading follows in about 5 to 15 seconds. After a birth-details or city edit, today's and
  later readings are deleted and written again (the only exception to "never changes"). It also
  records the open (`last_open_at`) and a usage event (`engine_events`).
- `nightly` (hourly): for people whose city has just reached 6pm and who opened in the last 3 days
  (or 7 with the daily note on), sends tomorrow to Claude as one Message Batch at half price, unless
  tomorrow already exists. Nothing is shown until the answer is checked.
- `collect` (every 15 minutes): checks finished batch answers against their templates and saves them
  only if the day still has no reading (first write wins), retries live up to 10 failures per run,
  records tokens and cost in `engine_runs`, and emails alerts.
- The writer's system prompt is cached (about 50 percent cheaper per cached call). Estimated cost for
  100 installs over a month: about ₹550, against ₹1,350 for writing everyone's day every night.
- `person` (called by the app for someone added by hand, D100, 5 Dec 2026): the app sends their birth
  details without a name; the function returns their yesterday, today and tomorrow in third person
  (template wording, no AI, no cost) and the hour they share with you, and stores nothing. The exact
  shared hour needs their birth time; without it, the parts of the day easy for both come back.
  Contract: `docs/server-api.md` section 5; how the shared hour is chosen: `docs/ENGINE.md` section 11.

Every time zone reaches 6pm on a whole or half UTC hour, so one hourly job covers the world. Times
always come from the person's current city, never the phone. Day parts carry a `band` for app logic,
and a part with the same label as the one before it reads "Still ..." (9.2).

**Deployed and smoke-tested on 4 Dec 2026** from the Mac worktree `~/Projects/sitara-engine`: SQL
0003 to 0006 run, secrets and vault set, pg_cron on, a test reading written by Sonnet in one attempt.
One small fix (commit `6eede40`, AI-written readings labelled in the `generator` field) is pushed
but not yet redeployed.

### 10.4 The four fixes (D84 to D87, decided 4 Dec 2026, live 5 Dec 2026)

Found by Hitesh on his own phone with v0.9.0. Built on both sides: server functions v3 (commit
`1b45675`, deployed and smoke-tested 5 Dec 2026) and app v0.9.1. Neither costs extra API calls except the first-day reading.

| Fix | Problem it solves | What changes | Where |
| --- | --- | --- | --- |
| **D84 First-day Yesterday** | A new user tapped Yesterday and found nothing; the server contract said new users have no yesterday | When `refresh` first computes a chart it also writes yesterday's reading (about $0.009 per new user). The app shows a calm offline line if it is missing (8.3). Since build 24 the Yesterday tab asks the server for it and, on day one, waits up to 30 seconds while it is written, because the backfill lands after today's answer and the phone used not to look again (8.3) | Engine `refresh`; app `Engine.ensureYesterday`, `_NoYesterdayView` |
| **D85 Labels match contents** | Part labels followed only the slow Moon score, so the part holding the good hour was labelled Even or lower 65% of the time and the part holding the stuck stretch said Easy or Clear 28% of the time | Good hour part at least "Easy"; stuck-stretch part never above "Even", "A slow patch" when otherwise even | Engine rules (part bands) and template lines |
| **D86 "Even all day"** | All three parts had the same label on 57% of days with a known birth time and 100% with an unknown one | One "Even all day" line instead of three repeats; the part lines carry the difference | Engine reading JSON plus app rendering |
| **D87 Stuck-stretch copy** | "No fresh starts. No big decisions." read as a ban on the whole day though it covered about 80 minutes | "Better to hold fresh starts and big decisions until after." | Engine template and validator allow-list |

**Investigated 4 Dec night (recheck on testers):** Hitesh's v0.9.0 screen showed Saturday's good hour as
12:25 to 1:20pm while the engine, run by hand for his details with Jaipur as the city, gave 6:39pm.
The likely cause is the current city (he lives in Pune) or a preview reading still being shown; the
engine thread is checking his server rows. Treat any mismatch between the screen and the engine as
a bug until explained.

### 10.5 The mock engine (preview data)

**What replaced it.** The production engine (10.1 to 10.3) now does for real what this mock imitates:
our own calculations (D61), a deterministic rules layer, an AI writer (Claude Sonnet, D82, chosen
over cheaper models in blind tests) that only phrases facts the rules chose, a validator, and a
template fallback. The mock stays for previews, tests and screenshots (`SITARA_SYNC=false`).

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
7. **Slow patch** (the app's "Leave empty" row until 1.0.2): rahu kaal, only if after 07:30 and not overlapping the best hour.
8. **Unknown birth time:** no tara, one segment, the hour widens to a two-hour window on round hours,
   the birth time note appears on the first day only.
9. **Copy:** templates in `make()` follow the voice guide (headline angles: second hard day, heavy
   start, strong until, slower day, strong, good, ordinary). Why has three plain reasons. The small
   thing is picked in `smallthing.ts` (14-day no-repeat, mantra rules, daylight-only items).

Run it after any change to mocks or templates, then `flutter test` (which checks every reading
parses, has at most 3 areas, 0 or 3 chapters, and that the push and headline share the hour).

### 10.6 Reading lines v2: one story per reading (live 17 Dec 2026, PR 25)

**The problem.** On 15 and 16 Dec 2026 Hitesh's reading said "Today leans towards money" under the
headline, while a row below said "Money · hold back", and nothing else mentioned money. People also read
"leans towards money" as money coming in. Measured over 9,000 template readings, the day's area showed up
as a row on only half of days, and pointed the same way as the line under the headline 85% of the time.
A reading that contradicts itself reads as random, and random is not worth opening on a second day.

**The misread test (Hitesh, 15 Dec 2026).** Every line must: (1) not read as something that will happen
to you (say what the day *suits*, never what it brings); (2) name something you can do today; (3) point one
way, the same way as the line under the headline; (4) make sense read cold by someone who has never
opened the app.

**The chain.** A reading is one story, top to bottom: the headline (how the day feels and its best
hour); the line under it (the day's area, such as people, work or money, and its direction: good or hold
back); the part of the day holding the good hour names the same area with a time; the first row in What
moved today is that area, same direction, with an action label ("Money · only what you need"); nothing
else pulls against it. The AI writer (writer v6) receives the direction and the good-hour words, and the
validator rejects drafts that drop them, call a hold-back area good, or use a banned phrase. After: 100% on
every measure above, `engine/test/coherence.test.ts` checks 120 readings on every test run.

**Fable's copy audit.** Before it went live, Claude Fable proofread every line; Hitesh approved the list
on 17 Dec 2026, 12:06am IST. The approved before-and-after list is the Claude Doc "Reading lines v2"
(https://claude.ai/artifact/YMG8Ed5C5qmh5Gn34fdNwd); the reasoning is in
`docs/review/reading-lines-2026-12-17.md`.

**Where it runs, and the deploy rule.** Deployed 17 Dec 2026 about 12:40am IST and again at 2:12am IST
with the audit fixes: refresh v19, person v15, nightly v18, collect v18, from a local merge of PR 25's
branch (`claude/project-thread-sq6wv1`) with the 1.0.5 branch, so `person` keeps its 1.0.5 friend-link
change. No app build needed. PR 25 was merged to `main` on 17 Dec 2026 (8:40pm IST, merge 037afdb); the engine
and function source on `main` is identical to what was deployed (checked file by file), so `main` is safe to
deploy from again. Rollback: refresh, nightly and collect from `main` 3fe4e7d, person from the
1.0.5 code. One app follow-up is not built yet: the app's own `Band.label` still says "Even" in the pair
view.

## 11. Backend: Supabase, server functions, secrets

Supabase (a hosted Postgres database with accounts, row-level security, Deno "Edge Functions" and the
pg_cron scheduler) is the only backend. Project `kjnpvzagetqrtottsiql`, region Mumbai,
https://kjnpvzagetqrtottsiql.supabase.co. Free tier while building; move to Pro ($25 a month) before
real users, for backups and no pausing.

**Network calls the app makes:** Supabase (auth, tables, functions), WhatsApp and the Play or App Store (invites), "Read more" pages on sitara.today, and
Firebase once the daily note ships. Nothing else.

### 11.1 Status of every piece

| Piece | What | Status (17 Dec 2026) |
| --- | --- | --- |
| Accounts | Invisible anonymous account per install (D47); Google sign-in to survive a new phone later (D51) | **Live**; Google sign-in hidden until Phase 2 |
| Friend loop | `invites`, `friend_links`, RPCs `get_invite`, `accept_invite` (re-join without duplicates since SQL 0012) | **Live** |
| Engine storage | `profiles`, `readings`, `reading_memory`, `engine_runs`, `alerts_sent` | **Live** (D83) |
| Engine functions | `refresh` (write on open), `nightly`, `collect` | **Live**: refresh v19, nightly v18, collect v18 (17 Dec 2026, from PR 25 merged with 1.0.5; 10.6) |
| Alerts | Email via Resend when writing fails silently | **Live** |
| Delete my data | `delete_my_account()` deletes the auth user; every table cascades | **Live** |
| Delete unopened accounts | `delete_unopened_accounts()`, daily cron `sitara-unopened-accounts` at 03:40 UTC: an account not opened for 12 months (or never opened and older than 12 months) is deleted, and every table cascades (SQL 0012, Hitesh 12 Dec 2026). The privacy policy says so | **Live** since 16 Dec 2026 |
| Daily note | `push_devices` (with `note_mode`: a set time or the good hour, 1.0.5), `save_push_device`, `notify` function, `sitara-notify` cron | **Live**: notify v6 |
| iPhone invite matching | `invite_taps` (website repo) | **Live** (13.3) |
| Added people's days and shared hour | `person` function: an added person's real days and the shared hour from both real charts, stored nowhere (D100); `link_gone` when a joined friend deletes their data (1.0.5) | **Live**: person v15 |
| Payments | Receipt verification function, ownership table (D74) | Phase 2 |
| Analytics | First-party usage events: `events` function (whitelist), `engine_events.props`, report views in schema `analytics`, `invites.taps` (`docs/analytics.md`); setup events sent as they happen, only after consent (1.0.5) | **Live**: events v8 |
| Good wish | `home.wish` written into Today by the engine; `profiles.wish_seen` no-repeat memory (`docs/good-wish.md`) | **Live** |

### 11.2 SQL migrations and the order to run them

This project grants nothing on new tables by default, so every migration carries its own grants. Run
each once in the Supabase SQL Editor, in this order:

| File | Repo / branch | What | Run? |
| --- | --- | --- | --- |
| `supabase/0001_friend_links.sql` | sitara, main | Friend loop tables and RPCs, RLS | Yes |
| `supabase/0002_grants.sql` | sitara, main | Grants for the friend loop to `authenticated` | Yes |
| `supabase/0003_delete_account.sql` | sitara, main | `delete_my_account()` | Yes |
| `supabase/0004_engine.sql` | sitara, engine-v1 | Engine tables, RLS, column grants, trigger that clears the chart when birth details change | Yes |
| `supabase/0005_schedules.sql` | sitara, engine-v1 | pg_cron: `nightly` hourly at :05, `collect` every 15 min | Yes |
| `supabase/0006_server_grants.sql` | sitara, engine-v1 | Grants for `service_role` (found missing in the smoke test) | Yes |
| `supabase/0007_push.sql` | sitara, daily note branch | Push devices and the `sitara-notify` job | Not yet |
| `supabase/0008_on_open.sql` | sitara, `claude/engine-on-open` | Write on open: `profiles.last_open_at` and `notes_on`, `engine_events`, `pending_readings`. Independent of 0007; run before deploying the 5 Dec functions | Not yet |
| `supabase/0003_invite_taps.sql` | **sitara-web**, PR #1 | iPhone invite tap matching | Yes (5 Dec 2026) |
| `supabase/0009_analytics.sql` | sitara, `claude/project-thread-c7xj4i` | Analytics (new `engine_events` kinds + `props`, report views in schema `analytics`), `profiles.wish_seen` for the good wish, `invites.taps` + `invites.story` + `count_invite_tap` (and a `record_invite_tap` that counts), Storage bucket `invite-cards` for invite link previews. Run after 0008 and the website's 0003, before deploying `events` | Yes (6 Dec 2026) |
| `supabase/0010_errors.sql` | sitara, `claude/error-states-*` (v0.9.6) | Error plan: `ops_events` (failures, no account id, 90 days), `app_config` (min app versions, usage limits; the app may read it), `ops_usage()`, view `analytics.errors`, daily clean-up job `sitara-ops-clean`. Run before deploying the v0.9.6 functions | Yes (6 Dec 2026) |
| `supabase/0011_install_source.sql` | sitara, `claude/final-fixes-*` (v0.9.7) | Where installs come from: event kind `install`; `note_stats` (daily note totals per day and platform, no account id) with `count_notes()`; `analytics.tz_country` (time zone to country, from the app's GeoNames list); views `analytics.install_sources`, `note_open_rate`, `countries`. Run before deploying the v0.9.7 functions. Its website partner is sitara-web `supabase/0004_install_taps.sql` (iPhone /get taps) | Yes (6 Dec 2026, with RLS on `analytics.tz_country`; website 0004 too) |

Note the website's `0003_invite_taps.sql` shares a number with the app's `0003_delete_account.sql`
but lives in another repo; both go into the same database.

**Rule for any new table holding a person's data:** reference `auth.users (id) on delete cascade`,
so the one `delete_my_account()` call keeps deleting everything, and turn row-level security on.

### 11.3 Tables (engine, D83)

| Table | One row per | Holds | Who can read or write |
| --- | --- | --- | --- |
| `profiles` | person | first name, birth details (date, time or range or unknown, place with IANA zone), current city, consent time, the computed chart; since 5 Dec `notes_on` (daily note on) and `last_open_at` (last open, server only) | The person reads and sets their own columns and `notes_on`; only the server writes the chart and `last_open_at` |
| `readings` | person and date | the reading JSON (reading contract v0), status `template` or `written`, writer record | The person reads; only the server writes |
| `reading_memory` | person and date | good hour line and rotating lines shown that day, for the 7-day no-repeat rules | Server only |
| `engine_runs` | nightly batch | batch id, counts, tokens (including cache), cost in US dollars | Server only (monitoring) |
| `engine_events` | usage event | open, note tap, Tomorrow tab tap, edit or wait (server); since 6 Dec also the app's whitelisted events (`props` JSON: counts and choices, never names or typed text; `docs/analytics.md`) | Server only |
| `pending_readings` | batch request | the template each batch request was built from, until `collect` checks the answer | Server only |
| `alerts_sent` | problem and day | so each alert emails at most once a day | Server only |
| `ops_events` | failure (v0.9.6) | what failed, where, app version and platform, seconds waited; from the app (`app_error`) or a server function. **No account id, ever** (error plan decision 1); deleted after 90 days | Server only |
| `note_stats` | daily totals (v0.9.7) | per UTC day and platform: daily notes sent, failed, phone gone, reading not ready. No account id | Server only |
| `app_config` | setting (v0.9.6) | `min_version_android`, `min_version_ios`, `limit_db_bytes`, `limit_storage_bytes`; change values in the SQL Editor | Anyone may read; only the SQL Editor writes |

The prompt sent to the AI writer contains only the day's facts and draft lines: no name, no birth
details, no account id (since 5 Dec 2026, commit `621ea5b`). Night batches use random request ids; the
id-to-person map stays in `pending_readings` on the server. The validator also rejects any output containing the person's
first name, as a guard. People a user adds by hand are never stored on the server (D62); their day is worked out by `person` from details sent without a name, and nothing is saved (D100).

### 11.4 Secrets and where they live

| Secret | Where | Notes |
| --- | --- | --- |
| `ANTHROPIC_API_KEY` | Supabase, Edge Functions, Secrets | Production key named `sitara-production`, no expiry. The 30-day test key (`SITARA_ANTHROPIC_KEY` in the cloud dev environment) is separate and is to be deleted when testing ends |
| `CRON_SECRET` | Supabase secrets and the database vault (`cron_secret`) | pg_cron sends it; scheduled functions check it |
| `project_url` | Database vault | Used by the cron jobs |
| `RESEND_API_KEY`, `ALERT_EMAIL` | Supabase secrets | Sending-only key; alerts go to hello@sitara.today |
| `FCM_SERVICE_ACCOUNT` | Supabase secrets (to add) | Firebase service account JSON for the daily note; backup copy at `~/.sitara/firebase-service-account.json` |
| Supabase publishable key | `app/config/supabase.json` | Safe in the app; still gitignored |
| Play upload key | `~/.sitara/sitara-upload.jks` + `key.properties` on the Mac | Back up offline (6) |
| Website `SUPABASE_SERVICE_ROLE_KEY`, `TAP_SALT` | Cloudflare Pages env (to add) | For the iPhone invite match (13.3) |

Never commit a secret, never paste one into chat, never put the service-role key in the app.

### 11.5 Alerts

The writer falls back to the template silently, so a revoked key, an empty balance or an outage
would otherwise go unnoticed. `collect` checks every 15 minutes and emails hello@sitara.today (at
most once per problem per day): `batch_failed`, `batch_slow` (over 6 hours), `fallback_rate` (over
10% of the last day's readings kept the template), `nothing_written` (no AI reading in 26 hours),
`api_error` (key, billing or server errors). Since v0.9.6 (error plan) also: `server_errors` (5 or
more server failures in 15 minutes), `app_error_<code>` (20 or more of one app error in an hour),
`slow_write` (5 or more readings in an hour hit the 10-second template fallback), `usage_database`
and `usage_storage` (80% of the limits in `app_config`), and `push_failed` now fires at more than 10%
of a notify run. Supabase bandwidth cannot be read from SQL, so watch it on the dashboard. Cost ₹0 on Resend's free tier. Resend sends from a
`send` subdomain of sitara.today so the existing Cloudflare email forwarding is untouched.

### 11.6 Deploying server changes

Needs the Supabase CLI and a login, so it runs on Hitesh's Mac (through a Remote Control session when
he says go): `sh engine/scripts/sync_supabase.sh` (copies `engine/src` into the functions), then
`supabase functions deploy refresh --import-map supabase/functions/import_map.json --project-ref kjnpvzagetqrtottsiql`,
and the same for `person` and `events` (JWT on, like refresh), and for `nightly`, `collect` and `notify` with `--no-verify-jwt` (they check the cron secret instead).
Full first-time steps: `docs/ENGINE.md` section 11, step 5.

Deploy every function from `main`. (For a few hours on 17 Dec 2026 the live server ran code from the open PR 25; it was merged that evening, so `main` and the server match again; 10.6.)


### 11.7 When things go wrong (error plan, v0.9.6, decided by Hitesh 6 Dec 2026)

Plan and decisions: https://claude.ai/artifact/VTrcW3fVdovEnij5DRpB7a . The rule: every fault ends
on a calm screen that still gives the person something, never an endless spinner, and every fault
leaves a trace we can read, without personal details. On 6 Dec 2026 two bugs (someone's day loading
forever, Send doing nothing on an iPhone) left no trace at all; this is why it exists.

**What the person sees.**

| Fault | What happens | Where in code |
| --- | --- | --- |
| AI writer fails (no credit, key, outage, failed checks) | Template wording, nothing else different; `api_error` email | `writer/writer.ts`, `_shared/common.ts` `writeLive` |
| AI writer slow | Facts show at once. After 10 s the writing view adds "Still finding the right words." At 10 s after the facts the server stops waiting, saves and sends the template, and that day stays in template wording (a reading never changes once seen). Measured 6 Dec: the writer takes 1.9 to 2.6 s, so this trips only in an outage | `WRITE_LIMIT_MS` in `_shared/common.ts`; `_SlowLine` in `home_screen.dart` |
| No connection, today already on the phone | The reading shows, with "Offline. Showing what you saw earlier." under the date | `Engine.trouble`, home date header |
| No connection, nothing on the phone | "No connection right now. Your reading will be here as soon as you are back online." It tries again by itself every 20 s and on Try again | `_onTrouble` in `home_screen.dart` |
| Server error | "We could not open today's reading. Please try again in a moment." with Try again | home error view |
| Someone's day fails | 20 s limit, then "We could not open your day with X right now..." with Try again and Back | `friend_screen.dart` `_guarded` |
| Saving edited details fails | "We could not save that just now. Your details are safe on this phone, and we will try again." The next open saves again | `Engine.saveFailed`, `_onSaveFailed` |
| Share sheet fails | "Your phone's share options did not open. Please try again." | `core/share_sheet.dart` |
| App older than the server allows | A card pinned at the bottom of Home: "A new version of Sitara is ready. Update to keep your readings coming." with Update (opens sitara.today/get, which picks the right store). The reading stays readable | `services/version_gate.dart`, `app_config` |

Never shown: an AI failure (the template covers it), a missed daily note, a missing invite picture.

**What we record.** The phone sends `app_error` events (`Analytics.error(where, code)`) through the
usual events queue: a place and a code from fixed lists (`APP_ERROR_WHERE`, `APP_ERROR_CODES` in
`engine/src/server/events.ts`), app version, platform, the OS major number and seconds waited. Never
an error message (it could quote a name or a place). The `events` function stores them in
`ops_events` **without the account id** (decision 1: not linked; App Store label "Other Diagnostic
Data, not linked"). Server functions record their own failures with `opsEvent()`: `slow_write`,
`server_error`, `person_failed` (no detail at all, because that function handles birth details),
`writer_api_error`, `writer_failed_checks`, `note_failed`. Read it all in `analytics.errors`.

**Raising the minimum version.** Only after the new build is live in the store, and only when old
builds would break: `update app_config set value = '0.9.6' where key = 'min_version_android';` (and
`min_version_ios`). Crash reporting (Crashlytics) is decision 2: later; Play Console and App Store
Connect crash reports cover crashes for now.

**Hitesh's steps for v0.9.6 (all done 6 Dec 2026):** run `0010_errors.sql` (done; cron job 5 is
`sitara-ops-clean`), say "deploy" (done: refresh v9, person v4, events v2, notify v2, collect v8,
nightly v8, all from commit f70cb9f), approve the privacy line ("If something goes wrong, the app sends a short error report
(what failed and the app version, never your details), kept for 90 days."), and in Play Console Data
safety add App info and performance > Diagnostics (collected, not shared, not linked) (done and
submitted). The privacy line sits on sitara-web branch `claude/privacy-goodwish-*` and goes live when
the build reaches the stores.

**Lesson (6 Dec 2026): redeploy every function after a shared change.** Each Supabase function is
bundled with its own copy of `engine/src` and `supabase/functions/_shared` at deploy time. A change to
either reaches a function only when that function is deployed again, so deploy all of them, the
night batch (`nightly`) included, or it keeps writing with old code.

## 12. The daily note (push notifications)

**What it is.** Once a day, at a time the person picks (7am unless they change it) or, since 1.0.5,
as that day's good hour starts (7am when the hour starts before 7am or from 9pm), Sitara sends one
short notification with that day's good hour, for example "An ordinary day. 8:22am is a good hour
for getting moving on something." It is the main habit loop behind the launch targets (D5:
notification opt-in above 60%, day-7 retention above 25%, day-30 above 10%). Sitara is not a
morning app; 7am is only the default.

**1.0.5 (15 Dec 2026):** the ask comes once, at the end of the first reading, with "When my good
hour starts" (default), "At a time I pick" and "Not now"; the time sheet offers both; the server keeps
the choice in `push_devices.note_mode` (SQL 0012) and `notify` sends at the hour's start. Rules, copy
and the why: `docs/daily-note.md` sections 2, 3 and 5.

**Status (5 Dec 2026):** built and tested on branch `claude/project-thread-dt3xqp` (rebased on
`main` at v0.9.2), decided as D88 (the push design) and D89 (the tone). Hitesh finished the Firebase
side on 5 Dec (project, both apps, APNs key, service account, Supabase secret; 12.6 steps 1 to 6).
Still to do before it works: fill `app/config/firebase.json`, run `0007_push.sql`, deploy `notify`,
then a real-phone test. The full page, with every file and the setup steps, is `docs/daily-note.md`;
this section is its summary. Mockup:
`design/mockups/daily-note.html` (4.5), published at https://claude.ai/artifact/X1LmauiwV7cXxruEDZEJya.

### 12.1 Product rules, and why

| Rule | Why |
| --- | --- |
| Ask once, at the end of the first reading: on Today, when the reader reaches the remedy (1.0.5, Hitesh 15 Dec 2026; until then: never on the first visit, twice ever, D30) | The ask still follows a whole reading (G1). Waiting for a second visit missed nearly everyone: 0 of about 25 real users came back on a second day, and the note is what brings people back |
| The phone's own permission prompt appears only right after the person taps "Yes, please" | Android 13 and later let an app show the system prompt only twice in its life, and a cold "Allow notifications?" is mostly declined |
| After "Allow": one line, "Your note comes at 7am each day." with "Change" | Most people keep defaults; one fewer step |
| One note a day at a fixed time. No "just before my good hour" mode yet | A fixed time is the easier habit and the simpler test. The other mode can reuse the same plumbing if testers ask |
| Times are in the person's profile city, in 15-minute steps | Hard rule: never the phone's zone. Quarter hours cover every real zone, including +5:30 and +5:45 |
| Sitara's own soft bowl tone, about one second, no vibration (D89) | A silent note goes unseen, the default ping is jarring. D32 (sound off by default) is about sound inside the app, not the note |
| People who said yes to the old "almost ready" card get "Your daily note is ready" once | Their yes was to a promise; the phone still needs its own prompt |
| No iPhone "provisional" (quiet) notifications | They skip the ask but land silently in Notification Centre, where almost nobody sees them |

### 12.2 What the person sees

1. **The ask card** (`_NotifyAsk` on home): "Want your good hour each day?" / "One short note a
   day, at a time you choose. Like this:" / a sample note / "Yes, please" or "Not now". Since v0.9.6
   the sample previews **tomorrow's** note ("Tomorrow's good hour is 4:06pm. Good for doing
   something active with someone.", `tomorrowNoteText`), because repeating today's line, which the
   person had just read, gave no reason to say yes. The time picker sheet still shows today's line. Builds
   without Firebase keep the older honest copy ("Daily notes are almost ready...").
2. **The phone's prompt** (Android 13+ and iPhone; older Android allows by default).
3. **Confirmation:** "Your note comes at 7am each day." with "Change", or, if declined, "No problem.
   You can turn it on in Settings any time."
4. **The time sheet** (`features/settings/note_time_sheet.dart`): "Your daily note", a one-line
   explanation ("Once a day, a short note with your good hour, so you know when the day is easiest.
   It looks like this:"), the sample note, "When should it come?" with the city's first name
   ("Pune time"), a wheel of quarter hours, "Save" and "Pause daily notes". The sheet scrolls and is
   sized to its content (`isScrollControlled`), so Pause is never hidden under the navigation bar.
5. **Settings, "Daily note" row**, four states: "Off. Your good hour, once a day"; "Your good hour,
   each day at 7am"; "Paused. Your good hour, once a day"; and "Off in your phone's settings" with
   "Turn on", which opens the phone's notification settings for Sitara.
6. **The note:** the S with bindu icon (`ic_stat_sitara`: a serif S with a dot above; never the bare
   Bindu dot), no title on Android (the app name shows), the line as the body. Tapping opens Sitara
   on Today. A note that arrives while Sitara is open is not shown as a banner; the reader is
   already looking at the day.

**Why a sample note.** Hitesh's v0.9.4 review asked "what is a daily note?". People should see
exactly what they are saying yes to before the phone's prompt appears (G1). `NotePreview` draws the
note as it lands: the icon (`assets/brand/note_icon.png`, copied from the Android artwork), "Sitara",
the chosen time and today's real `notification` line when the phone has today's reading, else the
fixed example "An ordinary day. 8:22am is a good hour for getting moving on something."

### 12.3 Which line is sent

The engine writes every reading the evening before, so the line exists when the note goes out.
`supabase/functions/notify/pick.ts`, `noteText()`, picks by where the good hour is at send time:

| When the note goes out | Line from the reading | Example |
| --- | --- | --- |
| Before the good hour | `notification` | "Another slower one. If you can, keep the harder thing for 2:59pm." |
| During it | `home.during` | "You're in your good hour now, until 10:10am." |
| After it | `home.later.headline` | "Your good hour was at 9:18am. The rest of the day runs steady." |

All three come from the engine and pass its validator, so the note tells the same story as the home
screen. Without the after-hour line, someone who picked 10am on a day whose hour was 9:18am would be
told to "keep the harder thing for 9:18am".

### 12.4 How it works

```
Phone                                   Supabase                                        Google / Apple
"Yes, please" -> phone prompt -> Allow
FirebaseMessaging.getToken() ---------> save_push_device(token, platform, minutes, paused)
                                         -> push_devices row (one per phone)
                                        pg_cron every 15 min -> notify function
                                         finds phones whose time just arrived in their
                                         profile city, reads that date's reading,
                                         picks the line ----------------------------> FCM HTTP v1 -> Android
                                                                                      FCM -> APNs  -> iPhone
```

**Why the server sends it, not an alarm on the phone:** a phone alarm can only show what the app last
downloaded. Someone who has not opened Sitara for three days would get a three-day-old line, and
reaching people who did not open the app is the whole point of retention.

- **Database, `supabase/0007_push.sql`:** `push_devices` (token as the key, `user_id` with
  `on delete cascade`, platform, `note_minutes` default 420 = 7am, `paused`, `last_sent_date`,
  `updated_at`). No direct access for app users; the app writes only through `save_push_device`, a
  security-definer function. If a token belonged to an earlier account (after Delete my data, the
  phone keeps its token but gets a new anonymous account), the row moves to the new account. The
  `sitara-notify` cron job calls `notify` every 15 minutes.
- **`notify` function (`supabase/functions/notify/`):** `index.ts` checks the cron secret, finds due
  phones (chosen time arrived within the last 30 minutes, which covers one missed run, and nothing
  sent today), marks `last_sent_date` *before* sending so a slow run can never double-send, sends,
  and deletes dead tokens (app uninstalled). Several failures in one run email an alert. `fcm.ts`
  talks to Firebase's HTTP v1 API without an SDK (signs a JWT with the service account, caches the
  Google token for its hour). Android: channel `daily_note`, colour ink, 6-hour time to live. iPhone:
  sound `sitara-bowl.caf`, collapse id `daily_note`. Without the `FCM_SERVICE_ACCOUNT` secret it does
  nothing and says so, so deploying early is harmless. It imports the engine's shared files, so it
  deploys from a tree with `engine-v1` merged.
- **App, `services/push.dart` (`Push`):** starts Firebase from build-time values (no
  `google-services.json` in the build or Gradle plugin), tracks `NoteState` (off, on, paused,
  blocked), asks permission (`enable()`), re-sends the token on launch and when the app comes back
  to the front (`refresh()`), and drops it after Delete my data (`forget()`). Never throws. On only
  when the engine is on (`SITARA_SYNC`) **and** the Firebase values are in the build; otherwise the
  app behaves exactly like v0.9.0. Phone flags in `LocalStore`: `daily_note_minutes`, `note_on`,
  `note_paused`, `note_ready_shown`.
- **`profiles.notes_on`** (added by the engine's `0008_on_open.sql`, write-on-open, D96 to D99): the
  app sets it true only while the note is on, the phone allows it and this phone's token has been
  saved on the server; false otherwise (`Push._syncNotesOn`, on every state change and every launch).
  `notify` sets it false when it deletes a person's last phone as gone (app removed). Both rules date
  from 13 Dec 2026, when live data showed 10 real users with notes on but only 1 registered phone:
  Android phones had removed the app (10 "gone"), and iPhones had never registered because the token
  was asked for before Apple's APNs address arrived. The app now waits up to 15 seconds for it on
  iPhone (`Push._token`) and reports failures as `app_error` (where `note`, code `no_push_token` or
  `save_failed`) instead of only printing them. It matters because readings are now written only for
  people who open the app: the nightly batch writes tomorrow ahead for people who opened in the last
  3 days, or the last 7 with notes on. Someone with notes on who has not opened for more than 7 days
  has no reading, so `notify` sends nothing (it never invents a line).
- **Note taps:** `Push.openedFromNote` is true when the app was opened by tapping the note. Home's
  open signal (`Engine.opened`, on launch and on every return to the app) then sends
  `source: "note_tap"` instead of `"open"` and clears the flag (`_openSource` in `home_screen.dart`).
  The same return-to-app hook re-reads the phone's notification permission (`Push.refresh`).
- **Settings row without Firebase:** builds with no `firebase.json` keep the "COMING SOON" badge and
  "A short note about your day, each day at 7am. Tap to change the time." (Hitesh, 5 Dec 2026).
- **iPhone project** (`app/ios/Runner`): `Runner.entitlements` with `aps-environment` (the Push
  Notifications capability), `UIBackgroundModes` `remote-notification` in `Info.plist`,
  `sitara-bowl.caf` in Copy Bundle Resources, and Device ID declared in `PrivacyInfo.xcprivacy`.

### 12.5 The tone, and why Android locks it

`design/sounds/sitara-bowl.wav` is the master, synthesised for Sitara by `design/sounds/make_tones.py`
(a 432 Hz strike with singing-bowl overtones), so there is no licence to worry about. Hitesh picked
it from three candidates. `res/raw/sitara_bowl.ogg` (Android) and `sitara-bowl.caf` (iPhone) are made
from it with ffmpeg. Copies also sit in `/mnt/project-files/daily-note/tones/`.

On Android, `MainActivity.kt` creates the "Daily note" channel with this tone and no vibration.
**Android locks a channel's sound once the channel exists on a phone**, so changing the tone later
needs a new channel id in both `MainActivity.kt` and `fcm.ts`. On iPhone the `.caf` is in the Runner
target's Copy Bundle Resources (`app/ios/Runner/sitara-bowl.caf`); without it iOS plays the default
sound.

### 12.6 One-time setup (Hitesh, about 20 minutes; steps 1 to 6 done 5 Dec 2026)

1. Create the Firebase project "Sitara" at https://console.firebase.google.com as
   sitaratoday@gmail.com, **Google Analytics off** (we add no analytics SDK).
2. Add the Android app (`today.sitara.app`), download `google-services.json` to `app/config/`.
3. Add the Apple app (`today.sitara.app`), download `GoogleService-Info.plist` to `app/config/`.
4. Upload the APNs key (`.p8` file, its Key ID, Team ID `U74B27F6Y8`) under Project settings, Cloud
   Messaging. Hitesh is creating this key in the Apple Developer account.
5. Project settings, Service accounts, "Generate new private key"; save the JSON as
   `~/.sitara/firebase-service-account.json` and back it up with the Play upload key. Never commit it.
6. Supabase, Edge Functions, Secrets: add `FCM_SERVICE_ACCOUNT` with the whole JSON as its value.
7. Run `supabase/0007_push.sql`: Supabase dashboard, SQL Editor, New query, paste the whole file,
   Run. It needs the vault secrets `project_url` and `cron_secret` that `0005` created. Safe to run
   twice; independent of `0008`.
8. Deploy from the repo root on the Mac, on this branch:
   `sh engine/scripts/sync_supabase.sh && supabase functions deploy notify --no-verify-jwt --import-map supabase/functions/import_map.json --project-ref kjnpvzagetqrtottsiql`.

Then run `python3 tools/make_firebase_config.py` from the repo root: it reads the two downloaded
files and writes `app/config/firebase.json` (gitignored; template `firebase.example.json`) with
`FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_ANDROID_APP_ID`,
`FIREBASE_IOS_APP_ID` and `FIREBASE_IOS_API_KEY`. These ship inside every app and are not secret, but stay out of git. Build:

```
flutter run --dart-define-from-file=config/supabase.json --dart-define-from-file=config/firebase.json
```

The iPhone push capability, background mode and tone are already in `app/ios/Runner` (12.4). If Xcode
reports a provisioning error after the first build, open Runner, Signing & Capabilities, and let
automatic signing refresh the profile (the App ID gains Push Notifications).

### 12.7 Privacy, testing, and what is not built

- **Privacy:** a push token identifies a device, so it is personal data. Stored only for people who
  said yes, only to send their note, deleted with the account. Before real users get it: a line in
  the privacy policy, "Device or other IDs" in Play's Data safety form, and Identifiers, Device ID on
  the App Store label and in `PrivacyInfo.xcprivacy` (14).
- **Testing:** `flutter test` (includes `test/note_time_test.dart`) and
  `node --test --experimental-strip-types supabase/functions/notify/pick.test.ts`. On a phone, pick a
  time just after the next quarter hour and wait, or force a send from the SQL Editor (steps in
  `docs/daily-note.md` section 8). Opt-in rate = distinct users in `push_devices` divided by rows in
  `profiles`.
- **Not built:** "a friend joined" pushes (the friend loop still shows a snackbar on next open), the
  "just before my good hour" mode, and the newer `register()` API in `firebase_messaging`.

## 13. iPhone (iOS) and smart links

**Why iPhone now.** The original plan was Android first and iPhone only after retention was proven
(D4). On 3 Dec 2026 that changed to building both in parallel (D70), because Hitesh expects most of
the first 100 to 500 users (India metros, US, UK) to be on iPhones; on 4 Dec it was added that iPhone
may even release first if Apple approves first. It is the same Flutter code; only the iOS project
folder and a few platform guards differ.

### 13.1 Where it stands (4 Dec 2026)

| Item | State |
| --- | --- |
| Code | Branch `ios-setup` (pushed, commits 5219f69 and c47ae47). Merges cleanly into main. Merge it only **after** the v0.9.0 work (`app-engine`) lands, then delete the branch so there is one codebase |
| Project settings | Bundle id `today.sitara.app`, iPhone only, iOS 15 minimum, Bindu paper icon, paper launch screen, privacy manifest (`ios/Runner/PrivacyInfo.xcprivacy`), Play Install Referrer guarded to Android only |
| Signing | Apple Developer account, Individual, team `U74B27F6Y8` ("Hitesh Rai Rajwania"), Apple Account sitaratoday@gmail.com signed into Xcode. Steps in 6, "Signing and TestFlight" |
| TestFlight | Build **0.8.0 (9)** uploaded. Internal group "Sitara Testers"; an External Testers group added, waiting on Apple's beta review (external testers need it, internal ones do not) |
| App Store listing | Name reserved, SKU `sitara-ios`. All text and screenshots prepared in `store/appstore/` (14.3). Public submission waits for version 1.0.0 |
| Test devices | Hitesh has **no iPhone** (an iPad and the Mac's iPhone 17 simulator). Richa's iPhone, on her own Apple ID, is the phone test device, through TestFlight |
| Mac toolchain | macOS 27.2.1, Xcode 27.2, iOS 27.2 simulator. Local worktree `~/Projects/sitara-ios` on branch `ios-setup` |

### 13.2 Still to do on iPhone

- **v0.9.0 on iPhone:** after the merge, rebuild and upload (build number must be higher than 9).
  The first public iPhone version will be 1.0.0 (14.6).
- **Privacy manifest:** Coarse Location and Device ID added 5 Dec 2026 (6, "Building for iOS").
  Add Device ID to the App Store Connect privacy answers when the daily note ships.
- **Capabilities in Xcode:** Push Notifications plus Background Modes, Remote notifications (the
  `aps-environment` entitlement) for the daily note; Sign in with Apple only if Google sign-in ships, because Apple requires
  it alongside other social logins.
- **Tone:** add `design/sounds/sitara-bowl.caf` to Copy Bundle Resources (12.5).
- **Known layout bug:** on the reveal screen the text ran about 30 points past the bottom on an
  iPhone 17 sized screen. v0.9.0 pins the footnote and button (`_RevealLayout`, 8.1), and v0.9.3
  lets the final reveal's text box grow (8.2); recheck on the simulator.
- **iPad:** not supported (iPhone only). Revisit if testers ask.

### 13.3 Friend invites on iPhone, and the smart links

On Android an invite works through the Play Install Referrer: the Play link carries
`invite=CODE&from=NAME`, and the newly installed app reads it on first launch (8.4). **iPhones have
no install referrer**, so the App Store cannot pass the code to the new app. Hitesh chose to match
invites ourselves rather than use a vendor (no Branch or AppsFlyer): first-party, private, ₹0.

The website adds these links (pull request #1 on `hitrai007/sitara-web`, merged and live 5 Dec 2026):

| Link | What it does |
| --- | --- |
| `sitara.today/get?c=<where>` | One "Get Sitara" link. Android goes to Play (the referrer carries the campaign), iPhone to the App Store, a laptop sees both |
| `sitara.today/i/<code>?f=<name>` | Friend invite. Android goes to Play with `invite=<code>&from=<name>` in the referrer, the format the app already reads. iPhone: the tap is noted for one hour, then the App Store. If Sitara is already installed, the iPhone opens the app directly (`apple-app-site-association`, app id `U74B27F6Y8.today.sitara.app`, path `/i/*`) |
| `/api/tap`, `/api/claim` | The first-open match on iPhone: a salted hash of the network address (IPv6 by /64), screen size and time zone. A code is returned only when exactly one recent tap matches; taps are deleted on match or after an hour |

For the iPhone first-open match to work: `supabase/0003_invite_taps.sql` from the website repo (service-role only table and
functions) must have run, and the Cloudflare Pages production variables `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`
(secret) and `TAP_SALT` (secret) must be set (without them the links still route; only the iPhone match is off). Set `IOS_APP_STORE_ID` in `functions/_lib/stores.js` once the
App Store id exists (until then iPhones see a "coming to iPhone" page).

**App side (built 5 Dec 2026, branch `invites-smart-links`, not yet merged or released):**

- **The link we share.** Ask sends `https://sitara.today/i/<code>?f=<first name>` on both phones
  (`InviteService.shareLink`). The old Play Store link is gone.
- **Opening the app from the link.** iPhone: `ios/Runner/Runner.entitlements` holds the Associated
  Domains entitlement `applinks:sitara.today`, set as `CODE_SIGN_ENTITLEMENTS` for Debug, Release and
  Profile. Release archives must be signed with this file before export or the IPA loses it (6, "Signing and
  TestFlight"). There is deliberately no push (`aps-environment`) entitlement
  yet; that comes with the daily note. Android: an `autoVerify` intent filter in
  `AndroidManifest.xml` for `https://sitara.today` paths starting `/i/`. Both feed `app_links` (8.4).
- **The first-open match on iPhone.** On the first open (no invite yet, first visit), the app posts
  `{"platform":"ios","sw":<short side>,"sh":<long side>,"tz":"<IANA zone>"}` to
  `https://sitara.today/api/claim`. Screen size is in points (logical pixels), smaller side first so
  rotation does not matter; the zone comes from `flutter_timezone`, for example `Asia/Kolkata`. The
  reply is `{"code":"...","from":"..."}` on a match or `{}`. Any error, a slow network (3 second
  limit) or a bad reply is treated as no match, silently. Nothing about birth details is sent.
- **Why the match is not certain.** It pairs the tap on the website with the first open by network
  address, screen size and time zone. Two people with the same phone model on the same Wi-Fi within an
  hour would collide, so the server returns a code only when exactly one tap matches. A miss costs only
  the "<name> added you" line; the person can still use the app fully.

**Tested on the iPhone 17 simulator (5 Dec 2026):** with the app installed and onboarded, opening
`https://sitara.today/i/abcd2345efgh?f=Test` opened the app directly and showed "Test added you, Share
your good hours with Test?". Two things to know when repeating it: Flutter's `flutter build ios
--simulator` build did not get its link claimed (Safari opened instead), so build with `xcodebuild ...
-sdk iphonesimulator CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES` to embed the entitlement; and the
simulator's link service (`swcd`) can stall on the first download of the site file, which restarting
it fixes. The claim needs a real tap on the website and a real install, so it is covered by unit tests
(`test/invites_test.dart`) and still needs one end-to-end check on a real iPhone through TestFlight.

**Android is not verified yet:** `public/.well-known/assetlinks.json` on the website still has a
placeholder fingerprint. Until Hitesh puts the Play App Signing SHA-256 there (Play Console, Test and
release, App integrity), tapping an invite on an Android phone with Sitara installed opens the website,
which forwards to Play; new installs still work through the referrer.

## 14. Stores, testing, privacy and the road to 1.0.0

### 14.1 Google Play

- **Account:** personal developer account, developer name "Sitara Today", legal name Hitesh Rai
  Rajwania, $25 paid. App "Sitara: How is your day?", `today.sitara.app`. Personal accounts created
  after late 2023 must run a **closed test with at least 12 testers for 14 days in a row** before
  Google allows a production release, so the clock matters.
- **Status (5 Dec 2026):** closed-testing release **0.8.0 (9)** went in on 4 Dec with the full store
  listing and every policy form; 16 testers listed (margin over 12, because the count is of people who
  opted in and stayed). **12 testers had opted in on 5 Dec 2026**, so the 14-day clock runs to about
  19 Dec, when "Apply for production" unlocks. v0.9.x (the build that stores data and talks to the
  engine) replaces 0.8.0 in the closed test. Google Play's EU trader declaration (14.3) is next.
- **Signing:** the upload key `~/.sitara/sitara-upload.jks` (alias `upload`) and `key.properties` live
  only on Hitesh's Mac and must be backed up offline; Google holds the real app signing key (Play App
  Signing). Lose the upload key and Google can reset it, slowly. Build: `flutter build appbundle`.
- **Listing:** every field, image and the reasons in `store/play/README.md` (short and full
  descriptions, 512 icon with the mark scaled for Play, 1024x500 feature graphic, 8 framed screenshots
  of real v0.8.0 screens made with `tools/store-screens/`). Rules: Play's metadata policy (no "best",
  no emoji, no keyword lists), only what the build really does (no daily notes, Ask Sitara answers,
  paid reads or Google sign-in until they ship), lead with the good hour and the shared hour, Vedic
  words only where needed.
- **Data safety form:** filled on 4 Dec 2026 for the v0.9.0 storage build (D83), not for v0.8.0, so it
  stays true once v0.9.0 replaces 0.8.0. Its answers mirror the App Store privacy label (14.3): the
  person's name, birth details and typed current city, linked to their anonymous account, used only
  to make readings, never shared or used for ads. Details a user types about someone else stay on the
  phone and are not collected. Data deletion URL: https://sitara.today/delete. When the daily note
  ships, add "Device or other IDs". The exact answers are in Play Console, App content, Data safety.
- **Target audience:** 18 and over.

### 14.2 Privacy and deletion pages (live)

- https://sitara.today/privacy: the stored-chart policy went live on 4 Dec 2026. It says what is
  stored in Supabase (first name, birth details, current city, chart, readings; only you can read
  them), that the chart is computed on our own servers with no outside astrology service, that a
  friend's details stay on your phone, and what the writer (Anthropic) receives.
- https://sitara.today/delete (with `/delete-my-data` redirecting): how to delete in the app
  (Settings, Delete my data) or by email, as Play requires.
- **12-month rule (live 17 Dec 2026, sitara-web PR 10):** "If you don't open Sitara for 12 months, we
  delete your account and everything in it." The server job that does it is in 11.1. The same update says
  the daily note comes at a time you chose, or when your good hour starts.
- **First name and the writer (fixed 5 Dec 2026):** the policy says Anthropic never receives your
  name, but the writer prompt used to include the first name. Found while writing this handbook,
  fixed the next morning: the name, birth details and account id never reach the model now (11.3),
  deployed and tested on the server. Keep it that way; the policy depends on it.
- **GDPR policy (parked):** a GDPR version of the policy (lawful basis, user rights, transfers out of
  the EU) is ready on a preview, https://privacy-gdpr.sitara-today.pages.dev/privacy , approved by
  Hitesh to go live with the storage build. An EU and UK representative (GDPR Article 27; Euverify,
  about £490 a year, was the pick) is **not** being appointed yet: the trigger is about 100 users or
  the first sale, whichever comes first.
- Consent in the app (8.1) and Delete my data (8.5) were approved by Hitesh and ship in v0.9.0.
- **Lines for the good wish build (approved by Hitesh 6 Dec 2026; on sitara-web branch
  `claude/privacy-goodwish-1796526470` with the GDPR draft, merged to main when v0.9.5 ships):** usage events (`docs/analytics.md` section 7), invite
  pre-fill and the joining friend's birth time staying private (`docs/good-wish.md` section 7). Store
  labels to add at the same time: Google Play Data safety "App activity > App interactions" (collected,
  not shared, App functionality + Analytics); App Store App Privacy "Usage Data > Product Interaction" (linked to the user,
  Analytics + App Functionality, not tracking; App Functionality because the same events stop good-wish lines repeating) and `NSPrivacyCollectedDataTypeProductInteraction` in `PrivacyInfo.xcprivacy`.
- Rule (D83): no real person's data is stored until the consent line and this policy are live in the
  same build. Birth data is personal data under India's DPDP Act 2023 and the UK GDPR.

### 14.3 App Store (iPhone)

Everything for App Store Connect is in `store/appstore/README.md`, with the text files and 5
screenshots (cut from 8 on 15 Dec 2026, see "The listing story" in that README for the rules behind it:
captions name what the app does, never a feeling or "free"; on iOS 27 the search card replaces the
screenshots in search, so it carries a sample reading). The set actually uploaded is `screenshots-6.3/` at 1206x2622: App Store Connect asked for
the 6.1 or 6.3 inch iPhone size and rejected 1320x2868 there (that larger set is kept in
`screenshots/` in case a 6.9-inch slot is needed). Hitesh filled every field in App Store Connect on
5 Dec 2026; "Add for Review" waits for the 1.0.0 build. Key points:

- **The 4.3(b) risk.** Apple's guideline 4.3(b) rejects apps in "saturated categories", and astrology
  is named. So the listing leads with what only Sitara does: how today is likely to feel and
  your best hour to the minute (search card, first screenshot; subtitle "Your day, read from the stars"
  from 1.0.5, before that "Your good hour, to the minute") and the hour you share with someone close
  (second screenshot, promotional text, review notes). If rejected, the answer is to show these more
  plainly, not to argue.
- **Keywords** (never shown to users, so they can carry the Vedic search terms the visible copy
  avoids): `astrology,vedic,horoscope,kundli,jyotish,moon sign,zodiac,panchang,muhurat,rahu kaal,daily,timing`.
  No word repeats one already in the name or subtitle, because Apple searches them together.
- **Category** Lifestyle, no secondary. **Age rating** answers give 9+, then "Override to Higher Age
  Rating", 18+, to match the terms and Play. **Sign-in required for review:** unticked (no login).
- **App Privacy label (v0.9.5, 6 Dec 2026):** Name, Coarse Location (typed city), Other User Content
  (birth details), User ID, Device ID (the daily note's push token), Product Interaction (usage events,
  App Functionality and Analytics), Other Diagnostic Data and Other Data Types; all linked to the
  user, no tracking. `PrivacyInfo.xcprivacy` declares the first six (our own code). Other Diagnostic
  Data and Other Data Types come from Firebase's own SDK privacy manifests (Installations,
  GoogleDataTransport, Messaging), which Xcode merges into the app's privacy report.
- **Countries:** every country except China mainland (extra licensing, and the AI writer is not
  offered there), **EU included from day 1** (Hitesh, 5 Dec 2026, reversing an earlier "EU off at
  launch"). Including the EU needs **DSA trader status** (the EU Digital Services Act: address, phone
  and email shown on EU product pages): Apple's declaration was submitted 5 Dec 2026 and verified on
  7 Dec 2026 (the contact details are now live on the EU App Store); Google Play's is done too. And it
  needs the GDPR policy (14.2) live before 1.0.0. Mac and Vision Pro availability is off.
- **Release:** "Manually release this version", so the store launch can line up with Play and the
  website. The App Store Connect version must be **1.0** to match a **1.0.0** build.

### 14.4 Testing plan

Hitesh and Claude are the testers for builds before the closed test; Hitesh reviews every copy and
design change on a real phone. Closed testers: the 16 people listed on Play (Gmail addresses) and
TestFlight invites to personal Apple IDs (Hitesh's iPad, Richa's iPhone). What to watch: the good hour
landing at sensible times, unknown-birth-time readings, small screens, the daily note arriving on
time, Delete my data, and the friend invite on both platforms.

### 14.5 Phase 2: paid one-offs (designed, not built)

D63 to D79: after the first release, two one-off purchases, no subscription. "Planning something
big?" (₹499 / $7.99 / £6.99: the best days for a plan the person describes) and "How you two really
are together" (₹299 / $4.99 / £4.99: a deeper read for two people). Payments built in-house with
Flutter's `in_app_purchase` and a Supabase receipt check, no RevenueCat (D74). The ₹499 plan nets
about ₹360 after store fees and tax. Build estimate 15 to 19 days. Mockup
`design/mockups/paid-flows.html` (4.5); plan https://claude.ai/artifact/9EyAWqmNQRrieh7ftdV4mT .
Until then the reading shows them as "Coming soon" doors that count taps.

Phase 2 only (not needed for the free launch, Hitesh 4 Dec 2026): a business address for Play
(required once an app sells things), a chartered accountant, GSTIN and LUT for export of services.

### 14.6 Release checklist, from now to 1.0.0

**The full checklist is `docs/RELEASE-1.0.md`** (live copy https://claude.ai/artifact/MVUWsBkKLPsdqpTb4QDK3m ),
with an owner, status, dependency and date for every item and step-by-step console guides. Agreed by
Hitesh on 6 Dec 2026: features are frozen; v0.9.7 soaks for about 12 days with 5 to 10 testers beyond
Hitesh and Richa; only bugs are fixed; 1.0.0 is the first public build on both stores.

The dates that drive it, and why:

- **Play:** 12 testers opted in on 5 Dec, so "Apply for production" unlocks on **19 Dec**. Google
  reviews the application in "usually seven days or less", then reviews the release, so public Android
  is realistically **about 23 to 28 Dec**, not 19 Dec.
- **App Store:** guideline 4.3(b) (crowded categories, astrology named) rejected several astrology
  apps in 2026, so 1.0.0 goes to App Review early, **about 11 Dec**, and waits for a manual release.
  Reading and copy bugs are mostly fixed on the server, so an early build is low risk; an app-side fix
  ships as 1.0.1.
- **Privacy policy:** goes live with 0.9.7 on the test tracks (about 7 Dec), not with 1.0.0, because
  soak testers are real people and D83's rule is that no real person's data is stored before a matching
  policy is live. Supabase Pro: Hitesh chose to switch the day before the public release.

Version numbers: `version: X.Y.Z+N` in `app/pubspec.yaml`; N (the build number, Play's "version
code") must go up on every upload to either store. 0.8.0 was build 9, 0.9.0 build 10, 0.9.7 build 17,
so 1.0.0 is build 18 or higher. When the version changes, also change `kAppVersion` in
`app/lib/services/analytics.dart` (the server accepts 0.9.0 to 0.19.99 and 1.0.0 to 1.9.99,
`engine/src/server/events.ts`). App Store Connect shows version "1.0" for a 1.0.0 build.

## 15. The website, sitara.today

- **What:** a static Astro site (plain HTML, no client JavaScript), repo `hitrai007/sitara-web`,
  hosted free on Cloudflare Pages. Every push to `main` goes live in about a minute. Plan doc:
  https://claude.ai/artifact/PUNe1HacVZajeo9VRN1EE1 . Its README explains how to run and edit it.
- **Pages:** landing, how it works, the 9 planet pages and 12 sign pages (`src/content/`), privacy,
  terms, delete, 404. `www` redirects to the bare domain.
- **Shared with the app:** `/glossary.json` is built from the same Markdown as the planet and sign
  pages and copied into the app as `app/assets/content/glossary.json`, so the app's tap-to-explain
  sheets and the site never disagree. "Read more" in those sheets opens the page with
  `utm_source=app`. Update both together.
- **Android app links:** `public/.well-known/assetlinks.json` names `today.sitara.app`; it needs the
  Play App Signing SHA-256 fingerprint from Play Console so `sitara.today` links open the app.
- **Smart links for iPhone and Android:** `/get`, `/i/<code>`, `/api/tap`, `/api/claim` and the
  `apple-app-site-association` file, merged and live 5 Dec 2026 (13.3).
- **Email:** Cloudflare Email Routing forwards hello@, privacy@ and grievance@sitara.today to the
  project Gmail. Alerts are sent from a `send` subdomain through Resend, which leaves the forwarding
  untouched.
- **Queued:** a website section for the friend loop, proposed 3 Dec 2026
  (https://claude.ai/artifact/GEnBYoR2dp5Pqya8TDUvxo); a lawyer's pass on the privacy policy before
  public launch.
- **Next app build:** approved changes waiting for the next build (feature freeze since 6 Dec 2026)
  are listed with their reasons in `docs/NEXT-BUILD.md`.

## 16. Code reference: every file and public symbol

All paths under `app/lib/`. Files marked (app-engine) arrive with v0.9.0; files marked (daily note) arrive with the daily note branch. Engine and server code is documented in `docs/ENGINE.md` and summarised in 10 and 11.

**`main.dart`**: sets the system UI style and runs `SitaraApp`, which wraps `MaterialApp` in
`ProfileScope` with a `ProfileController(MockRepository())`. Home is `OnboardingFlow`.

**`core/theme.dart`**: `SitaraColors` (palette), `SitaraType.display/body/label` (Fraunces and Inter
styles), `buildSitaraTheme()` (Material 3 theme), `calmRoute(page)` (fade and rise route),
`SitaraMotion` (durations and curve).

**`core/time_format.dart`**: `LocalClock.fromIso(iso)` reads hour and minute from the string;
`format()` gives "4:05pm" or "4pm". `formatSpan(start, end)` gives "4:05 to 5pm". `formatContractDate`
gives "Tuesday, 1 December". `formatBirthDate`. `sameOffsetAsPhone(iso)` decides whether to label
times with the city. `weekdayOf(date)`, `shiftContractDate(date, days)`,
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

**`core/greeting.dart`** (1.0.0, rules rewritten in 1.0.2): `greet(name, minutes, date, signals, allowed)`, the name row's
greeting as a pure function; `plainHello`, `capAllows`, `isBirthday` (8.3).

**`features/home/greeting_line.dart`** (1.0.2): `greetingNow`, which feeds `greet` from the phone (open
times, caps log, birth date, today's reading) and keeps the choice for the visit; `GreetingText`, which
drops the name when the line would not fit (8.3).

**`widgets/launch_mark.dart`** (1.0.0): `LaunchMark`, the launch screen's mark over the first frames (8.3).

**`widgets/common.dart`**: `SitaraButton` (pill, dark or light, haptic), `QuietButton` (text),
`FadeRise` (staggered entrance; `still` skips it), `StepLayout` (onboarding question layout with back and dots),
`SignChip` (labelled sign).

**`content/planets.dart`**: `Glossary.load()` (called in `main`) reads `assets/content/glossary.json`
(21 entries: 9 planets, 12 signs; id, kind, name, aliases, line, body, url) and exposes `byTerm`.
The file comes from the website project so app and site say the same thing.

**`services/local_store.dart`**: `LocalStore` (shared_preferences): visit count (from the end of setup, 30 minutes away = a new visit; `startFirstVisit`, `recordOpen`), notification asks,
arc hint seen, daily note time, `noteOn`, `notePaused`, `noteReadyShown`, `resetHints()`, yesterday check-ins (`checkIn`, `setCheckIn`),
Ask Sitara questions (`askQuestions`, `addAskQuestion`), `clearAll()` (Delete my data), `consentAt`, `engineCache`. Loaded in `main`.

**`widgets/constellation.dart`**: `Constellation`, the 12 sign patterns.

**`services/invites.dart`** (v0.7.0, smart links 5 Dec 2026): `InviteService`: `rawInstallReferrer` (v0.9.7, the whole referrer),
`newCode`, `firstName`, `shareLink`, `raw` (builds `invite=CODE&from=NAME`), `fromLink` (an opened
`sitara.today/i/` link), `fromClaim` and `claim` (the iPhone first-open match), `linkArrived` (a
counter home listens to), `parse`, and best-effort `create`, `get`, `accept`, `joined`, `forget` against `supabase/0001_friend_links.sql`.
`LocalStore` also keeps the profile (`loadProfile`, `saveProfile`, `clearProfile`) and `pendingInvite`.

**`content/pairs.dart`** (v0.7.0): `pairLine(moonA, moonB)`, one line per element pair.

**`features/people/friend_screen.dart`** (v0.7.0): `FriendScreen`, `SharedDay`, `sharedDayFor`,
`askFriend`, `inviterDetails`. **`invite_consent.dart`**: `applyDetails`, `showInviteConsent`.
**`features/home/share_card.dart`**: `showShareCard`, `dayCardFor` (the first-person line and date, v0.9.6), `dayCardText` (the text with the invite link).

**`services/version_gate.dart`** (v0.9.6): `VersionGate.check` (reads `app_config` once per start), `blocked`, `isOlder`, `updateUrl`.

**`core/share_sheet.dart`** (v0.9.6): `shareOrigin`, `shareFailed` (calm line plus an `app_error` report).
**`features/home/good_wish.dart`** (6 Dec 2026): `decideWish` (the weekly card's rules), `WishCardData`,
`GoodWishCard`, `showJupiterSheet`, `startersFor`, `showWishComposer`, `WishCardImage`, `showShareMenu`,
`PeopleSpace`, `nextJupiterHour`, `inHour`. Guide: `docs/good-wish.md`.
**`features/people/invite_compose.dart`** (6 Dec 2026): `showInviteComposer`, `inviteMessage` (the two
stories), `myHourForInvite` (stale-hour rule), `InviteCardImage` (link preview card).
**`services/analytics.dart`** (6 Dec 2026): `Analytics.log`, `once`, `flush`, `started`, `error` and `codeFor` (v0.9.6 error reports, unlinked), `kAppVersion` (kept equal to the pubspec version by `app/test/app_version_test.dart`), `install` (v0.9.7, the one `install` event). Guide: `docs/analytics.md`.
**`services/install_source.dart`** (v0.9.7): `InstallSource.fromReferrer` (Play referrer to the `install` event's fields), `fromClaim` (iPhone claim answer), `slug`, `vias`. Tests: `test/install_source_test.dart`.
**`services/reminder.dart`** (6 Dec 2026): `Reminder.at`, the good wish's one local reminder.

**`services/engine.dart`** (app-engine): `Engine` (`init`, `on`, `servesSelf`, `me`, `save`, `refresh`,
`pull`, `opened`, `ensureToday`, `ensureTomorrow`, `startAndWaitForChart`, `resync`, `clear`, `cityToday`,
`cityTomorrow`, `facts`, `birthOf`, `reading`, `daily`, `generation`). **`features/home/engine_consent.dart`**: `showEngineConsent`.

**`services/auth.dart`**: `AuthService`, `LocalAuthService` (offline fallback), `SupabaseAuthService`
(anonymous sign-in; `deleteAccount` via the `delete_my_account` RPC; `linkGoogle` pending). `main.dart` picks one from the `--dart-define` config.

**`features/people/`**: `details_form.dart` (`BirthDetails`, `openDetailsForm`, `describeBirth`),
`day_for_sheet.dart` (`showDayForSheet`, `showProtectPrompt`).

**`features/settings/settings_sheet.dart`**: `showSettingsSheet`, `linkGoogleAccount`. `_DailyNoteRow` shows the daily note's four states (off, time and city, paused, "Off in your phone's settings" with "Turn on").

**`features/settings/note_time_sheet.dart`** (daily note): `showNoteTimeSheet`, `NoteTimeSheet` (a looping wheel of quarter hours, Save, Pause daily notes), `noteSlots`, `noteTimeLabel`.

**`services/push.dart`** (daily note): `Push` (`init` from build-time Firebase values, `on`, `state` as `NoteState` off, on, paused or blocked, `refresh`, `enable`, `setMinutes`, `setPaused`, `forget`, `changes`). Registers the phone's push token with the server through `save_push_device`; the server sends the note. Full guide `docs/daily-note.md`.
**`features/settings/delete_data.dart`**: `showDeleteDataSheet`.

**`services/account_gone.dart`** (build 20): `AccountGone` (the http client given to Supabase; spots a deleted account), `AccountGone.cleared` (Home listens and opens the start screen), `clearPhone` (shared with Delete my data). See 8.5. Tests: `test/account_gone_test.dart`.

**`data/cities.dart`** (v0.7.1): `City`, `loadCities()` (reads `assets/content/cities.tsv` once), `searchCities(all, query, limit, prefer)` (name prefix first, the preferred country first, old names such as Bombay map to new).

**`features/home/reading_v5.dart`** (v0.5.0 redesign): the pieces of the reading layout in 8.3: `HoursBlockV5` (the good hour block), `DayPartsV5` and `_PastPart` (the day in parts, past parts folded), `MovedAreasV5`, `OneRemedyV5`, `WhyTaggedV5`; helper `minutesOnDay(iso, date)`.

**`services/push.dart`** (daily note): `Push` with `NoteState` (off, on, paused, blocked), `enable()`, `refresh()`, `forget()`, time and pause saves (12.4). **`features/settings/note_time_sheet.dart`** (daily note): the quarter-hour time sheet with Pause.

**`features/home/home_screen.dart`, first day** (app-engine, D84): `_NoYesterdayView` shows "Your first day with Sitara is today." / "Yesterday's reading isn't on your phone yet." / "See today" when there is no yesterday on the phone. Since build 24 the tab first asks the server (`Engine.ensureYesterday` in `services/engine.dart`) and shows "Putting yesterday in words" while a brand-new account's yesterday is still being written; tests in `test/yesterday_wait_test.dart`.

**`widgets/starfield.dart`**: `Starfield` (sparse twinkling points, `CustomPainter`).

**`widgets/intro_stars.dart`**: `IntroStars(target, color)`, the intro's twinkle-then-gather into the Bindu at `target`.

**`features/onboarding/`**: `onboarding_flow.dart` (`OnboardingStep`, `OnboardingFlow` with history
stack, `_afterTime` picks persona and loads the natal chart, `_finish` goes to the reveal);
`intro_step.dart` (`IntroStep`, `NameStep`); `birth_steps.dart` (`DobStep`, `TimeStep`,
`TimeUnknownStep`, `PlaceStep.birth/current`, `_ChoiceTile`, `_PlaceTile`); `sign_reveal_steps.dart`
(`_RevealLayout`, `SunRevealStep`, `MoonRevealStep`, `_MoonPicker`).

**`features/reveal/reveal_screen.dart`**: `RevealScreen`, `_OrbitPainter`.

**`features/home/home_screen.dart`**: `HomeScreen` (loads the active person's reading, daily and natal
chart; notification ask on scroll; edit details), `HourState`, `cityMinutesNow`, `hourStateFor`,
`_ReadingView` (the layout in 8.3, with `day` -1, 0 or 1), `_GetSitara`, `_TopBar`, `DaySwitch` (the Yesterday, Today, Tomorrow pill), `_YesterdayCheck`, `checkInReply`,
`_DebugBar`, `_NotifyAsk`.

**`features/home/ask_sitara.dart`**: `AskSitaraTile(questions)`, the Ask Sitara door, its typing placeholder and its sheet; `askExamples(friends)`.

**`features/home/home_widgets.dart`**: `bandColor`, `SectionLabel`, `timeSpans` (violet times), `ExpandSection`, `WhyContent`, `RemedyContent`,
`PlanetText`, `showPlanetSheet`, `FakeDoorTile`, `showFakeDoorSheet` and `_FakeDoorSheet`. The old
`HourBlock`, `ChapterList` ("How the day runs") and `AreaList`, left over from designs before the v5
reading and shown nowhere, were deleted in 1.0.5 (approved by Hitesh 11 Dec 2026).

**Assets:** `assets/content/traits.json` (Sun and Moon sign nickname and line, 16 element-pair lines;
warm or neutral only, never a flaw, D42), `assets/content/glossary.json`; `assets/content/cities.tsv` (GeoNames cities15000, CC BY 4.0, credit in Settings, Licences; rebuild with `python3 -I tools/make_cities.py <folder>`); `assets/mocks` (symlink).

**Android:** `android/app/src/main/AndroidManifest.xml` sets label "Sitara", the INTERNET permission
(Supabase, invites, the daily note; fonts are bundled since v0.9.7) and a `<queries>` entry for https links (url_launcher). **Application id
`today.sitara.app`** (2 Dec 2026): the reverse of sitara.today, permanent once on Play, and the id
the site's `assetlinks.json` uses. The Kotlin namespace stays `app.sitara.sitara`.

**Tests:** `test/core_test.dart` covers time formatting, Sun sign boundaries, parsing of every mock,
the unknown-time persona, and the one-story rule. `test/cities_test.dart` covers city search (prefix order, old names, preferred country). The daily note branch adds `test/note_time_test.dart`. `test/onboarding_keyboard_test.dart` (1.0.2) checks that the name screen's keyboard waits for the screen to arrive, and that Continue and Back wait for the keyboard to close (at most 1 s). `test/reveal_layout_test.dart` (v0.9.7) renders the reveal and the Sun sign reveal on four real screen sizes at three text sizes and fails on any overflow; it warms up the bundled fonts first and reads `traits.json` straight from disk, because the asset loader can hang inside a widget test. `test/greeting_test.dart` (1.0.2) covers the greeting's order, caps, names, banned words, 29 February and the memo. `test/arrival_test.dart` (1.0.0) covers the plain hello, greeting first, the dot, Reduce Motion, the launch mark, the daily note card, your Moon sign and the name in someone else's good hour lines; call `rootBundle.clear()` before pumping home twice, or the cached asset load never finishes. Engine tests run with Node (`docs/ENGINE.md`).

## 17. Conventions and hard rules

- No em dashes anywhere (copy, docs, code strings).
- UI reads only the contracts. Vendors get adapters.
- Times shown in the city's zone, read from the ISO string, never converted.
- Always label signs. Unknown birth time is a first-class path on every screen.
- Copy follows `docs/voice-guide.md`. Discuss copy changes with Hitesh first.
- Small, focused commits. Commit messages say what and why. Update this handbook in the same commit.
- Single quotes in Dart, `const` where possible, lints from `flutter_lints` plus a few extras
  (`analysis_options.yaml`).
- No secrets in the repo (`key.properties`, keystores and `local.properties` are gitignored).
- Never put a secret or the Supabase service-role key in the app; never paste a secret into chat.
- Any new table holding a person's data references `auth.users (id) on delete cascade` and has
  row-level security on, so Delete my data keeps deleting everything (11.2).
- Decisions: nothing is a rule until it is a D-number in the decisions log; only Hitesh moves an item
  to Decided. When citing a log item, add a one-line reminder of what it says.
- Copy, design and flow changes are discussed with Hitesh first, with a mockup for UI changes, and
  built only after his go-ahead. He reviews on a real phone.
- Ask Hitesh before pushing to GitHub or doing anything destructive.
- Nothing anchors to mornings: people open the app at any hour.
- A snack bar with an action button (such as "Change") must set `persist: false`. Flutter otherwise
  keeps it on screen until it is tapped, and it covers the reading (found in 1.0.5 build 30, 16 Dec 2026).
- A time span shown large ("11:35am to 12:30pm") uses `OneLineTime` (`widgets/common.dart`): it shrinks
  to fit on one line rather than wrapping (Hitesh, 16 Dec 2026). That includes share cards. A span inside a
  sentence goes through `timeSpans`, which keeps it unbroken with non-breaking spaces.

## 18. Known gaps, open questions and who owes what

As of 17 Dec 2026 (1.0.5 live on the App Store, in review on Google Play; Android in the Play closed test). Items closed since 7 Dec say "done" or "Fixed". The 18.1 table has not been fully re-checked since 7 Dec; the three rows at its top are the current ones. Update this section whenever an item closes.

### 18.1 Hitesh's open tasks (only he can do these)

| Task | Why it matters | Where the steps are |
| --- | --- | --- |
| Apply for Play production about 19 Dec 2026, when the 14-day closed test ends | Android can't go public until then | 14.1, `docs/RELEASE-1.0.md` E3 |
| v0.9.7: SQL 0011 and website 0004 run, privacy line approved, pushed, sitara-web PR 6 merged, all six functions deployed from e3927ed (refresh 10, person 5, events 3, nightly 9, collect 9, notify 3), all done 6 Dec 2026. Left: the Mac builds Android (version code 17) and TestFlight; upload the AAB to the Play closed test; merge the privacy branch when the build is live | The final fixes reach phones | 19, 8.4, `docs/analytics.md` 6a |
| Once the App Store listing is live: copy the campaign provider token (`pt`) from App Store Connect > Analytics > Acquisition > Campaigns into `IOS_PROVIDER_TOKEN` in sitara-web `functions/_lib/stores.js` | App Store Connect then counts installs per campaign link | `docs/analytics.md` 6a |
| When the TestFlight external beta review passes: External Testers group > Public Link on, copy it; it goes into `IOS_BETA_URL` in sitara-web `functions/_lib/stores.js`. Later the App Store numeric id goes into `IOS_APP_STORE_ID` | Until then an iPhone invite shows "coming to iPhone" and records no tap | 13.3 |
| Keep 12+ Play testers opted in until 19 Dec, then apply for production (Google reviews in about 7 days) | Production release is locked until then | 14.1, `docs/RELEASE-1.0.md` E2, E3 |
| Soak (6 to 18 Dec): invite 5 to 10 testers beyond Hitesh and Richa, make the "Sitara testers" WhatsApp group, ask the 16 Play testers to open the app | Real use finds bugs before strangers do; Google's production form asks about tester engagement | `docs/RELEASE-1.0.md` section 2 |
| Upload each Play build (AAB) to the closed test | Android testers get the build | 14.1 |
| Appoint the EU and UK representative at about 100 users or the first sale | GDPR Article 27 | 14.2 |
| At launch: raise the Anthropic monthly spend limit to about $120 and add an email alert at about 80% | Hitting the cap switches readings to the template writer (not broken, but plainer) | 11.7 |
| Delete the 30-day test API key (`SITARA_ANTHROPIC_KEY`) when testing ends | Least access | Anthropic Console, API keys |
| Back up `~/.sitara/` (Play upload key, its password, the Firebase service account) offline | Losing the upload key slows every release | 6, 14.1 |
| Supabase to Pro the day before the public release (Hitesh, 6 Dec) | Backups, no free-tier limits | 11, `docs/RELEASE-1.0.md` P2, G4 |
| Merge the privacy branch `claude/privacy-goodwish-*` (and later `privacy-gdpr`) when the build is live in the stores | The policy must match what the live app does | 14.2, 15 |
| Phase 2 only: business address for Play, chartered accountant, GSTIN, LUT | Needed only when selling | 14.5 |

### 18.2 Engineering work still to do

- **The good-hour mismatch** (10.4): the engine and the old mock disagreed on one test day
  (12:25pm vs 6:39pm). Explained in 10.4; recheck on testers now that the four fixes are live.
- **Google sign-in** (D51): built as an interface only (`linkGoogle` is a stub). Needed so a new
  phone can get its account back. If it ships on iPhone, Sign in with Apple must ship with it.
- **Daily note on iPhone:** Xcode capabilities and the `.caf` tone (13.2).
- **iPhone invites in the app:** Ask links to `sitara.today/i/<code>`, first launch calls `/api/claim`
  (13.3); check once end to end on a real iPhone through TestFlight.
- **"A friend joined" push:** the inviter now learns only on their next open (snackbar).
- **Analytics:** built 6 Dec 2026 (`docs/analytics.md`): events, report views in schema `analytics`.
  Still to do: a weekly report (run `analytics.growth`, `retention`, `fake_doors`), and check the counts
  after the first real week.
- **Good wish build checks on a real phone (6 Dec 2026):** the reminder plugin added Android desugaring
  and two receivers; build the APK and the iOS archive on the Mac and test "Remind me" on both. The
  cloud session could analyse and test the Dart code but not run a Gradle or Xcode build.
- **Historical time zones** (Bombay Time, Calcutta Time, wartime clocks, P24) for old birth times.
- **Privacy forms** for Device ID (Play Data safety, App Store answers) when the daily note ships;
  the iPhone manifest already lists it and Coarse Location (13.2, 14.1).
- **Store screenshots:** done. Retaken 11 Dec 2026 from 1.0.4 screens with the production engine's
  readings, both stores (`store/`, `docs/RELEASE-1.0.md` I3, E4).
- **Headline and day part disagree** (seen 6 Dec 2026, 10:19pm): headline "An even evening" over an
  Evening part labelled "A slow patch". Breaks the rule that every section agrees with the headline.
  Fixed in the engine 7 Dec 2026 (PR 10): evening and afternoon headlines follow the rows shown.
- **iPhone privacy manifest:** done. Other Diagnostic Data (not linked, our own error reports) is in
  `app/ios/Runner/PrivacyInfo.xcprivacy`, matching App Store Connect (`docs/RELEASE-1.0.md` B5).
- **Cleanup:** unused tables in `tools/make_readings.py` (`ACTIONS`, `AREA_GUIDE`, `AREA_STRONG`,
  `AREA_WEAK`, `AREA_LINE`, `SPLIT_FEEL`, `TARA_PLAIN`, `TOPIC`), and unused `Reading.dayShape`,
  `signGlyph`, `bandColor`. Safe to remove in one commit.
- **`flutter analyze`** runs again since the Mac moved to macOS 27 (5 Dec 2026). It reports about 36
  items, almost all older deprecation notes (`material.dart`, `anonKey`) plus two unused bits
  (`_isPast` in home, an unused import in `friend_screen.dart`); safe to tidy in one commit.

### 18.3 Content and product questions still open

- **One small thing:** the remedies were replaced on 5 Dec 2026 (D101) with a reviewed 90-item bank;
  the app shows it as "One small thing" (`SmallThingV5`) since the 6 Dec build.
- **"How you feel" on someone else's day** is still written in the second person.
- **Hindi or English only** (P14, with a Devanagari font question).
- **The first 1,000 users plan:** markets and ad setup (P18 to P20); costs noted in 0 and in the log.
- **Trademark filing:** before filing, the logo and the "Sitara" developer name need to be in place.
- **Sidereal or tropical signs for Western users:** settled for now by D90 (Western Sun chip plus
  Vedic Moon chip on the reveal); revisit if testers are confused.
- **Writer cost:** Sonnet chosen (D82); re-check when the monthly bill passes about ₹10,000 (around
  600 users with the night batch).
- **iPad:** not supported; decide if testers ask.
- Parked ideas from the reading redesign: "Ask about: Love, Family, Travel, Study" and an evening
  question "Anything on tomorrow?". Do not build, do not design out.

### 18.4 What earlier versions built (for orientation)

v0.3.0 (2 Dec 2026): intro subheading, name-only greeting, time-of-opening states, notification ask
moved down, remedy bridge with no planet labels, tappable planet and sign explainers, edit details,
the morning-or-night question, the "This day is for" people sheet, account interface, no prices,
warm-only trait lines, application id `today.sitara.app`. v0.4.0: Bindu logo as app and notification
icon, wordmark, third-person readings for other people. v0.5.0: the approved daily reading redesign,
slow motion theme, honest notification copy, Supabase anonymous accounts. Every version is in 19.

## 19. History

| Date | Tag | What changed |
| --- | --- | --- |
| 17 Dec 2026 | | PR 22 (handbook to 17 Dec) and PR 25 (reading lines v2 with Fable's copy audit fixes, live on the server since 2:12am IST) merged to `main` about 8:40pm IST on Hitesh's go. Engine and function source on `main` checked identical to the deployed code. The 12-month line on sitara.today/privacy confirmed live (sitara-web PR 10, merged 16 Dec). |
| 17 Dec 2026 | v1.0.5 released to the stores | PR 20 merged to `main` (1828f1a) and tagged `v1.0.5`. Build 31 submitted to App Review at 1:18am IST with the new App Store listing, approved and live on the App Store the same morning (subtitle, 5 screenshots; listing story from PR 24), and to the Play closed test at 1:20am IST with the matching Play listing. Privacy policy updated (sitara-web PR 10, 12-month rule and good-hour note). Server: reading lines v2 and Fable's copy fixes live (refresh v19, person v15, nightly v18, collect v18; 10.6), from PR 25, not yet on `main` |
| 17 Dec 2026 | 1.0.5 (build 31; TestFlight 17 Dec, 1:03am IST; not released) | Welcome screen: the stars make the bindu, then "How is your day?" as the headline, the promise in two smaller lines and Begin arrive one at a time, on the left, tap to skip (4.2). Kinder words in "You and Riya" (`docs/pair-view.md`). Times on one line. The note confirmation leaves by itself. The Today / Tomorrow switch on "You and Riya" no longer greys both buttons. No server change |
| 15 Dec 2026 | v1.0.5 (build 30; SQL 0012 run and person v13, events v8, notify v6 deployed 16 Dec; TestFlight 16 Dec; not released) | Welcome screen that says what Sitara does; consent line and agreement moved to the birth date screen; nothing counted before consent, setup events sent as they happen; daily note "When my good hour starts" option asked once after the first reading (SQL 0012 `note_mode`, `notify` `hourMinutes`); note registration fix (PR 23); friend who deleted their data returns to "added by you" (`person` `link_gone`); re-join without duplicates (SQL 0012 `accept_invite`, `sameFriend`); pair line glow for people added with a birth time; accounts unopened 12 months deleted (SQL 0012 cron); "Your people" and "Where you are today" titles (PR 19). `docs/NEXT-BUILD.md` 1.0.5 |
| 30 Nov 2026 | | Repo set up: CLAUDE.md, PRD, contracts, mocks, accuracy kit, Flutter scaffold written before Flutter was installed |
| 1 Dec 2026 | v0.1.0 | First run on emulator; Android folder generated; copy and layout iterations from Hitesh's reviews |
| 1 Dec 2026 | v0.1.1 | After Grok's review: one story per day, type-only hour block, chapters, only moved areas, plain Why, wider window for unknown birth time, coming-soon follow-up question |
| 1 Dec 2026 | v0.2.0 | Forecast-first voice ("It's the sky, not you, and it passes"), voice guide, what-the-hour-suits, when-it-gets-better look-ahead |
| 1 Dec 2026 | | App named "Sitara" on the home screen; INTERNET permission for fonts; release APK side-loaded on Hitesh's phone; this handbook |
| 12 Dec 2026 | 1.0.4 (build 29) | **Launch day.** Apple approved 1.0.4 and it went public on the App Store at 9:34am IST, replacing 1.0.1. Launch posts out about 2:27pm IST; sitara.today's install buttons point to the App Store, Android shows "coming soon" (sitara-web PR 9). Android 1.0.4 sent to the Play closed test, in Google's review; production can be applied for about 19 Dec |
| 11 Dec 2026 | 1.0.1 (build 21) | **First public release, iPhone.** Approved by Apple and released by Hitesh at 11:59pm IST. App Store id 6842907706. 1.0.4 (29) was submitted as an update on 12 Dec, 12:05am IST, and was live the same day, 9:34am IST (`docs/RELEASE-1.0.md` I6) |
| 11 Dec 2026 | 1.0.4 (build 29) | Same app as build 28 with the right version number inside it. Build 28 showed "Version 1.0.1" in Settings and sent 1.0.1 in usage and error counts, because `kAppVersion` was not raised with `pubspec.yaml`; `app/test/app_version_test.dart` now fails when they differ. Use 29, not 28, for the stores. No server change. On TestFlight 11 Dec, 11:41pm IST. Store screenshots retaken from this version the same night (`store/`). Sent to Google review for the Play closed test, with the new screenshots, 12 Dec |
| 11 Dec 2026 | 1.0.4 (build 28) | Rubber-band pull, visible Today reveal, plain pair words, Yesterday after a skipped day (8.3, 8.4, `docs/pair-view.md`). Built for testing from branch `claude/project-thread-ijce7r`, before merge. Server deployed from this branch on 11 Dec 2026 (person 12, refresh 17, events 7, nightly 16, collect 16; notify stays 5). Uploaded to TestFlight the same day, 10:59pm IST. To undo the deploy, redeploy those five from commit 7956355 (the 1.0.3 code that was live before), not from `main`: `main` does not have 1.0.3 yet and would also take away the 1.0.3 pair words |
| 9 Dec 2026 | 1.0.2 (build 24) | Yesterday on day one asks the server and waits while it is written, instead of "Your first day with Sitara is today" for the whole first visit (8.3, 10.4) |
| 9 Dec 2026 | 1.0.2 | Onboarding stutter fixed: the keyboard never moves while a screen fades (4.2). v0.9.7's keyboard wait read MediaQuery inside a Scaffold, which always says 0, so it never waited |
| 8 Dec 2026 | 1.0.1 (build 21) | In the evening Today keeps its own good hour, with "See tomorrow" (8.3, Hours). The build to submit to both stores |
| 8 Dec 2026 | (server) | Today's "Tomorrow's good hour" always matches the Tomorrow tab (`docs/ENGINE.md` section 11) |
| 9 Dec 2026 | (server) | Dumb-proof copy, round 1: 26 small things, 6 why lines, 15 good-hour lines (`docs/review/small-things-2026-12-09.md`). Live as refresh v14, person v9, nightly v13, collect v13 |
| 9 Dec 2026 | (server) | Dumb-proof copy, round 2: "slow patch" is the one name for Rahu kaal, no more "Otherwise,", clearer money, area, part, theme and good-hour lines, writer rule 15 (`docs/review/reading-copy-2026-12-09.md`). The app's "Leave empty" label waits for the next app build |
| 8 Dec 2026 | 1.0.0 (build 20) | A reinstall starts fresh on Android: backup is off (8.5). A deleted account opens the start screen instead of an error; a lost sign-in saves the details again. "Putting tomorrow in words" replaces "Writing tomorrow". Tested by Hitesh; TestFlight and tag `v1.0.0` 8 Dec |
| 7 Dec 2026 | 1.0.0 (build 19) | Ask Sitara's new example questions, and which one was showing when the field is tapped. On TestFlight 8 Dec, right after engine rules v2 went live |
| 7 Dec 2026 | 1.0.0 (build 18) | How Today arrives (8.3): greeting in the name row, the dot glides in 500ms, the Sitara mark on both launch screens, the app moves to the new day at midnight, "Writing their day", Reduce Motion on both phones. Fixes: no daily note card when the note is on; "You and Riya" no longer shows "Leo" when your Moon sign is not in your profile; "{name}" in someone else's good hour lines. iPhone privacy manifest lists error reports. Test APK first; stores after Hitesh's test |
| 6 Dec 2026 | v0.9.7 | Final fixes from the v0.9.6 tests (version code 17, branch `claude/final-fixes-*`): fonts bundled in the app (no Google call, no first-open font swap), date and time wheels no longer rebuild per tick, name step closes the keyboard before moving on (together: the stutter on the first screens); birth-time ask greets by first name; reveal shrinks to fit instead of overflowing, with a 25-case screen-size test; invite link preview image always served from `sitara.today/i/CODE/card.png` (sitara-web PR 6). "Find our hour" card never shows a lone "You ?" (fetches tomorrow's hour late in the day, whole no-hour card). Install source (Hitesh: "which ad or channel brought each install"): one `install` event per install from the Play referrer or an iPhone /get tap, daily note sent and failed counts, country split, SQL 0011 and website 0004. The Settings sound toggle was already removed in v0.9.4 |
| 6 Dec 2026 | (server) | Evening and afternoon headlines after the good hour follow the shown rows and name a stuck stretch ("An even evening, with a slow patch until 5:56pm."); engine only, branch `claude/headline-agree-*` |
| 6 Dec 2026 | v0.9.6 | Fixes from the v0.9.5 tests (branch `claude/error-states-*`): blank birthplace for an added person no longer hangs (falls back to their current city, then yours), 20 s limit with Try again on someone's day, iPhone share sheet (iOS 26 origin), close × on tall sheets, invite link preview image. Theme carry-over and no repeated headline across Yesterday, Today, Tomorrow; "if" part lines; stuck stretch in both parts; "Suits tomorrow's Moon"; one Coming soon pill on fake doors; About Sitara row; daily note ask previews tomorrow's note; share card in first person with the date and an invite link. Error plan (11.7): offline and slow lines, 10 s template fallback, unlinked error reports, Update screen, new alerts, SQL 0010 |
| 6 Dec 2026 | v0.9.6 | Error plan (offline, slow, save-failed lines, retry, Update card, ops_events), theme carry-over, share card in first person, About Sitara row, blank birthplace, iPhone share sheet and sheet close fixes (version code 16; TestFlight 0.9.6 (16)) |
| 6 Dec 2026 | v0.9.5 | Good wish build (version code 15; also the Yesterday "leans inward" fix and the daily note explainer) (branch `claude/project-thread-c7xj4i`, merged with the daily note explainer and One small thing): Jupiter's hour good wish card about once a week, share menu, writing sheet, "Remind me"; one people space after the reading with "Shown on your Today screen" switches; Ask Sitara after Why; hours and "What moved today" switch at 5pm; One small thing card; two invite messages with pre-filled date and place and a link preview card; joining friends' birth time kept private; first-party analytics (`events` function, SQL 0009, report views) |
| 5 Dec 2026 | | Everything merged to main (app v0.9.1, engine and server, iOS project, App Store listing, this handbook). Writer privacy fix: no name or account id sent to the model. Website smart links live. EU included from day 1; App Store Connect filled; Apple trader declaration submitted; GDPR policy parked until the storage build; brand and store asset pack with a tracker (`/mnt/project-files/assets/`) |
| 5 Dec 2026 | v0.9.2 | Google sign-in hidden until phase 2 (payments); Ask Sitara badge "Coming soon" and the sheet says "Not open yet. You're on the list, and we'll tell you here when it opens."; Yesterday's empty line reworded |
| 5 Dec 2026 | | Smart invites, app side (branch `invites-smart-links`): Ask shares `sitara.today/i/<code>`, invite links open the installed app on iPhone and Android, iPhone first open claims its invite, "Got an invite link?" removed, names with accents fixed |
| 5 Dec 2026 | v0.9.1 | Fixes from Hitesh's v0.9.0 review: Yesterday on day one says why, "Even all day" shown once instead of three labels, "A slow patch", new "Leave empty" line; server functions v3 live with D84 to D87 |
| 4 Dec 2026 | | This handbook rewritten as the single hand-over document: start-here summary, every decision, brand kit, mockups and screenshots in the repo, backend, daily note, iPhone, stores, website, glossary |
| 4 Dec 2026 | | Daily note built on its branch (D88, D89): server-sent push with the good hour, time picker, bowl tone; waits on Firebase |
| 4 Dec 2026 | | Four reading fixes decided (D84 to D87: first-day Yesterday, day-part labels, "Even all day", stuck-stretch copy); D90 keeps both sign chips on the reveal |
| 4 Dec 2026 | v0.9.0 | App wired to the real engine (version code 10): consent line, server storage (D83), Delete my data deletes the account, reveal reads the real chart, small-screen reveal fix |
| 4 Dec 2026 | | Engine server deployed on Supabase (refresh, nightly, collect; Sonnet writer; alerts); privacy policy with stored chart and /delete page live |
| 4 Dec 2026 | | Google Play store listing: short and full descriptions, 512 icon (mark scaled for Play), feature graphic, 8 framed screenshots of real v0.8.0 screens (`store/play/`); closed test 0.8.0 (9) submitted. App Store listing prepared (`store/appstore/`); TestFlight 0.8.0 (9) uploaded |
| 4 Dec 2026 | | iOS signing (team U74B27F6Y8) and the first signed App Store IPA, 0.8.0 build 9 (6, "Signing and TestFlight") |
| 4 Dec 2026 | | iOS project prepared on branch `ios-setup`: bundle id `today.sitara.app`, iPhone only, iOS 15, Bindu paper icon, paper launch screen, privacy manifest, Play Install Referrer guarded to Android (6, "Building for iOS") |
| 4 Dec 2026 | v0.8.0 | Yesterday · Today · Tomorrow on home, yesterday check-in, Ask Sitara door, "The day" tag, intro stars gather into the Bindu, then the home declutter (day pill, date above the headline, no drift on reading screens, Ask Sitara after the day, reworked check-in, "Add someone close") |
| 3 Dec 2026 | v0.7.1 | GeoNames city search, your city in the header, Licences, grants SQL, Settings tidy |
| 3 Dec 2026 | v0.7.0 | Friend loop (add a friend, You and Riya, Ask on WhatsApp, invite and consent, shared hours), saved profile, share card, Coming soon back on the reading |
| 2 Dec 2026 | v0.6.0 | Faster drift, constellation on sign reveals, nudge never on first visit, tappable day arc, Daily note time and reset hints in Settings |
| 2 Dec 2026 | v0.5.0 | Daily reading redesign (time-aware headline, theme line, day in parts, moved areas, one remedy, tagged Why), slow motion theme, honest notification copy, Supabase anonymous accounts |
| 2 Dec 2026 | v0.4.0 | Bindu logo and wordmark, intro headline fix, Edit in the people sheet, Get Sitara fix, third-person readings for others |
| 2 Dec 2026 | v0.3.0 | Phone feedback round: time-of-opening states, people sheet, edit details, morning-or-night question, remedy bridge, glossary explainers, account interface, notification ask on scroll, application id `today.sitara.app` |

## 20. Glossary

Plain definitions of every term this handbook and the code use. Astrology terms never appear in the
app's main copy (3); they live in the engine, in tappable explainers and in store keywords.

Names of screens, sheets and sections (Day line, People sheet, Pair view and so on) are in [`docs/SCREENS.md`](SCREENS.md), not here.

**Astrology (the engine's vocabulary)**

| Term | Meaning |
| --- | --- |
| Vedic astrology (Jyotish) | The Indian system Sitara uses underneath. It leans heavily on the Moon and on time-of-day cycles |
| Sidereal zodiac | Signs measured against the fixed stars. Vedic astrology uses it; Western astrology uses the tropical zodiac, which today sits about 24 degrees away, so a Western "Leo" is often a Vedic "Cancer" |
| Tropical zodiac | The Western zodiac, tied to the seasons. Sitara shows the Western Sun sign once, on the reveal, as a familiar anchor (D90) |
| Lahiri ayanamsa | The standard correction (about 24 degrees in 2026) that converts tropical positions to sidereal ones. India's government almanac uses it |
| Sun sign, Moon sign | The sign the Sun or the Moon was in at birth. Vedic readings lead with the Moon sign (D27, D28). Always labelled, never a bare "Leo" |
| Lagna (ascendant) | The sign rising on the eastern horizon at the birth moment. Needs an exact birth time, so it is null when the time is unknown |
| Nakshatra | One of 27 slices of the sky the Moon passes through, about one a day |
| Tara (tara bala) | How today's Moon nakshatra relates to the birth nakshatra, in a cycle of nine; some are easy, some are hard. Needs the birth Moon, so it is skipped with an unknown time |
| Chandra bala | How today's Moon sign sits relative to the birth Moon sign (which house it falls in, counted from it) |
| Dasha (Vimshottari) | A 120-year timeline of planetary periods computed from the birth Moon; the current period colours longer stretches |
| Hora | A planetary hour. From sunrise, the day is cut into 12 equal parts (and the night into 12), each ruled by a planet in a fixed order. The good hour is chosen from these |
| Rahu Kaal, Yamaganda, Gulika | Daily stretches (about 90 minutes each) traditionally avoided for new starts. The engine keeps the good hour out of them |
| Choghadiya | Another split of day and night into eight parts, each rated; used as a tie-breaker |
| Tithi | The lunar day, from the angle between Sun and Moon (30 a month) |
| Yoga (panchang) | A daily value from the Sun and Moon positions added together; one of the five almanac elements |
| Panchang | The Hindu almanac: tithi, weekday, nakshatra, yoga and karana |
| Muhurat | An auspicious moment chosen for an event. The paid "Planning something big?" read is a plain-language muhurat |
| Rahu, Ketu | The Moon's two orbital nodes, treated as shadow planets |
| Swiss Ephemeris | The reference astronomy library used to check the engine's accuracy (`tools/api-eval/`); not shipped, because of its AGPL licence |
| Jagannatha Hora | Free Windows astrology software used as a public reference; the planned 8-chart check against it was skipped (no Windows PC) |

**Product words**

| Term | Meaning |
| --- | --- |
| The good hour | The stretch of the day, to the minute, that suits the person best, with what it suits. The heart of the product |
| The day | The reading's one-line theme for the day (its label on screen) |
| Band | The day's or a part's feel on a five-step scale, shown in words, never as numbers |
| Day parts | The day cut where the Moon changes nakshatra or sign, each with a label (D85) |
| Daily note | The one push notification a day (12) |
| Fake door | A button for a feature that is not built yet, which counts taps to measure demand (Ask Sitara, Coming soon) |
| Friend loop | Adding someone close, inviting them on WhatsApp and seeing the hour you share (8.4, D62) |
| D-number, P-number | A decided rule, or a proposal only, in the decisions log (2) |
| G1, G2 | The governing principles: value before friction and no dark patterns; login only when it gives real value |

**Engineering and services**

| Term | Meaning |
| --- | --- |
| Flutter, Dart | The cross-platform app framework and its language; one codebase for Android and iPhone |
| Supabase | Hosted Postgres database with accounts, row-level security, server functions and scheduled jobs (11) |
| Anonymous account | A real account created silently on first open, with no email or password (D47) |
| RLS (row-level security) | Database rules that let each signed-in person read only their own rows |
| Security-definer function | A database function that runs with its owner's rights, so the app can do one narrow thing (like accept an invite) without broad table access |
| Edge Function | A small server program on Supabase (Deno, TypeScript): `refresh`, `nightly`, `collect`, `notify` |
| pg_cron | The database's scheduler, which calls the Edge Functions on a timetable |
| Vault | Supabase's encrypted store for secrets the database itself needs |
| Message Batches API | Anthropic's half-price overnight batch mode, which the `nightly` job uses |
| Validator, template fallback | The checks every AI-written line must pass (no invented times, banned words, dashes), and the plain templated reading kept if writing fails |
| Resend | The email service that sends alerts |
| FCM | Firebase Cloud Messaging, Google's push service; also relays to Apple's |
| APNs | Apple Push Notification service; needs a `.p8` key from the Apple Developer account |
| Notification channel | Android's per-type notification settings; its sound is fixed once created (12.5) |
| Install Referrer | Play's way of passing link parameters to an app on first launch; iPhones have no equivalent (13.3) |
| AASA, assetlinks.json | The files on sitara.today that let iPhone and Android open matching links in the app |
| AAB, IPA | The Android App Bundle and iOS app archive uploaded to the stores |
| Version code, build number | The whole number after `+` in `pubspec.yaml`; must rise on every upload |
| Closed testing | Play's invite-only track; new personal accounts need 12 testers for 14 days before production |
| TestFlight | Apple's beta app; internal testers need no review, external testers need a beta review |
| Data safety, App Privacy label | The privacy forms Play and Apple show on the store page |
| PrivacyInfo.xcprivacy | The privacy manifest inside the iPhone app, which must match the App Privacy label |
| Guideline 4.3(b) | Apple's rule against apps in saturated categories such as astrology (14.3) |
| DPDP Act | India's Digital Personal Data Protection Act 2023; birth details are personal data under it |
| D7, D30 | The share of new users still opening the app 7 and 30 days later. Targets: above 25% and above 10% |
| Opt-in rate | The share of users who allow the daily note. Target above 60% |
