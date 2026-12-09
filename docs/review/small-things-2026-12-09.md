# One small thing and good-hour lines: dumb-proof review (9 Dec 2026)

**What this is.** A line-by-line review of the user-facing copy banks in `engine/src/content.ts`:
the 90 "one small thing" lines (`SMALL_THINGS`, the text and the grey "why" line under it) and the
good-hour lines (`HOUR_LINES`, each read after "a good hour for"). Approved by Hitesh on 9 Dec 2026
("this looks good. Lets execute."). Review page with the same list: https://claude.ai/artifact/VYMAezq3uK3xywaRrwsqV8

**Why it happened.** On 9 Dec 2026 Hitesh got the small thing "Name how you feel right now in one
word." and could not tell what to do: say it out loud, write it down, whisper it? That breaks his
"dumb proof" rule (`docs/voice-guide.md`: every sentence makes sense on its own, on one read). He asked
for the whole bank to be checked, not just that line.

**How it was reviewed.** Claude (Opus) reviewed every line first. Hitesh then asked for a second
opinion from Claude Fable, which reviewed the bank on its own and then critiqued Claude's list. The
final list merges both; the "Found by" column says where each change came from.

**The rules every line was checked against** (all are standing rules from Hitesh):
1. Dumb proof: one obvious action; no vague verbs ("name", "check in on", "notice"); no unclear "it";
   no idioms or slang a non-native reader could miss ("dodging", "got their back", "pay a compliment").
   Test used: would the line survive a literal, word-by-word translation?
2. Safety: nothing that could lead to harm. No strangers (the old Rahu line "reply warmly to someone
   you don't know well" is how scams start), no unfamiliar places, no physical strain ("a hard
   workout"), no food or health claims.
3. Any hour: people open Sitara at any time. A line that says "today" or "right now, go out" fails at
   11pm; such lines either change or are tagged daytime only.
4. No assumptions about the reader's life (living with others, a family home elsewhere).
5. Say what something suits, never promise a result (an old why line promised "a quieter mind").
6. No change unless a real reader would stumble (Hitesh dislikes unnecessary changes).

**What did not change, and why it matters.** Every small thing keeps its `id`, because ids are
stored per person for the 14-day no-repeat. Readings already written are stored and never rewritten
(D96 to D99), so a person sees the new wording from their next new day. This is a server-only change:
no app build. It reaches users when the engine functions are deployed from main.

**Tests that now guard it** (`engine/test/`): `smallthing.test.ts` bans "wherever" and "don't know
well" and any "today" in a line shown at any hour; `rules.test.ts` checks that good-hour lines about
errands, groceries, shopping, queues, outdoors or new people are tagged daytime only, and that none
says "hard workout", "brisk" or "stranger".

## One small thing (26 lines)

| Id | Before | After | Why | Found by |
|---|---|---|---|---|
| sun-7 | Tell someone exactly what they did well. | Tell someone one specific thing they did well. | "Exactly" is vague; "one specific thing" says what to pick. | both reviews |
| sun-8 | Give credit to someone who helped you. | Tell someone who helped you that their help made a difference. | "Give credit" is an idiom with no clear action. | both reviews |
| moon-2 | Take five slow breaths, longer out than in. | Take five slow breaths. Breathe out for longer than you breathe in. | Too compressed to follow on first read. | Fable |
| moon-4 | Name how you feel right now in one word. | Choose one word for how you feel right now. Say it quietly to yourself. | "Name" does not say what to do with the word. "Quietly" makes silent or aloud both fine. | both reviews |
| moon-7 | Message someone who has looked after you. | Send a short thank-you message to someone who has looked after you. | Said who to message, not what to say. | both reviews |
| moon-9 | Offer to do one small chore for someone at home. | Offer to do one small chore for someone you live with or see often. | "At home" assumes the reader lives with someone. | both reviews |
| mars-1 | Walk at an easy pace for five minutes, wherever you are. | Walk at an easy pace for five minutes. Indoors is fine. | Safety: "wherever you are" can read as "go out", even late at night. | both reviews |
| mars-3 | Spend five minutes on the task you've been dodging. | Spend five minutes on a task you've been putting off. | "Dodging" is slang. | both reviews |
| mars-9 | Tell someone you've got their back. | Tell someone close to you that you will help if they need it. | Idiom. Fable caught that Claude's first fix ("there for them") was another idiom. | Claude found it, Fable wording |
| mercury-2 | Look up one new word and use it once today. | Learn one new word, in any language, and say it once. | "Use it today" fails late at night, and "look up" doesn't say where. | Fable |
| mercury-7 | Share something useful you know with someone. | Tell someone one useful tip you know, like an easier way to do a task. | "Something useful" is too open. Fable: "shortcut" could mean a road. | Claude found it, Fable wording |
| mercury-8 | Answer someone's question with extra patience. | The next time someone asks you something, take your time and answer patiently. | Can't be done on demand; now it says when. | Claude found it, Fable wording |
| jupiter-4 | Think of one hopeful thing about the days ahead. | Think of one thing you're looking forward to. | Abstract; this is easy to answer. | both reviews |
| jupiter-5 | Ask yourself what a wise friend would say right now. | Think of one thing on your mind. Ask yourself what a wise friend would say about it. | Say about what? Now there is a subject. | both reviews |
| jupiter-9 | Give someone ten minutes of your time, just for them. | Give someone ten minutes of your full attention, in person or on a call. | Vague; now it says how. | both reviews |
| venus-4 | Doodle anything for five minutes, on paper or your phone. | Draw anything you like for five minutes, on paper or your phone. | "Doodle" isn't a word every reader knows. | Fable |
| venus-5 | Eat something you enjoy slowly, really tasting it. | The next time you eat, take the first few bites slowly and notice the taste. | Reads as "eat now", even at 1am or on a fasting day, which many readers keep. | Fable |
| venus-7 | Pay someone a sincere compliment. | Give someone you know a sincere compliment. | "Pay a compliment" is an idiom; "you know" keeps strangers out. | Fable |
| venus-8 | Tell someone you love one thing you like about them. | Think of someone you love. Tell them one thing you like about them. | Misreads as "tell someone that you love one thing". | Fable |
| venus-9 | Send someone a photo of something beautiful you saw today. | Send someone a photo of something beautiful. An old photo is fine. | Early in the day there may be nothing new to send. | Claude found it, Fable wording |
| saturn-1 | Clear one small corner or surface. | Tidy one small surface, like a desk or a shelf. | "Clear" and "corner" are vague. | both reviews |
| saturn-9 | Check in on someone older you haven't spoken to lately. | Message or call someone older you haven't spoken to lately. | "Check in on" can mean a visit. Message first, since a call doesn't suit late night. | both reviews |
| rahu-5 | Write down the one thing pulling at your attention, on paper or your phone. | Write down the one thing you keep thinking about, on paper or your phone. | "Pulling at your attention" is an idiom. | Fable |
| rahu-8 | Reply warmly to a message from someone you don't know well. | Reply warmly to a message from someone you know but rarely talk to. | Safety: warmth to people you don't know is how scams start. The most important change here. | both reviews |
| ketu-3 | Notice ten breaths without changing them. | Count ten breaths, breathing as you normally do. | "Notice" is vague and "them" is unclear. | both reviews |
| ketu-9 | Hold a door, or let someone go first, quietly. | The next time you can, let someone else go first, like through a door or in a queue. | "Quietly" is odd, and it can't be done alone at night. Claude's first fix said "today", which fails at 11pm. | Claude found it, Fable wording |

## "Why" lines (6 lines)

| Id | Before | After | Why |
|---|---|---|---|
| sun-7 | The Sun stands for recognition, and giving it is a modern take on the tradition of giving. | The Sun stands for recognition, and giving it is its part in the tradition of giving. | Idiom, and the only why line that breaks the pattern. |
| moon-1 | The Moon rules water and the body's rhythms. | The Moon is linked to water and calm. | "The body's rhythms" edges toward a health claim. |
| moon-6 | White and silver are the Moon's traditional colours. | White and pale shades are the Moon's traditional colours. | The line above it says "white or pale", not silver. |
| rahu-2 | Rahu is distraction; fewer open things, a quieter mind. | Rahu is linked to distraction, and closing things suits a quieter moment. | Promised a result ("a quieter mind"). |
| rahu-4 | Rahu pulls attention close; looking far away gives it room. | Rahu pulls attention close, and looking far away suits a wider view. | Unclear "it". |
| rahu-5 | Rahu is fixation; naming it loosens its grip. | Rahu is linked to restless attention, and writing a thought down suits it. | Predicted an effect, and said "naming" when the action is writing. |

## Good-hour lines (15 lines; each reads after "a good hour for")

| Planet | Before | After | Why | Found by |
|---|---|---|---|---|
| Sun | putting your work out there | sharing work you are proud of | Idiom. | Fable |
| Sun | a decision you've been circling | a decision you keep putting off | "Circling" is figurative. | both reviews |
| Moon | work that needs a gentle touch | work that needs care and patience | "Gentle touch" is figurative. | both reviews |
| Moon | a call home | calling someone close to you | Assumes a family home somewhere else. | Fable |
| Mars | cutting through something that's been dragging | finishing something that's been dragging on | "Cutting through" is figurative. | both reviews |
| Mars | standing your ground, kindly | saying no, kindly | Idiom. | Fable |
| Mars | the tiring jobs | tiring chores you want to finish | Pointed at nothing specific. | Claude found it, Fable wording |
| Mars | a hard workout or a game | exercise you are used to, or a game | Safety: "hard workout" breaks the no-strain rule. | Fable |
| Mars | a workout or a brisk walk | some exercise or an easy walk | Safety: shows at any hour, so a brisk walk could be suggested at midnight. | Fable |
| Mercury | groceries and quick shopping | groceries and quick shopping (daytime only) | Errands are daytime only; this one wasn't tagged. | Fable |
| Mercury | meeting new people | meeting new people (daytime only) | The one line that points at strangers. Daytime only, not removed. | Fable |
| Venus | work that needs a good eye | work where how things look matters | "A good eye" is an idiom. | Claude found it, Fable wording |
| Venus | smoothing things over | making peace after a disagreement | Idiom. | Fable |
| Saturn | the jobs that keep things running | small repairs and upkeep | Too abstract to picture. | Claude found it, Fable wording |
| Saturn | slow work that lasts | patient work with lasting results | Reads two ways. | Claude found it, Fable wording |

## Checked and kept

- "Message a sibling, or someone who feels like one" (mars-8): Claude proposed a change; Fable said it was already clear. Kept.
- The nine colour lines ("Wear or keep something red near you"), "Make yourself a warm drink" and the mantra lines (they already say how: softly, a few times).
- Suggested by Fable but not taken, as too small to be worth a change: "Put your feet up" (the literal reading is harmless), "look up to", "shake out", "in one go", "drops by", "clearing a backlog", "your top three things for tomorrow".
- Good wish lines (`engine/src/wishlines.ts`) were not part of this review; they had their own on 6 Dec 2026 (`docs/good-wish.md`).
