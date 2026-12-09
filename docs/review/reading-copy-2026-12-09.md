# Reading copy: dumb-proof review, round 2 (9 Dec 2026)

**What this is.** The second dumb-proof review of Sitara's reading copy, after round 1
(`docs/review/small-things-2026-12-09.md`, the small things and good-hour lines). This round covers
the rest of the fixed copy in `engine/src/reading.ts` (day-part lines, "What moved today" area lines,
theme lines, the slow-patch lines), four more good-hour lines in `engine/src/content.ts`, and the AI
writer's instructions (`engine/src/writer/prompt.ts`). Approved by Hitesh on 9 Dec 2026 ("I am okay
with the rest of the edits. Look good."). Review page: https://claude.ai/artifact/NQAueq7JyDGQwgAkaoFc6i

**Why it happened.** Reading his own reading on 9 Dec 2026, Hitesh flagged four lines:
- "Good for noticing how you really feel." is not a task, and not something people sit down to do.
- "A stuck stretch from 12:26pm to 1:49pm. Otherwise, things may take longer than you want." Otherwise
  to what? The second sentence did not follow from the first.
- "A day to keep money things simple." What does that mean? Spend less?
- "Stuck stretch": what is it? It should be comforting, premium and dumb proof.

**How it was reviewed.** Claude (Opus) checked all the fixed copy against the same rules as round 1
(one obvious action, no vague "it" or "otherwise", no idioms, nothing unsafe, no money instructions,
say what a time suits and never predict). Claude Fable then reviewed it independently and critiqued
the list. Hitesh read the merged list and changed two rows himself (see below).

**The big change: one name for Rahu kaal.** Rahu kaal is a stretch of about 90 minutes every day that
Vedic tradition keeps free of new starts. Until now the same window had three names on one screen:
"Leave empty" (the row in the Hours block), "stuck stretch" (the day-part line) and "slow patch" (the
day-part label and the evening headline). It is now **"slow patch"** everywhere, and every mention says
what the time is for ("better for routine things than for starting something new"). This changes copy
decided on 4 Dec 2026 (D84 to D90): the "stuck stretch" wording and the row line "Better to hold fresh
starts and big decisions until after." The decisions log should record it.

**What waits for the next app build.** The row label "Leave empty" is drawn by the app
(`app/lib/features/home/reading_v5.dart`, `home_widgets.dart`), so it becomes "Slow patch" only in the
next app build (queued in `docs/NEXT-BUILD.md`). The app's preview readings (`mocks/readings/`, made by
`tools/make_readings.py`) still use the old wording and get updated with that build. Everything else
here comes from the server and changes with the next engine deploy.

**How "Otherwise" was replaced.** A day part that holds the slow patch used to read "<the patch>.
Otherwise, <the part's usual line>". Now the rest of the part gets its own sentence that names the
part, chosen by how the part reads (its band): "moves easily", "is ordinary, with nothing pressing",
"is slower, so plan fewer things for it", "is low in energy, so a light plan is enough". When the patch
runs to the end of the part, the sentence says "Before 4:33pm, the afternoon is ...", because "the rest
of the afternoon" would point the wrong way. When the good hour comes first, the line says "The clearest
part of the day from X. Then a slow patch from Y to Z, ..." (this also fixes a broken sentence the old
code could make: "Otherwise, slower after that, so a light pace suits it."). The steady wording "is
ordinary, with nothing pressing" replaced the approved "is ordinary, fine for routine things" at build
time, because it sat right after "better for routine things" and repeated it.

**Hitesh's own edits to the list.** "allow extra time" became "plan fewer things for it" (extra time to
do what?). The "Why this reading?" entry was rewritten into two plain sentences after he could not
follow the short version. He asked whether to say "Vedic tradition"; it stays, only in "Why this
reading?", the one place where the app explains the astrology (the good wish card already says it).

**What did not change.** The day-part labels ("Patchy", "Slow to get going", "A slow patch") stay. The
AI writer still writes headlines fresh each day; its new rule 15 (every sentence stands alone, no
"Otherwise", no idioms, every suggestion one clear act) covers them. "Meeting new people", "a long
drive" and "a trip that needs energy" stay as good-hour lines: they say what an hour suits for normal
life, and the ones that involve going somewhere are daytime only.

**Tests.** `engine/test/reading.test.ts` now fails if a reading says "stuck stretch", "Otherwise,",
"Leave empty", "in the tank", "pays off" or "loose ends". Reading fixtures were regenerated.

## Every change


### Your four

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| Good hour (Moon) | Good for noticing how you really feel. | Good for writing a few lines about how you feel. | Not an action. Fable: keep it inward (it's the Moon's "your feelings" line), and "someone close" already appears twice in the Moon's lines. | Fable's wording |
| Day part with the slow patch | A stuck stretch from 12:26pm to 1:49pm. Otherwise, things may take longer than you want. | A slow patch from 12:26pm to 1:49pm, better for routine things than for starting something new. The rest of the afternoon is slower, so plan fewer things for it. | "Otherwise" pointed at nothing; "stuck stretch" said nothing about what to do. Today the same 83 minutes had three names (Leave empty, stuck stretch, slow patch). Now one name, and it says what the time is for. | Both |
| Money, slower day | A day to keep money things simple. | A day for everyday spending, not big purchases. | Says what the day suits, not an order, so it stays clear of money advice. | Both |
| "Leave empty" row label (app) | Leave empty | Slow patch | Leave what empty? Same name as the line. This one is inside the app, so it waits for the next app build. | Both |

### Slow patch, everywhere

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| Line under the "Leave empty" row | Better to hold fresh starts and big decisions until after. | Better for routine things. New starts and big decisions fit better after 1:49pm. | Fable's catch, and the vaguest line in the set: "hold" can mean "do" (hold a meeting), and "until after" has no time. Decided copy from 4 Dec (D90), so this changes it. | Fable found |
| "Why this reading?" tag | Tag: Leave empty. Text: 12:26 to 1:49pm is Rahu kaal in Pune today, a daily stretch kept free of new starts. | Tag: Slow patch. Text: 12:26 to 1:49pm is Rahu kaal in Pune today. In Vedic tradition this stretch comes every day, and it is kept for routine things, not new starts. | This is the entry in "Why this reading?" that explains the slow patch. Same name as everywhere else, and two plain sentences instead of a squeezed one. | Both |
| Patch began in the part before | The stuck stretch runs on until 1:49pm. | The slow patch runs on until 1:49pm. | Same name. | Both |
| Every "Otherwise, ..." | Otherwise, (whatever the part's line was) | The rest of the afternoon is ordinary, fine for routine things. / ...is slower, so plan fewer things for it. / ...is low in energy, so a light plan is enough. When the patch ends the part: "Before 4:33pm, the afternoon is ..." | Every "Otherwise" goes. Fable also found a broken sentence it could make today: "Otherwise, slower after that, so a light pace suits it." | Fable's wording |

### Money

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| Money, slower day | Money can stay in the background today. | Big money decisions can wait for another day. | Idiom. | Both |
| Money, slower day | Money matters can keep for now. | Money choices that are not urgent can wait until tomorrow. | Idiom. Claude's first version repeated another line. | Fable's wording |
| Money, slower day | Anything you don't need can wait a day. | Buying things you don't need can wait a day. | "Anything" was vague. | Fable found |
| Money, slower evening | Leave spending decisions for tomorrow. | Spending decisions can wait until tomorrow. | Was a direct money instruction. | Fable found |
| Good hour (Sun, money day) | asking for what you need | working out what you need this month | Under a money theme it reads as asking for money. | Fable found |

### Areas

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| People, warm | The easiest part of today. Time with people you're close to comes without effort. | People are the easy part of today. Time with those you're close to comes without effort. | Started with a fragment. | Both |
| People, tender | Small comments can land harder than meant, so listening first helps. | A small comment can feel bigger than it was meant to, so listening first helps. | Idiom. Fable: Claude's "hurt more" added a negative word. | Fable's wording |
| How you feel, low | Energy is lower than usual, and the first hours may not tell the whole story. | Energy is lower than usual, so a shorter to-do list is fine. | Idiom, and it assumed a morning reader. Claude's first version was a prediction. | Fable's wording |
| How you feel, bright | A lively day, good for a workout or a long walk. | A lively day, good for a walk or some light exercise. | No strain, and no repeat of another line. | Fable's wording |
| How you feel, bright (evening) | Still plenty in the tank this evening. | You still have energy left this evening. | Idiom. | Both |
| Work, slower | A day for wrapping things up rather than opening new ones. | A day for finishing things rather than starting new ones. | Idiom. | Fable found |
| Work, slower | Not a day for new starts at work. Wrapping up suits it. | Not a day for new starts at work. Finishing things suits it better. | Idiom. | Fable found |
| Work, slower | A slower work day, better for loose ends. | A slower work day, better for small unfinished tasks. | Idiom. | Fable found |

### Day parts

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| Morning, slower | Better for what's already on your list. It picks up later. | Better for what's already on your list. The day gets easier later. | Unclear "it", idiom. | Both |
| Afternoon, low | Energy dips. A light afternoon suits it. | Energy is lower this afternoon, so a light plan is enough. | Unclear "it". | Fable found |
| Evening, slower | A light evening suits it. Decisions can wait. | A light evening is best. Decisions can wait. | Unclear "it". | Both |
| Evening, strong | Good for plans and people, if any are on. | Good for plans with people, if you have any. | Regional slang. | Both |
| Part that holds the good hour, slower day | Slower after that, so a light pace suits it. | After that the day slows down, so a light pace is best. | "Slower" had no subject; unclear "it". | Both |
| After the good hour, slower day | The rest of the day stays slower, so a light pace suits it. | The rest of the day stays slower, so a light pace is best. | Unclear "it". | Both |

### Theme line

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| Thoughts and plans day | Quiet time pays off. | Quiet time helps. | Idiom, smallest fix. | Fable's wording |
| Money day | Small sums matter. | A good day for small, everyday money tasks. | Too terse to act on. | Fable's wording |
| Carried-over days (4 lines) | This time, it suits ... | This time, the day suits ... | "It" pointed back to the sentence before. | Fable found |
| Work day, carried over | This time, tidying up loose ends pays off. | This time, finishing small leftover tasks helps. | Two idioms. | Both |
| Thoughts day, carried over | This time, a quiet hour on your own pays off. | This time, a quiet hour on your own helps. | Idiom. | Both |

### Good hour

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| Jupiter, money | thinking long term | making a plan for the months ahead | Not an action. | Both |
| Jupiter, general | looking at the bigger picture | planning the weeks ahead | Idiom. Fable: "stepping back" was another idiom. | Fable's wording |
| Jupiter, body | a calm, unhurried routine | doing your usual routine without rushing | Not an action. | Both |
| Venus, body | something that makes you feel good | something you enjoy, like a favourite film | Too open. Claude's "music or a hobby" repeated two Venus lines. | Fable's wording |

### AI writer

| Where | Before | After | Why | Found by |
|---|---|---|---|---|
| Instructions to the writer | Keep the engine's words for its terms: a "stuck stretch" stays stuck. | A "slow patch" stays a slow patch. Every sentence must make sense on its own: never open with "Otherwise", "That" or "This" unless what it points to is in the same sentence, and "It" only when it clearly means the day or the hour. No idioms. | The writer rewrites these lines daily, so it needs the same rule. Fable: "It's a good hour for..." is fine, so "It" is allowed there. | Both |
