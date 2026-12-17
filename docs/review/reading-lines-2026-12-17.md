# One story per reading: the misread test and the chain (17 Dec 2026)

Status: **LIVE. Latest deploy 17 Dec 2026, 2:12am IST** (section 4b fixes, d360b90 merged with 1.0.5 branch 894e920): refresh v19, person v15, nightly v18, collect v18. **First deploy ~12:40am IST** (Hitesh's "deploy"): refresh v18, person v14, nightly v17, collect v17,
deployed from a local merge of this branch (3fef44e) with the 1.0.5 branch `claude/project-thread-ijce7r` (b8115ab),
so person keeps its 1.0.5 friend-link change; notify v6 and events v8 untouched. Rollback: refresh, nightly and
collect from main 3fe4e7d, person from the 1.0.5 branch. Until this PR and the 1.0.5 PR are both merged, never
deploy these four functions from main alone (it would undo one or the other).
Approved by Hitesh on 17 Dec 2026, 12:06am IST ("yes to the doc and I will follow your lead on section 13"),
after a proofread and audit by Fable (Claude Fable 5.2, run on Hitesh's Max plan). The approved line list,
with every before and after, is the Claude Doc "Reading lines v2":
https://claude.ai/artifact/YMG8Ed5C5qmh5Gn34fdNwd . The code now holds the live copy; this page explains
what changed, why, how it is checked, and where the build differs from that doc.

## 1. The problem, in plain words

On 15 Dec 2026 Hitesh's reading said, under the headline, "Today leans towards money", and none of the
day parts said anything about money. On 16 Dec it said "The day still leans towards money and the
practical side of life" directly above a row that read "Money · hold back: Spending decisions can wait
until tomorrow." Measured over 9,000 template readings (150 people, 60 days, `engine/scripts/coherence_stats.ts`):

| What we measured | Before | After |
| --- | --- | --- |
| The day's area appears as a row in What moved today | 50.1% of days | 100%, always the first row |
| That row points the same way as the line under the headline | 85.1% | 100% |
| The part of the day that holds the good hour names the day's area | rarely | 100% |
| Misread words on the main screen ("leans towards", "practical side", "money day", "gains", "luck") | common | 0 |
| A hold-back row called "a good day/time/evening" | possible | 0 |
| An hour use that pushes a hold-back area forward ("choosing a gift" on a go-easy money day) | possible | 0 |
| Day-part lines over 190 characters | some | 0 |

Why it matters for retention: 0 of the first ~25 real users opened Sitara on a second day. A reading
that contradicts itself reads as random, and random is not worth coming back to (retention doc,
https://claude.ai/artifact/HwDgjjzX6egczQyutrQC6M).

## 2. The rules every line now follows

**The misread test (Hitesh, 15 Dec 2026, 10:39pm IST).** Every line must pass all four:

1. It cannot be read as something that will happen to you. "Today leans towards money" read as
   "money is coming in". Lines say what the day **suits**, never what it brings.
2. It names something you can do today. No bare labels like "Money · good" or "Even": good for what?
3. It points one way, the same way as the line under the headline. "Bills, spending and saving" in one
   line points three ways at once (spend? save?).
4. It makes sense alone, read cold, by someone who has never opened the app.

**The chain.** A reading is one story, told top to bottom:

1. **Headline**: how the day feels and its best hour.
2. **Line under it**: the day's area (people, work, money, energy, or thoughts and plans) and its
   **direction**: good ("A good day to sort out money, like paying a bill or planning this month's
   spending.") or hold back ("A day to spend only on what you need. If a big purchase can wait, another
   day suits it better.").
3. **The part of the day that holds the good hour** names the same area with a time: "The clearest
   part of the day from 4:10pm, a good time for paying a bill or planning your spending."
4. **The first row in What moved today** is the same area, same direction, different words, with an
   action label ("Money · sort out bills", "Money · only what you need").
5. **Everything else** (other rows, hour uses, small things, evening lines) never pulls against it.

## 3. How it is built (engine files)

| Piece | File | What it does |
| --- | --- | --- |
| Direction | `engine/src/rules.ts` (`scoreDay`) | The day's area takes the direction of its own row: above zero is good, zero or below is hold back. Output `theme_good`. Health and mind both use the How you feel row. |
| Area in the good hour | `rules.ts` (`theme_use`), `reading.ts` (`AREA_USE`) | The good hour's own line for the day's area, if it fits the time of day, the direction, and was not used in the last 7 days; else a plain area use from `AREA_USE` (3 per area and direction, picked by date only so the "Tomorrow's hour" preview matches tomorrow's own reading). The good hour row ("Good for ...") uses the same words. |
| Skips | `content.ts` (`HOLD_BACK_SKIP`, `GOOD_DAY_SKIP`, `THEME_OFF`, `SMALL_HOLD_BACK_SKIP`) | Hour uses that push a hold-back area forward are never offered on that day (gift, date night, a long talk, a big clear-out...). "rest and a slower pace" is never offered on a high-energy day. `THEME_OFF`: an hour's own area line that points the other way (a favourite film on a get-moving day, music on a plan-the-week day) is replaced by the plain area use. One small thing (`sun-5`) is skipped on a hold-back thoughts day. |
| Line under the headline | `reading.ts` (`THEME_LINE`, `THEME_ANGLES`, `THEME_STILL`) | One line per area and direction. When yesterday had the same area **and** direction, "Today is still ..." plus a different angle; "but quieter / and easier than yesterday" only on good days. The Yesterday tab says "We read it as <phrase>." |
| Evening version | `reading.ts` (`THEME_EVENING`) | Written whole per area and direction. The old evening line kept only the first sentence of the day line, which is how "The day still leans towards money and the practical side of life" ended up above a hold-back row. "Tonight is the best part of the day." is added only on a good day whose best hour is in a good evening with no slow patch. |
| Rows | `reading.ts` (`WORD`, `TEXT`, `EVENING_TEXT`, pools) | The day's area is always the first row; then the areas that moved most, at most three. Labels are short actions: People reach out / listen first; Work keep going / finish things; Money sort out bills / only what you need; How you feel get moving / slow down (plan ahead / write it down on a thoughts day). |
| Day parts | `reading.ts` (`PART_LINE`, `REST_OF_PART`, patch pools) | Present tense, concrete ("A slower afternoon, so plan fewer tasks for it."). People lines in the evening only when the People row is good; low-energy days get "A calm evening, fine at your own pace." |
| Labels | `reading.ts` (`FEEL`, `STILL`, mixed labels) | "Even" became "Ordinary", "Patchy" became "Slower"; mixed parts read "Slow, then clear" and "Clear, then slow". Server only: the app shows whatever word the engine sends. The app's own `Band.label` "Even" (pair view, someone else's day) is app code and is unchanged; see `docs/NEXT-BUILD.md`. |
| AI writer | `writer/brief.ts`, `prompt.ts` (writer-v6), `validate.ts`, `writer.ts` | The writer gets the area in plain words, its direction and the exact "good for" words; prompt rule 16 says one direction and keep the words after "a good time for"; the validator rejects output that drops those words, calls a hold-back area good, or uses a banned phrase. A rejected draft falls back to the template reading. |
| Tests | `test/coherence.test.ts`, `scripts/coherence_stats.ts` | 120 readings (3 people, one with no birth time, 40 days) must pass every rule above on each `npm test`. The stats script measures the table in section 1 on any number of people and days. |

## 4. Where the build differs from the approved doc (and why)

All of these were found while building or while reading 30 full screens by hand (Pune, London and
New York, 10 days each, `/tmp/screens.ts` in the build session):

1. **Moon money hour use** is "household bills and the weekly budget", not "a shopping list": an
   existing test requires any shopping line to be daytime-only, and this line can fall after dark.
2. **Mars thoughts hour use** "finishing something that's been dragging on" became "finishing
   something you started a while ago" ("dragging on" is an idiom that fails rule 4 for non-native readers).
3. **New copy, not in the doc:** `AREA_USE`, three plain uses per area and direction (for example money
   hold back: "writing down what you need to buy", "looking over this week's spending", "a list of what
   you really need"). Needed because with one line per area the same words showed on about a third of
   good hours.
4. **Extra skips:** "the conversation you'd rather have face to face" and "speaking up for yourself"
   on a hold-back people day; "rest and a slower pace" on a high-energy day (`GOOD_DAY_SKIP`); a
   favourite film or music in place of the area on a get-moving or plan-the-week day (`THEME_OFF`).
5. **Small words:** "till then" became "until then"; the alternative headline "An even day" became "A
   plain day, at its best at {time}."; rest-of-part lines rotate ("ordinary, fine for everyday tasks" /
   "ordinary, with nothing pressing" / "plain, with no rush in it").
6. **New evening pools** for people-good evenings, so "Good for unhurried time with people" no longer
   repeats every easy evening.
7. **"Tonight is the best part of the day."** now needs a good day, best hour in the evening, a good
   evening and no slow patch: the 30-screen read caught it under a 4pm good hour and on a low-energy day.
8. **Section 13 of the doc** (Hitesh followed Claude's lead): kept "a job interview or a presentation,
   if you have one", "meeting someone senior or important" and "meeting new people"; kept "Energy is
   up / lower" lines, with "that's the day, not you" on the low ones.

## 4a. First live reading fix (17 Dec 2026, 12:50am IST)

Hitesh's first v2 reading: "A day to spend only on what you need. If a big purchase can wait, another day
suits it better." above "Good hour 6 to 7:05pm. Good for household bills and the weekly budget." Bills are
spending, so it read as a clash. Cause: on a hold-back day the good hour could still use its own line for
the area, and those lines were written for any day (several money ones are about paying: "paying a bill,
if one is due", "bills and forms"). Fix: on a hold-back day the hour **always** uses a line written for
that direction (`AREA_USE[area].hold`, for example "a list of what you really need", "looking over this
week's spending", "writing down what you need to buy"). The hour's own area lines are used on good days
only. Checked across all five areas; love, work, energy and thoughts had the same risk ("sharing work you
are proud of" on a finish-things day, "doing something active with someone" on a listen-first day). The
plain uses now rotate by day number, so two days running never share one, and the AI writer gets exactly
the same words (`hourUse` in `reading.ts`). The coherence test asserts it.

Also: the AI writer wrote the headline "A steady, even day". "Even" was renamed "Ordinary" as a label, so
the validator now rejects "even day/morning/afternoon/evening" unless the template draft has it.

## 4b. Full copy audit by Fable, approved and built (17 Dec 2026, 1:22am IST)

After the bills fix, Hitesh asked for every line to go through Fable before any more server changes.
Fable read 108 full screens (one per combination of tone, area, direction, birth time known or not, good
hour or not, carry-over) plus every line pool. The merged list with Claude's view on each item, approved by
Hitesh ("yes to the list"): https://claude.ai/artifact/R13bA8knSoS3WKkEsjcTjB (sections A and B built;
C waits for the next app build; D1 built as Claude suggested). Fable then did a second pass on the new
screens and found 10 gaps in how the list was built; all fixed. Inputs and both screen samples:
`/mnt/project-files/retention-2026-12-15/fable-copy-review/`.

What changed, by rule:

- **Nothing later on the screen pulls against the day.** The slow patch row and part lines no longer say
  "New starts and big decisions suit the time after {t}" (it sat under "leave new ones for another day").
  "A strong start" / "A strong {part}" only when that part really reads strong. "It should feel lighter
  from {t}" (headline and push) only when every part from the good hour on reads ordinary or better; the
  push copies the headline's own words. "Tomorrow is a fresh day" and "Tonight is the best part of the
  day" are gone. "The rest of the day stays..." is said only when every part left reads the same; else the
  slower part is named. On a slow evening the line under the headline is "A quiet evening suits the day."
  and "keep going" / "get moving" rows are hidden. "A slower day" in the headline only on a go-easy day
  with low energy.
- **One name for the hour:** "good hour" ("good window" without a birth time). The part line reads "Your
  good hour starts at {t}, a good time for {use}." The during line has two forms. The AI writer is told
  the same (prompt rule 17) and the validator rejects "clearest", "easiest stretch", "lighter from".
- **The good hour's use always fits the day:** low-energy days get "the one task you most want done
  today" (not "a short rest"); plan-the-week days get planning uses; get-moving days get "your usual walk
  or exercise". A go-easy tomorrow's preview shows the time only.
- **Why explains the same thing as the screen:** one line for the day, "Today's Moon sits in the part of
  your chart about {flavour}. That's why today is about {area}." (all 12 flavours rewritten to match the
  area); the Moon sign line ends at "You were born with the Moon in {sign}."; the split-day Why no longer
  says "the early hours are your best" when the hour is at 5pm; the chapter line explains "long planet
  periods" in plain words.
- **No overclaiming:** "Energy is lower" stays once, in the line under the headline, with "that's the
  day, not you" (D1); rows and evening lines say "A slower pace suits the day". "Not you" never twice.
  Small things never assume your life ("you've been putting off" gone); effort small things are skipped on
  low-energy days and rest ones on get-moving days. Good wish lines say "might like", never "could use".
- **Pair view and someone else's day:** ideas never assume shared history ("you've both been delaying")
  and never go against either person's own day (no long talk when either People row goes easy). Someone
  else's day has its own line under the headline; every go-easy one reads "A day that suits {name} going
  at an easy pace.", so nothing can be quoted in an argument.
- **No birth time:** the good window never overlaps the slow patch; the slow patch row shows whenever a
  part mentions it.
- **AI writer safety net:** on a go-easy day the writer cannot change the part that holds the good hour or
  the first What moved row.

The coherence test checks each of these on every `npm test`.

## 5. Known limits, still open

- **Repetition:** the most repeated sentence for one person is "The slow patch runs on until {time}."
  on about 25% of days (it is factual and short). Headline variety still needs a re-measure with real
  history.
- **Carry-over days** (same area two or three days running, because the Moon stays about 2.25 days in a
  sign) are 45% of readings; each gets a different angle line.
- **"Hours for things" row** (retention item 5) is not part of this change.

## 6. How to change a line safely

1. Run the line through the misread test (section 2) and get Hitesh's OK (copy rule, CLAUDE.md).
2. Edit the table in `engine/src/reading.ts` or `content.ts`.
3. `cd engine && node scripts/make_readings.ts && npm test` (fixtures change on purpose; review the diff).
4. `node scripts/coherence_stats.ts` must still show 100% / 100% / 100% / 0 / 0 / 0.
5. Deploy the engine functions (refresh, person, nightly, collect) only on Hitesh's "deploy".
