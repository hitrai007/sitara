# Sitara screen names

The one agreed name for every screen, sheet and section of the Sitara app. Use these names in
feedback, tickets, commits, docs and conversations, so everyone means the same thing.

Approved by Hitesh on 11 Dec 2026, written against 1.0.2 to 1.0.4. Rows marked "(1.0.3)" arrived with
the richer pair view and pull to refresh (`docs/pair-view.md`); titles marked "(1.0.5)" changed then.

**Keeping it current.** When you add, remove or rename a screen or a section, update this file in
the same commit, like the handbook. If the words on screen change, check whether the name here
should change too. Code paths are relative to `app/lib/`.

## How names work

- **Screen**: a full page you move to (Home, Pair view). **Sheet**: slides up from the bottom and
  closes with a swipe down. **Card**: a box inside a screen. **Section**: a labelled part of a
  screen. **Step**: one page of the first-run setup.
- Write a place as a path, biggest first: **Home > Today > The day in parts**. If the tab does not
  matter, drop it: **Home > The day in parts**.
- The name is the words on screen wherever they are short and fixed ("The day in parts", "One small
  thing"). Where the screen shows a sentence or a name that changes ("How did yesterday feel to
  you?", "You and Richa"), the name is a short label and the on-screen words are shown in quotes.
- In the examples, "Richa" stands for any person you added, and "Riya" for anyone who invited you.

Example: a screenshot of the Yesterday tab with Easy, Mixed and Hard is
**Home > Yesterday > Yesterday check-in**.

## 1. First run (onboarding)

In the order a new user sees them. Code: `features/onboarding/`, `features/reveal/`. The order and
why it is that way: `docs/HANDBOOK.md` section 8.1.

| Name | On screen | What it is | Code |
| --- | --- | --- | --- |
| Launch mark | The Sitara mark on paper | The splash while the app starts, on every open. | `widgets/launch_mark.dart` |
| Intro (the welcome screen) | "How is your day?", then "See how today is likely to feel, and the hour that suits you best." in two smaller lines + Begin | First page. Stars gather into the bindu, then each piece arrives on its own (build 31). No consent line since 1.0.5. | `intro_step.dart` |
| Intro (invite) | "Riya wants to find your shared hour" | The Intro when the install came from an invite link. | `intro_step.dart` |
| Intro (birth time ask) | "Riya asked for your birth time" | The Intro when Riya asked for your birth time. Date and place come pre-filled. | `intro_step.dart` |
| Name step | "What should we call you?" | First name. | `intro_step.dart` |
| Birth date step | "When were you born?" | Date wheel. Since 1.0.5 the consent line sits under Continue, and Continue is the agreement. | `birth_steps.dart` |
| Sun sign reveal | "Your Sun sign" | Shows the Western Sun sign people already know. | `sign_reveal_steps.dart` |
| Birth time step | "What time were you born?" | Time wheel, plus "I don't know my birth time". | `birth_steps.dart` |
| No birth time step | "That is okay." | A rough range, or "I have no idea". | `birth_steps.dart` |
| Birth place step | "Where were you born?" | City search. | `birth_steps.dart` |
| Current city step | "Where are you now?" | City search, button "Show me my day". | `birth_steps.dart` |
| Moon sign wait | "Finding your Moon sign" | Short wait while the server makes the chart; "Try again" if it fails. | `onboarding_flow.dart` |
| Moon sign reveal | "Your Moon sign" | The Vedic Moon sign. With no birth time and two possible signs it first asks the **Morning or night question** ("Were you born closer to morning or night?"). | `sign_reveal_steps.dart` |
| Reveal | "Your day is ready, Hitesh." | The last page before Home. | `reveal/reveal_screen.dart` |

## 2. Home

The main screen, `features/home/home_screen.dart`. It has three tabs: write **Home > Today**,
**Home > Tomorrow** and **Home > Yesterday**. Top to bottom:

| Name | On screen | What it is | Code |
| --- | --- | --- | --- |
| Day switch | Yesterday · Today · Tomorrow | The three tabs at the top. | `home_screen.dart` (DaySwitch) |
| Settings button | Sliders icon, top right | Opens the Settings sheet. | `home_screen.dart` (_TopBar) |
| Day line | Thin curve across the top | Where you are in the day, sunrise to night. A tap on Today opens the Day line sheet. | `widgets/starfield.dart` (DayArc) |
| Bindu | The dot on the Day line | Also the dot that drops when you pull to refresh. | `widgets/starfield.dart` |
| Greeting | "Good evening, Hitesh" with a down arrow | A tap opens the People sheet. On someone else's day it reads "Richa's day". | `home_screen.dart`, `core/greeting.dart` |
| Refresh line (1.0.3) | A short line where the Greeting was | Shows while you pull down to refresh, then the Greeting comes back. | `widgets/pull_refresh.dart`, `core/refresh_lines.dart` |
| Share button | Share icon right of the Greeting | Opens the Share menu. Your own Today only. | `home_screen.dart` |
| Date line | "THURSDAY, 10 DECEMBER" | Adds "LONDON TIME" when the phone is in another zone. Offline, a line under it says "Offline. Showing what you saw earlier." | `home_screen.dart` |
| Headline | The big serif line | The day in one sentence. It changes with the hour (before, during and after the good hour). | `home_screen.dart` |
| Subline | The paragraph under the Headline | What the day leans towards. | `home_screen.dart` |
| Hours block | Good hour and Slow patch rows, "min left" | The good hour and the slow patch, with times. After 5pm: "Your good hour was ..." + See tomorrow. | `reading_v5.dart` (HoursBlockV5) |
| The day in parts | "THE DAY IN PARTS" | Morning, Afternoon, Evening (and Night when the Moon changes sign overnight), each with a label, plus NOW and done markers. | `reading_v5.dart` (DayPartsV5) |
| What moved today | "WHAT MOVED TODAY" | Areas of life that shifted. Today and Tomorrow only. | `reading_v5.dart` (MovedAreasV5) |
| One small thing | "One small thing" + "Suits today's Moon" | One easy, free action for the day. Older readings show "A small thing for today" instead. Your own day only. | `reading_v5.dart` |
| Why this reading? | A row you tap to open | The plain causes behind the reading, the signs, "Based on: ...", Edit, and the add-birth-time line. | `reading_v5.dart` (WhyTaggedV5) |
| Ask Sitara tile | "Ask Sitara · COMING SOON" with rotating questions | Fake door for the paid ask. A tap opens the Ask Sitara sheet. | `ask_sitara.dart` |
| People space | One of the three below, Today only | Your people today card, or the Good wish card on a Jupiter day, or the See your day with someone tile. | `good_wish.dart` (PeopleSpace) |
| Your people today card | "Your people today" | Shared hours with the (up to two) people you picked, + "See everyone's day". | `good_wish.dart` |
| Good wish card | "A good wish" + Jupiter's hour | On days with a Jupiter hour: Send a good wish, Remind me, Not today. | `good_wish.dart` (GoodWishCard) |
| See your day with someone tile | "See your day with someone you love" | When nobody is added, and on Yesterday and Tomorrow. Opens the People sheet. | `good_wish.dart`, `home_screen.dart` |
| Planning something big tile | "COMING SOON" > "Planning something big?" | Fake door for the paid best-day feature. | `home_screen.dart` |
| Footer mark | Faded Sitara wordmark | The end of the reading. | `home_screen.dart` |

Things that appear on Home only sometimes:

| Name | On screen | When | Code |
| --- | --- | --- | --- |
| Writing your day | Facts first, then "Putting your day in words"; "Still finding the right words." after 10 seconds | While the reading is being written on open. | `home_screen.dart` (_WritingDay) |
| Daily note ask | "Want your good hour each day?" or "Your daily note is ready" | A card asking to turn on the daily note. Never on the first visit. | `home_screen.dart` (_NotifyAsk) |
| Update card | "A new version of Sitara is ready" | Pinned at the bottom when this build is older than the server's minimum. | `home_screen.dart` (_UpdateCard) |
| Error view | "Try again", "Back to today" | The day could not load. | `home_screen.dart` |

### Home > Yesterday

Same layout, in the past tense, with these extra parts:

| Name | On screen | What it is | Code |
| --- | --- | --- | --- |
| Yesterday check-in | "How did yesterday feel to you?" + Easy / Mixed / Hard | Your one-tap answer. After a tap, a reply card ("Sorry it was a hard one ...") with See today. | `home_screen.dart` (_YesterdayCheck) |
| No yesterday yet | "Your first day with Sitara is today." | Day one, or yesterday was never written. | `home_screen.dart` (_NoYesterdayView) |

## 3. Someone's day

Home showing another person's reading ("Richa's day"). It is not a separate screen: it is the same
Home, switched from the People sheet. Write **Someone's day > The day in parts**. Do not confuse it
with the Pair view: Someone's day is Richa's own reading; the Pair view is the two of you.

Differences from your own day:

| Name | On screen | What it is |
| --- | --- | --- |
| Birth time nudge | "Without Richa's birth time, this is a rougher read." + Ask Richa / Add the birth time | For someone added without a birth time. |
| Hour together block (1.0.3) | "Your hour together" + See your day together | Replaces the Hours block for someone who joined from your invite. Opens the Pair view. (`features/people/friend_screen.dart`, HourTogetherBlock) |
| Send a good wish link | "Send Richa a good wish" | Opens the Good wish composer. |
| Get Sitara card | "If this is your day, Richa, you can have it on your own phone." | For when you hand the phone to them. |
| Back to your day | "Back to your day" tile | Returns to your own reading. |
| See someone else's day | Tile | Opens the People sheet. |

Someone's day has no One small thing, Ask Sitara tile, Share button or Yesterday check-in.

## 4. People

Code: `features/people/`.

| Name | On screen | What it is | How you get there | Code |
| --- | --- | --- | --- | --- |
| People sheet | "Your people" (1.0.5; "This day is for" before) | Everyone you added, with You at the top. Tap a person for the Pair view; Edit or remove; "Shown on your Today screen" picks up to two; an "Add someone close" row. | Tap the Greeting, or any "See everyone's day" link | `day_for_sheet.dart` |
| Add someone close | The "Add someone close" form | Name, date, time and place of birth, where they are now, and a privacy note. Button "See you two". The same form edits a person (call it **Edit person**). | People sheet > Add someone close | `details_form.dart` |
| Pair view | "You and Richa" | You and one person. | People sheet > tap a person; Your people today card; Hour together block | `friend_screen.dart` |

### Pair view sections (top to bottom)

| Name | On screen | What it is |
| --- | --- | --- |
| Pair header | "JOINED" or "ADDED BY YOU", "You and Richa", one pair line, two Moon sign chips | Who this is and how your Moons get on. |
| Pair day switch (1.0.3) | Today · Tomorrow | Only when tomorrow is available. |
| Your hour together | "YOUR HOUR TOGETHER", the time, "Good for ..." | The shared hour; "Now, until 7pm" during it. After it passes: "Tomorrow, 6 to 7pm suits you both." with "Today's was 6 to 7pm." and a way to tomorrow's. No shared hour: "YOUR TIME TOGETHER" and the part that suits you both ("The morning suits you both."). Without Richa's birth time: "Ask Richa for the exact hour". (build 31) |
| Your day together (1.0.3) | "YOUR DAY TOGETHER" | A Morning / Afternoon / Evening lane for the two of you. |
| Good for you two (1.0.3) | "GOOD FOR YOU TWO" | Things that suit the pair that day. |
| Easier another day (1.0.3) | "EASIER ANOTHER DAY" | Pace and plans to hold off on. |
| Send this to Richa (1.0.3) | Button + "Sends a card with your hour ..." | Opens the Pair card. |
| See Richa's day | Link | Goes to Someone's day. |
| How you two really are together tile | Fake door | The paid pair report, coming soon. |
| Privacy footnote | "Only you can see this ..." | For people you added (not joined) only. |

Your day together, Good for you two and Easier another day show only for people who joined with the
1.0.3 consent wording; others see the hour only. Why: `docs/pair-view.md`.

## 5. Sharing

| Name | On screen | What it is | How you get there | Code |
| --- | --- | --- | --- | --- |
| Share menu | "Share" sheet with three rows | Send a good wish, Find our hour, Share today's card. | Home > Share button | `features/home/good_wish.dart` (showShareMenu) |
| Good wish composer | "Send a good wish" | Pick who it is for, pick a start or write your own, send. | Share menu; Good wish card; Someone's day | `features/home/good_wish.dart` |
| Good wish image | "A GOOD WISH ... from Hitesh" | The picture that gets sent. | Made by the composer | `features/home/good_wish.dart` (WishCardImage) |
| Find our hour composer | "Find our hour" | Invite someone to add their details, so Sitara finds your shared hour. | Share menu | `features/people/invite_compose.dart` |
| Birth time ask composer | "Ask Richa for a birth time" | The same sheet, for someone added without a time. | Birth time nudge; Pair view | `features/people/invite_compose.dart` |
| Invite image | "FIND OUR HOUR / The hour that suits us both" | The picture sent with an invite. | Made by the composer | `features/people/invite_compose.dart` (InviteCardImage) |
| Today card | "MY DAY" card + Share | Your clearest hour today, for a status or story. | Share menu > Share today's card | `features/home/share_card.dart` |
| Pair card (1.0.3) | "Hitesh and Richa", the times, "Good for ..." | The card sent from the Pair view. | Pair view > Send this to Richa | `features/people/friend_screen.dart` (_PairCardDialog) |
| Invite consent | "Share your hours with Riya?" | Asked when an existing user opens an invite link. | Opening an invite link | `features/people/invite_consent.dart` |

## 6. Small sheets and explainers

| Name | On screen | How you get there | Code |
| --- | --- | --- | --- |
| Day line sheet | "Where you are today" (1.0.5; "Your day" before), with Now, Good hour, Tomorrow | Tap the Day line on Today | `features/home/home_screen.dart` (showDayArcSheet) |
| Planet explainer | Planet name, one line, body, "Read more on sitara.today" | Tap an underlined planet name anywhere | `features/home/home_widgets.dart` |
| Jupiter's hour explainer | What Jupiter's hour is, and today's | Tap "Jupiter" on the Good wish card | `features/home/good_wish.dart` |
| Coming soon sheet | "COMING SOON" + "Want a quiet note when it's ready?" + Notify me | Any fake door tile (Planning something big, How you two really are together) | `features/home/home_widgets.dart` (_FakeDoorSheet) |
| Ask Sitara sheet | "Not open yet." | Ask Sitara tile | `features/home/ask_sitara.dart` |
| Chart consent sheet | "Your day, from your own chart" | Once, for people who set up on a build from before server storage (D83) | `features/home/engine_consent.dart` |

## 7. Settings

Code: `features/settings/`.

| Name | On screen | What it is | Code |
| --- | --- | --- | --- |
| Settings sheet | "Settings" | Daily note row, YOUR DATA > Delete my data, About Sitara. | `settings_sheet.dart` |
| Daily note row | "Daily note" + the time, or Turn on | Off, on, paused, or blocked by the phone. | `settings_sheet.dart` |
| Daily note time sheet | "Your daily note" / "When should it come?" + a sample note | Pick the time. | `note_time_sheet.dart` |
| Delete data sheet | "Delete your data?" + Keep it | Deletes the account and birth details. | `delete_data.dart` |
| About sheet | "About Sitara" + version | Privacy, terms, contact, licences. | `settings_sheet.dart` |
| Google sign-in sheet | "Keep these readings safe" | Hidden until phase 2 (payments), `kGoogleSignIn = false`. | `features/people/day_for_sheet.dart` |

## 8. Outside the app

| Name | What it is | Code |
| --- | --- | --- |
| Daily note | The once-a-day push with your good hour and the bowl tone (`docs/daily-note.md`). | `services/push.dart`, server function `notify` |
| Good wish reminder | Local notification "Jupiter's hour has started". | `services/reminder.dart` |
| Invite link | sitara.today/i/CODE; opens the store or the app. | `services/invites.dart`, the sitara-web repo |

## Changes that came from this list

Three proposals raised while naming were approved by Hitesh on 11 Dec 2026 and built for 1.0.5
(`docs/NEXT-BUILD.md`):

1. **People sheet title** is now "Your people" (was "This day is for", which did not work as a
   name), so the screen and its name match.
2. **Day line sheet title** is now "Where you are today" (was "Your day", the same words the
   Greeting shows when no name is set).
3. **Old code with no screen removed**: HourBlock, ChapterList ("How the day runs") and AreaList in
   `features/home/home_widgets.dart`, left from earlier designs and shown nowhere.
