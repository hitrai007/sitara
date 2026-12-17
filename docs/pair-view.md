# "You and Riya" with substance, and pull to refresh (1.0.3, motion and words refined in 1.0.4)

Status: built on branch `claude/project-thread-ijce7r` (11 Dec 2026), approved by Hitesh ("Good to go
from my side", 11 Dec 2026, 8:34am IST) after the mockup canvas
https://claude.ai/artifact/DZevPYEYW6ydjSNq6bmdUb and reviews by Fable and Grok. Ships in app 1.0.3, after
1.0.2 (25) goes out untouched. The server part goes live with the next deploy of the `person` function.

Words used here:
- **Pair view** = the "You and Riya" screen (`app/lib/features/people/friend_screen.dart`).
- **Joined** = the friend tapped your WhatsApp invite and said yes in their own Sitara (`friend_links`).
- **Hour together** (also "shared hour") = an hour of the day that suits both people, picked by
  `engine/src/pair.ts`.
- **Hora** = the traditional planetary hour; each hour of the day belongs to one planet, and that planet
  decides what the hour suits.

## 1. Why this was built

Hitesh tested 1.0.2 (25) on 10 Dec with Richa joined and found the pair view thin and confusing:

1. **Richa's day showed "Richa's good window was 5 to 7pm", different from Richa's own phone.** A joined
   friend's birth time never reaches the inviter's phone (the join screen promises "Hitesh won't see your
   birth time"), so their day on your phone is worked out without it. With no birth time the engine gives
   a broad window, not an exact hour, so it differs from their real one. The note above it promised
   "You see the hour you share", but that hour was not on the screen at all.
2. **No hour together anywhere.** The server worked it out from Richa's real chart, but only between
   7:30am and 8pm, and the app hid it once it had ended, so at 9pm nothing showed. The server also sent
   tomorrow's hour together, and the app never showed it.
3. **"You and Richa" was one generic line and one sentence** ("An easier evening for you both").
4. **A friend joining only showed after closing and reopening the app.** The join check ran only when
   Home first opened, and there was no refresh gesture.

Hitesh's goal: "When I am seeing my day with someone, I need more meat. More things to do or not to do.
Something I can take a screenshot of and share with that someone."

## 2. The pair view

Top to bottom:

1. "JOINED" or "ADDED BY YOU", "You and Riya", the Moon-sign line and chips. Since build 31 the four
   lines for pairs whose elements differ say what each one brings ("One of you brings the spark, the
   other brings the calm. A warm mix.") instead of "Different rhythms: ... Give each other a little
   room.", which read like a verdict on the relationship (Hitesh, 16 Dec 2026).
2. **Today / Tomorrow** switch.
3. **Your hour together**, large, in your city's time. When the friend lives elsewhere, their own clock
   time under it ("Richa's time in London: 12:30 to 1:30pm"). Then "Good for {what it suits}." and "You
   are both in an easy stretch then."
   - **The kinder words (build 31, Hitesh 16 Dec 2026).** The headline is never an absence: it names
     what suits you both next, and never invents an hour. One function decides it, `hourHeadFor` in
     `friend_screen.dart`, used by both this screen and the Home card:
     - **During the hour**: "Now, until 7pm" instead of the span, so the best moment of the day says so.
     - **After the hour**: it stays on Today (the 11 Dec rule) but leads with tomorrow: "Tomorrow, 6 to
       7pm suits you both." and, small and grey, "Today's was 6 to 7pm.", then "See tomorrow together".
       Without an hour tomorrow: "Tomorrow morning suits you both."
     - **No hour suits both**: the label becomes "YOUR TIME TOGETHER" and the headline is the easiest
       part still ahead: "The morning suits you both." / "A good time for plans together."; with only
       steady parts left, "A steady afternoon for you both." / "Good for ordinary plans together."; with
       only slow parts left, "A quiet day for you two." / "A day for simple plans and an easy pace."
     - **Today over, no hour today**: "Tomorrow, 6 to 7pm suits you both." (or "Tomorrow morning ...")
       with "Today is complete." and "See tomorrow together".
     - Why: Hitesh found "No hour suits you both today." under "Different rhythms" disheartening; it
       broke the comforting experience. Fable reviewed the lines (no "easiest", which implies the rest
       is hard; no "It's the day, not you", which answers an accusation nobody made).
     - **Tomorrow has nothing easy** (after the day): "A steady day for you both tomorrow." or "A quiet day
       for you two tomorrow.", because a steady part does not "suit" you both.
     - **No hour, and the friend joined before 1.0.3** (only the hour is shared): "Go with the time that
       works for you both." / "No single hour stands out today." Nothing is claimed about the day.
     - On a day with no hour but parts still ahead, tomorrow's hour is added in grey when there is one.
     - The screen checks the clock once a minute, so "Now" starts and ends on time while it is open.
   - **Friend not joined and no birth time**: the same headlines, then "Ask Riya for the
     exact hour".
4. **Your day together**: Morning, Afternoon, Evening as "Easy for you both", "Even" or "Slow for you
   both". Parts that are over keep their word, dimmed (they read "done" until build 31: three "done"s at
   night read like a closed shop).
5. **Good for you two**: 2 or 3 lines. **Go easy on**: at most 2 lines, and hidden once the whole day
   is over (build 31), since cautions for a finished day only weigh.
6. **Send this to Riya**: the card (section 3). Shown only while the hour is still ahead.
7. "See Riya's day", the paid "How you two really are together" door, the privacy line.

### Where the words come from

`engine/src/paircontent.ts` (server side, so lines can change without an app release):

- **What the hour suits** comes from the hour's planet (Sun, Moon, Mars, Mercury, Jupiter, Venus,
  Saturn): three ideas each for two people in the same city, one call idea each for people apart. Ideas
  marked daylight are never offered for an hour after sunset. Each idea has an invitation for the card
  ("Dinner, or chai?").
- **The day together** comes from both people's bands per part: easy for both, slow for both (careful or
  rough for both), otherwise "Even".
- **Good for you two** comes from life areas (people, how you feel, work, money) that score well for
  both today, topped up with general lines so there are always two.
- **Easier another day** comes from a part that is slow for both, and areas that score low for both.
- The choice between lines is a fixed hash of the date, so both phones and every open see the same words.

### The rules every pair line keeps (and why)

- **Fits any pair**: partner, parent, flatmate, friend, colleague. Never assumes you live together.
  Hitesh caught "Sorting one home thing you keep putting off" (11 Dec): Richa could be a mum or a colleague.
- **Never split per person.** "Easy for you, slow for them" reads as blame, and it would let you work out
  the friend's own day. The server no longer even sends each person's own band (section 5).
- **"Easier another day" names no topic** (no money, family, future, "the talk"), only pace and plans
  ("Packed schedules. Leave some room in the day."). Grok's point: a line like "money talks can wait"
  gets quoted mid-argument. The heading is "Easier another day", not "Better left", which sounds like a ruling.
- Says what a time suits, never what will happen. No money, health or legal advice. Nothing risky.
  No em dashes. No pronouns that could be misread.
- Engine tests (`engine/test/server.test.ts`, "pair words") check these over 40 days, same city and apart.


### The plain-words pass (1.0.4)

Every pair line was rewritten in plain words after Hitesh found "Easier another day", "Cramming too much
in" and "one shared job in one go" unclear, then reviewed line by line by Fable (11 Dec 2026). The full
before and after list, with the reason for each line, is in the mockup
(https://claude.ai/artifact/A9tDFudBkFb133RBPdXRJh, "Every pair line"). What changed, in short:

- **"Easier another day" became "Go easy on"**, and every line under it reads after that heading ("A busy
  schedule. Leave free time in the day."). The field is still called `easier` so older apps read it.
- **A part that repeats the one before says "Still easy"** (also "Still even", "Still slow"), the same rule
  as your own reading. Each part also carries a `tone` (easy, even, slow) for its colour.
- **No idioms** ("my treat", "proper", "putting off", "on your plate", "room"), **no vague "it"**,
  **nothing romantic by accident** ("dates", "something new together") and nothing that hints at a problem
  ("how the other is really doing").
- **Meal asks follow the clock**: before 11am "Breakfast?", 11am to 2pm "Lunch?", 2 to 6pm "Tea or
  coffee?", from 6pm "Dinner?". Before, a 10am hour could say "Dinner, or chai?".
- **Lines never contradict on one screen** (rules in `pairWords`): G1, a day that says "Big decisions. Save
  those for another day." shows no deciding idea; G2, when the hour starts at 6pm or later, "A late, busy
  evening" gives way to the plain line; G3, no two lines say "plan"; and no "Good for you two" line echoes
  the hour's own words. G4 is on the phone: the WhatsApp text says "A good hour for us today: 6 to 7pm."
  rather than "Our hour", because the friend may not have the app.

## 3. The card ("Send this to Riya")

Since 1.0.4 the card is as tall as its words, never shorter than square, with the group centred: the
1.0.3 card was a fixed tall 4:5 shape with a spacer, which left an empty gap on short days (Hitesh).

A 4:5 image, drawn on the phone (`showPairCard` in `friend_screen.dart`). It reads as an invitation, not
a report (Fable and Grok): the date, "Hitesh and Richa", "OUR HOUR TOGETHER" (or "OUR HOUR TOMORROW"),
the hour (both clocks when apart: "6 to 7pm for me", "12:30 to 1:30pm for you"), the invitation and what
the hour suits, the day together as three bars, one "Also good for us" line, the Sitara wordmark and
sitara.today. **Never** anything to hold off on, no signs, no birth details. The message text is first
person with the day said plainly ("Our hour today is 6 to 7pm. Dinner, or chai?"), using the friend's
own clock when they live elsewhere ("... your time."). Logged as `share_card` with `what: pair`.

## 4. Pull to refresh

**Where:** Home (your day on Yesterday, Today and Tomorrow, and someone else's day) and the pair view.
Not onboarding or Settings.

**What a pull really checks:** friends who joined from your invites, your readings on the server
(`Engine.pull`), a new day in your city, and on someone's day their day again (`PersonDays.forget`). The
same join check now also runs, silently, every time the app comes back to the screen; it speaks only if
someone joined.

**What you see, since 1.0.4** (`app/lib/widgets/pull_refresh.dart`, `DayLine` in
`app/lib/widgets/starfield.dart`; mockup https://claude.ai/artifact/A9tDFudBkFb133RBPdXRJh, every
detail below tried and chosen by Hitesh on 11 Dec 2026):
- **The day switch stays still.** In 1.0.3 the whole page slid down, tab bar included, and the dot fell on
  its own under an unmoved line (Hitesh: "looks bad"). Now the scroll view never goes past the top
  (`TopBandPhysics`; iOS still bounces at the bottom). A pull past the top becomes a stretch, in pixels.
- **The day line stretches like a rubber band pinned at both screen edges**, deepest under the Bindu dot,
  wherever the dot is on the line. Everything below the line rides down with the dot (`PullFollow`, a
  growing top padding). The further you pull, the harder it gets (96px at most, `bandStretch`).
- **The shape is "Line B"**: a soft round belly under the dot, with ends that leave their pins at a slight
  angle. Hitesh tried three: a pure soft curve (ends looked stiff and flat), a straight elastic (lost the
  drama), and Line B, which he chose.
- **Corners.** After 10pm the dot rests on the right end of the line and from midnight to sunrise on the
  left end, right on a pin, with no room to stretch. So as the pull starts, the stretch point glides in to
  18% from the edge, and glides back as the line settles. The overshoot uses the same glide, so the ends
  never come loose (a mockup bug Hitesh caught at 12:30am).
- **Let go and it snaps straight back** with one small overshoot (an underdamped spring), never pausing
  halfway. The 1.0.3 design held the line low while the check ran; Hitesh read that as a stall. If the
  pull was past the arming point (about 100px of finger travel), the dot breathes in its own place on the
  line while the check runs (at least 600ms), then the line of text appears.
- **A quick fling back to the top** gives the line the same springy stretch (the fling's speed becomes the
  spring's push), so the bounce and the pull feel like one thing.
- **Reduce Motion:** no stretch and no bounce; the line of text simply appears.
- **The pair view** has its own day line now (section 4b), and it stretches exactly the same way.
- One light haptic tick when a release would refresh. Nothing on "no change".
- Then one line in the greeting's place under the arc for 5 to 6 seconds (they never show together). The
  line is read out to screen readers, which also get a Refresh action because they cannot pull. With
  Reduce Motion the dot does not breathe and the line simply appears.

**The lines** (`app/lib/core/refresh_lines.dart`):
- Something that really changed comes first and never uses up a turn: "Richa joined. Your hour together
  is ready." / "A new day has started. This is today's reading." / "Can't connect right now. This is the
  reading you already have." / "Back online. Your reading is the same as before."
- Otherwise, **two lines per visit**. The first pull: the reading is the same ("Still today's reading. It
  stays the same all day."). The second: something useful ("Tomorrow's reading is on the Tomorrow tab,
  whenever you want it."). Every later pull in that visit repeats the second line.
- Which pair of lines shows depends on the moment, never on how often you pull: a normal day (two sets,
  alternating by date), a slower day, 11pm to midnight, midnight to 4am, the Tomorrow tab, Yesterday,
  someone else's day, the pair view.
- One count per visit **across all screens**, so switching tabs does not hand out fresh lines. A visit is
  the greeting's visit (a launch, or a return after 30 minutes away). A pull within 2 seconds of the last
  does not move on.

**Why two lines:** Hitesh wanted the pull to feel like a short conversation with Sitara. Grok called a new
line on every pull a slot machine (a variable reward that invites pulling for its own sake, against G1,
no dark patterns) and wanted one line; Fable was fine with three. Two lines, chosen by the moment,
keep the personality with nothing left to farm. No first person "I": Sitara does not speak as "I" anywhere.

## 4b. The pair view's day line (1.0.4)

`app/lib/widgets/pair_line.dart`. **The solid Bindu dot always means now, on every screen** (Hitesh,
11 Dec 2026): people learn on Home that the dot is the time now, so a dot that settled at 6pm while it is
noon would break that. So on "You and Riya":

- The bindu sits at now on Today, and at the start of the line on Tomorrow (as on your own Tomorrow).
- **Your hour together is a soft violet glow on the line itself**: a flat, wide, low-alpha stroke with soft
  ends, no blur (Fable: a neon glow looks cheap). Once the hour has passed it turns a quiet grey violet.
- **The meeting**, the first time you open the pair view each day (`LocalStore.pairMet`): the bindu gives
  one soft pulse (0 to 300ms) so the eye lands on now; two small hollow rings, one for each of you, fade in
  at the ends (400ms), glide in (to 1300ms), turn violet over the last 30% of the way, meet inside the hour
  and dissolve (to 1550ms) as the glow blooms outward from where they met (to 1800ms). Then everything is
  still. A ring passes behind the bindu.
- **Why rings and these colours.** Hitesh first liked two dots merging into one bindu, then saw the
  problem above. His next idea was two lighter coloured dots; Fable's view was that any filled dot reads as
  a bindu at a glance, so for a moment there would be three "nows" on the line, and hollow rings are a
  different kind of thing. Hitesh compared both in the mockup and chose the rings. Clay (#B8776A) and teal
  (#4F8A99) were picked to avoid pink and blue, so the pair never reads as a gender pair.
- **The meeting on Tomorrow (build 31, 16 Dec 2026).** When today has no hour together still to come
  (none today, or it has passed), the meeting also plays once on the Tomorrow tab, because tomorrow's
  hour is then the one that matters and the screen already points there. It has its own slot
  (`pair_met_<id>_next`), so it plays again on the real day. While today's hour is still ahead,
  Tomorrow stays still, as before. Why: Hitesh saw the meeting on Today but not on Tomorrow and asked
  why; he left the call to Claude (`pairMeetsOn` in `friend_screen.dart`).
- **When now is inside the hour**, the bindu breathes slowly there (about 4 seconds a breath).
- **No hour, or a friend who has not joined:** no glow and no rings, just the bindu. The meeting is the
  reward for joining. Reduce Motion: no meeting; the glow is simply there.

## 5. Privacy and consent

A joined friend agreed to: "Hitesh will see the hour you share each day." The day together and its lines
are worked out from both charts, so they say a little more than the hour. From 1.0.3:

- The join sheet says: "Hitesh will see **your hour and your day together**. Hitesh won't see your birth
  time. You can remove the link anytime." The intro line for invited people says the same.
- The joiner's app stores `consent: 2` with the details it shares (`joinerDetails`). The `person` function
  gives the day lines only to links with `consent` 2 or more. Older links get the hour and what it suits
  only (`hour_only: true`). Richa joined under the old line: she needs to join again from a fresh invite
  (or the link can be upgraded by hand for testing) to see the full view on Hitesh's phone.
- The server stopped sending each person's own band per part (`mine`, `theirs`) for anyone, which on a
  joined friend's day showed their own day part by part.
- The birth time still never leaves the server. The card carries no signs and no birth details.
- **Privacy policy:** the sharing section needs the matching words ("your hour and your day together,
  worked out on our server from both charts; your birth time is never shown"). Draft in the PR; the
  website change goes live with the 1.0.3 build.

## 6. Free and paid

Free: today and tomorrow, the hour together and what it suits, the day together, good for you two, easier
another day, the card. Paid ("How you two really are together", Rs 299, phase 2, not built): the why,
best days this month, any date after tomorrow, the pattern over a year. Open for Hitesh (Grok, 11 Dec):
drop "where you click, where you clash" (a compatibility score in words) and keep a "why" only if it
talks about the sky, never about either person's chart. The door's text is unchanged until he decides.

## 7. What changed where

| Piece | File |
| --- | --- |
| Hour's planet kept with the hour together | `engine/src/pair.ts` |
| Pair lines and their rules | `engine/src/paircontent.ts` |
| `pairDay` adds `near`, `words`, `hour_theirs` | `engine/src/server/day.ts` |
| `hour_day`, consent check, no per-person bands | `supabase/functions/person/index.ts` |
| `share_card` gets `what` and `day` | `engine/src/server/events.ts` |
| Pair view, card, hour block on a joined friend's day | `app/lib/features/people/friend_screen.dart` |
| Joined friend's day shows the hour together | `app/lib/features/home/home_screen.dart` |
| Pull to refresh: band, physics, follow | `app/lib/widgets/pull_refresh.dart` (1.0.4) |
| The day line's shape, rest and stretched | `app/lib/widgets/starfield.dart` (`DayLine`, `DayArc`) |
| The pair view's day line, glow and meeting | `app/lib/widgets/pair_line.dart` (1.0.4) |
| Today reveal after the greeting | `RevealAfter` in `app/lib/widgets/common.dart`, `_AfterGreeting` in `home_screen.dart` (1.0.4) |
| Refresh lines and the per-visit count | `app/lib/core/refresh_lines.dart` |
| Join check on return to the app | `home_screen.dart` `didChangeAppLifecycleState` |
| Consent line and `consent: 2` | `app/lib/features/people/invite_consent.dart`, `onboarding/intro_step.dart` |
| Tests | `engine/test/server.test.ts`, `app/test/pair_view_test.dart`, `app/test/pull_band_test.dart`, `app/test/fixtures/pair_days.json` |

## 8. Shipping order

1. Merge, then deploy every function that imports `engine/src` from main (refresh, person, nightly,
   collect, events, notify; the 6 Dec lesson). Old apps keep working: they read `hour` and `parts.easy`,
   both unchanged in meaning.
2. Build 1.0.3 (version bump at build time), test on Android and iPhone, then the website privacy line
   goes live with the store release.
