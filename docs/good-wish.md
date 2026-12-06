# The good wish, the people space and the birth-time invite (6 Dec 2026)

This is the complete guide to three connected pieces built together on 6 Dec 2026: the good wish,
the people space on Today, and the two invite messages. It is written so a new developer, or the CEO,
can understand what was built and why, and change it, without asking anyone.

- Approved design (Hitesh, 6 Dec 2026, "Okay. I am good."): https://claude.ai/artifact/6EQYJjaEtfErMTNUYSin4p
  (file `/mnt/project-files/share/good-wish-proposal.html` in the project files).
- Reviewed line bank with the reason for every keep, edit and cut:
  `/mnt/project-files/share/good-wish-bank-reviewed.csv` (Grok drafted, Claude reviewed, Hitesh approved).
- Analytics, which shipped in the same build: `docs/analytics.md`.

## 1. What the person sees

**The good wish.** In Vedic tradition every hour of the day belongs to one of seven planets, in a
fixed order that starts at sunrise (these hours are called horas). Jupiter's hour is traditionally the
hour of blessings and generosity. About once a week, after your own reading, a soft card says:

> **A good wish**
> In Vedic tradition, Jupiter's hour is the hour of blessings and generosity.
> Riya might like a kind word today.
> Jupiter's hour  4:08 to 5:03pm
> [ Remind me at 4:08pm ]
> Not today

During the hour the button becomes "Send Riya a good wish" and the time row says "Jupiter's hour is on
now, until 5:03pm". When nobody can be named, the person line is an open one ("Is there someone you
would like to send a good wish to today?") and the button "Send a good wish". After sending, the card
folds to one line: "Sent. Your good wish is on its way to Riya." No count, no streak, no "send another".
Tapping "Jupiter" opens a short sheet explaining horas, today's Jupiter hour in your city, and "This is
a tradition, not a promise."

**Sending any time.** The share icon next to your name opens a menu: "Send a good wish", "Find our
hour", "Share today's card". Each person's day has "Send Riya a good wish". The writing sheet asks "Who
is it for?" (your people, or "Someone else"), offers three starters that fit the time of day, lets you
write your own words, shows the card that will be sent, and "Send" opens the phone's own share options
(Messages, WhatsApp and others). Sitara never sends anything by itself.

**The people space.** One space after your reading that shows one thing: the "See your day with someone
you love" tile when nobody is added; "Your people today" (at most two people, with the hours you share)
when people are added; or the good wish card with one line of shared hours under it on a wish day.

**The invites.** "Ask Riya" (Riya added without a birth time) and "Find our hour" (a friend not on your
list) each have their own message, described in section 6.
Their link preview card shows your good hour today, or tomorrow's once today's has passed (the sheet
fetches tomorrow if needed, v0.9.7); with no hour it reads "FIND OUR HOUR / The hour that suits us both"
(handbook 8.4).

## 2. Why it was built this way (the decisions)

| Decision | Why |
| --- | --- |
| Your own reading first; anything about other people after it | Hitesh: "I want to read about me first." The shared hours line used to sit under the headline and grew with every person added. |
| One people space that shows one thing | Keeps Today the same length every day (calm, predictable). Settings would bury it. Adding a wish card and a "Send a good wish" row would have lengthened the scroll. |
| At most two people on Today, chosen with switches | People add someone because they care; seeing that person's hour should be one glance away, but a long list breaks "me first". |
| Ask Sitara after "Why this reading?" | Your reading reads in one go (agreed 6 Dec). |
| Hours block and "What moved today" switch at 5pm, not when the good hour ends | A morning good hour put tomorrow's hour on top at 10am and hid a Leave empty window still ahead. 5pm matches the headline (Hitesh delegated the call). |
| A card about once a week, not daily | Jupiter has three or four hours every day, so the hour alone is not rare. Rarity keeps it a small surprise, not a feature to dismiss (G1, no dark patterns). |
| The card never says why someone is named | Lines like "Riya's day looks slower" read as Sitara reporting on a friend who never agreed to it (Grok's review). Slower days still decide who is named. |
| No figurative images in any line | Hitesh, 6 Dec: "travel softly" and "holding good wishes gently" read wrong. Story lines state the tradition plainly; softness comes from the design. |
| Copy must be "dumb proof" | No "it", "one", "this", "that" or "yours" pointing to another sentence; times never inside a card sentence (own row); starters fit the time shown. Test: would a 12-year-old or a non-native speaker understand it on one read? |
| Curated bank, not live AI | The line names a friend, and the AI writer never receives names. Every line people see has been read by Hitesh first. Costs nothing per day. |
| One "Send" button opening the phone's share options | WhatsApp is about 30% in the US (texting leads), 65 to 85% in the UK, about 70% in India. The share sheet already puts each person's usual app first. |
| Words printed on the wish card | Meta's apps may keep only the picture when a picture and text are shared together (share_plus issue 2897). |
| Invites go as text only, with the card as the link preview | The link must survive every app; WhatsApp and iMessage fetch the preview image from sitara.today/i/CODE/card.png (since v0.9.7: a website route that streams the stored card, or the general image if there is none; handbook 8.4). |
| "Hitesh won't see your birth time" (not "birth details") | The birth date and place do reach the inviter (to show the friend's day), so "birth details" would be false. The time now never leaves the friend's account (section 7). |

## 3. How the work is split between server and phone

People you add live only on the phone (D62), so the server never knows who Riya is.

**Engine (server), written once into Today's reading** (`engine/src/wish.ts`, `engine/src/wishlines.ts`):

- `jupiterHours(daily)`: today's Jupiter horas that start between 9:00 and 21:00 local (waking hours)
  and do not overlap Rahu kaal, Yamaganda or Gulika (the three windows the app marks "go gently").
  Depends only on the city and the date, so it works without a birth time. None: `home.wish` is null.
- `wishBlock(uid, daily, seen)`: the hours, `thursday` (Jupiter's own weekday), one story line (Thursday
  stories first on Thursdays), three person lines with `{name}`, one open line, and up to 12 starters
  (6 for any time, 3 each tagged day, afternoon, evening, night).
- **No repeats.** Each bank is rotated per person and day (`pickIndex`). Ids the person was shown
  recently go last: the last 16 story ids (about 4 months at one card a week; 20 story lines outside
  Thursdays), 12 person, 8 open, 15 starter. "Shown" is `profiles.wish_seen`, which the `events` function
  fills when the app reports `wish_shown` with the line ids, so a week without a card uses up nothing.
- Never in someone else's day (`personDays`), never in the AI writer's prompt.

**Phone** (`app/lib/features/home/good_wish.dart`):

- `decideWish`: whether today's card shows and who it names (section 4); fills `{name}`.
- `GoodWishCard`, `showJupiterSheet`, `showWishComposer`, `WishCardImage`, `showShareMenu`, `PeopleSpace`.
- `services/reminder.dart`: "Remind me", one local notification at the hour's start.
- The card's memory (`LocalStore.wishState`): when the last card showed, whether anyone acted on it,
  missed cards in a row, who was named when, today's decision. On the phone only; Delete my data clears it.

## 4. When the weekly card shows

| Rule | Detail |
| --- | --- |
| The hour | The first of today's suggestable Jupiter hours that has not ended (engine rule above). |
| Not yet | Never in the first 3 days with Sitara (counted from the consent date). |
| How often | At most once in 7 days. |
| Backing off | A card nobody acted on (no Remind, no writing, no send; "Not today" counts as no action) is a miss. Two misses in a row: wait 14 days. Four: wait 28. Any action resets it. |
| Who it names | Someone switched on for Today whose own day today is in one of the two slower bands (`rough`, `careful`; about 1 day in 7 per person, D80), whose Moon sign is settled, and who was not named in the last 30 days; the one named longest ago first. Their day comes from the `person` function (D100: sent without a name, stored nowhere). |
| Nobody to name | The open card. Thursdays (Jupiter's own day) get first pick: on other days it shows only after 10 days without a card, so someone who never opens on a Thursday still sees one. |
| Same day | Once decided, the same card all day. After "Not today", nothing more that day. When the hour ends, the card goes away (the "Sent" line stays). |
| Never | On someone else's day, on Yesterday or Tomorrow, or in the daily note. |
| Sending any time | Not limited at all, from the share menu and each person's day. |

The decision is made when Today is built with the people space; that is also when `wish_shown` is sent.

## 5. The line bank and copy rules

Banks (`engine/src/wishlines.ts`, generated from the reviewed CSV): 26 story lines (20 for any day, 6 for
Thursdays), 20 person lines, 12 open lines, 55 starters. Starter tags and when they show: `any` always;
`day` before 5pm; `afternoon` 12 to 5pm; `evening` from 5pm; `night` from 8pm. Starters with `{name}`
are left out when writing to "Someone else". If today has no wish block, three fallback starters are
built into the app.

Copy rules, enforced by `engine/test/wish.test.ts` where they can be checked mechanically (no em dashes,
no times inside lines, no figurative words from a banned list, `{name}` only where allowed) and by
review otherwise: see the table in section 2 and `docs/voice-guide.md`.

To refresh the bank: draft with Sonnet or Grok, review every line against the rules, have Hitesh pick,
regenerate `wishlines.ts`, keep old ids for lines that stay (so the no-repeat memory still works), run
the tests, redeploy the engine.

## 6. The two invite messages

| | Story 1: `birth_time` | Story 2: `new` |
| --- | --- | --- |
| Where | "Ask Riya" on Riya's screen or day (Riya added without a birth time) | "Find our hour" in the share menu |
| Message | "Hi Riya, I've been using an app called Sitara that shows the best hours in each day. I added your birth date to find the hours that suit us both. For the exact hour it needs your birth time. Could you add it here? I won't see it." + link | "I've been using Sitara, an app that shows the best hour in each day. My good hour today is 4:40 to 5:35pm. Want to find an hour that suits us both? Add your birth details here. I won't see your birth time." + link |
| Pre-fill | Riya's birth date and place (as you typed them) travel with the invite | None |
| Friend's first screen | "FROM HITESH", "Hitesh asked for your birth time", button "Add my birth time" | "Hitesh wants to find your shared hour" above the usual intro |
| Link | `sitara.today/i/CODE?f=Hitesh&s=b` | `...&s=n` |

Story 2's hour: today's if it has not ended, else tomorrow's, else the sentence is dropped. When a story 2
friend joins, they are added to your list as joined (`_friendLoop`).

The sheet shows the message and the link preview card (your first name and good hour, a question mark
for theirs, nothing about the friend). Send uploads the card to Supabase Storage (`invite-cards`, file
`<code>.png`) and shares the message as text only. The website serves the card to link-preview fetchers
(WhatsApp, iMessage, RCS); people who tap still go straight to the store (decided 5 Dec).

## 7. Privacy

- Who got a wish, and when, stays on the phone. The wish text goes from the keyboard to the messaging
  app and never reaches our servers. The friend learns nothing about their chart or day from a wish.
- Usage events carry line ids and counts only (`docs/analytics.md`).
- **New: invite pre-fill.** In story 1 the birth date and place you typed for Riya are stored with the
  invite (`invites.prefill`), shown only to whoever opens that invite code, cleared when Riya joins and
  after 30 days at most (daily job `sitara-invite-prefill`). Never a birth time, never a name. Needs a
  privacy policy sentence (draft below).
- **New: the joining friend's birth time stays with them.** `accept_invite` receives the friend's birth
  date, place and city, not the time. The exact shared hour comes from the server, which reads the
  friend's own saved chart for that one calculation (`person` with `link`) and returns only the hour.
- The link preview card shows only your first name and your good hour.

Draft privacy policy sentences (for Hitesh to approve; the website thread puts them live with the build):

> When you invite someone you added, the birth date and birth place you entered for them are sent with
> the invite so they do not have to type them again. They are shown only to the person who opens your
> invite, and deleted when that person joins or after 30 days.
>
> When you join from someone's invite, they see the hour you share each day. Your birth time is never
> shared with them.

## 8. Code map

| Piece | File |
| --- | --- |
| Hours and lines | `engine/src/wish.ts`, `engine/src/wishlines.ts`, wired in `engine/src/server/day.ts` (`makeReading`, `factsOf`) |
| No-repeat memory | `profiles.wish_seen` (0009), updated in `supabase/functions/events/index.ts` |
| Joined friend's shared hour | `supabase/functions/person/index.ts` (`link`) |
| Reading model | `Reading.wish`, `WishBlock`, `WishLine` in `app/lib/data/models.dart` |
| Card, sheets, people space | `app/lib/features/home/good_wish.dart` |
| Invites | `app/lib/features/people/invite_compose.dart`, `services/invites.dart`, `invite_consent.dart`, `onboarding/intro_step.dart` |
| Switches | `features/people/day_for_sheet.dart`, `Person.showOnToday`, `ProfileController.onToday` / `addPerson` |
| Reminder | `app/lib/services/reminder.dart` (flutter_local_notifications + timezone; Android desugaring and two receivers in `AndroidManifest.xml`) |
| Preview card on the website | sitara-web `functions/i/[code].js` |
| Tests | `engine/test/wish.test.ts`, `app/test/good_wish_test.dart` |

## 9. Parked (not built, on purpose)

- Wishes as a game ("7 wishes in 7 days"): against D62 (no streaks) and G1; a wish sent to finish a
  challenge stops being a gift. Alternatives to discuss: birthdays of added people, shared festivals,
  a private keepsake of wishes sent.
- Birthdays of added people as their own engagement flow (Hitesh likes it; its own discussion).
- Grok's "help me say it" AI button: drafts would often contain a name, and the AI writer never gets names.
- "Your wish time" (an inward feature seen elsewhere): if built, call it an intention, so "wish" stays
  with the outward good wish.
