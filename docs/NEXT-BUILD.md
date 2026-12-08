# Next build queue

Changes approved for the build after 1.0.0 go here, with the why. When an item ships, move it to
`docs/CHANGELOG.md` and update `docs/HANDBOOK.md` in the same commit.

**App: one change waiting for 1.0.1** (next section). Build 20 (8 Dec 2026) is a fix, not a queued change: a reinstall starts fresh, handbook 8.5. Ask Sitara's questions went out in build 19 on 8 Dec 2026 (below, for the why). Everything else that was queued here went into 1.0.0 (build 18) on 7 Dec 2026:
how Today arrives, the midnight fixes, Reduce Motion, both launch screens, the daily note card, the
one-note-a-day docs and the iPhone privacy file. How and why: handbook 8.3 and `docs/daily-note.md` 8.

## 1.0.1: late in the day, Today keeps its own good hour (approved by Hitesh 8 Dec 2026)

**Not built. A mockup goes to Hitesh first.**

- **Now:** once today's good hour is over and it is 5pm or later in the city, Today shows a full "Tomorrow's good hour" block
  (`WindowLine? tomorrow`, state `after`, in `app/lib/features/home/reading_v5.dart`).
- **Change:** Today shows its own hour as done ("Your good hour was 2:55pm") and a small "See tomorrow"
  link that opens the Tomorrow tab.
- **Why:** the block repeats the Tomorrow tab, so late in the day Today has nothing of its own. Each tab
  should show only its own day.
- **To settle in the mockup:** when it starts (5pm as now, or later), and days with no good hour.

**Related server bug, not fixed yet (found 8 Dec 2026):** that block can name a different hour from the
Tomorrow tab (seen: 6:40pm and 2:55pm for the same day). `buildReadings` in `engine/src/reading.ts` works
out tomorrow's hour without today's headline area, which the real day counts. 1.0.0 shows that block,
so it is worth fixing on the server without waiting for 1.0.1. A deploy needs Hitesh's word.

## Build 19: Ask Sitara's rotating questions show the real reasons people come (approved 7 Dec 2026)

**Why.** Ask Sitara is still "Coming soon" and will become the paid flow. Its typing placeholder
(`askExamples` in `app/lib/features/home/ask_sitara.dart`) today builds questions from the reading,
such as "Why is my evening a slow patch?" and "Where should my desk face?". Hitesh wants it to show the
questions people will really bring, so the tile works as a demand test. Tapping it still says
"Coming soon": no free answer and no sneak peek.

The new set, in plain words and within the content rules (Sitara says what a time suits, never what will
happen, and never blames anyone):
- "Why does today feel heavy?"
- "Why did that talk go wrong?" (softer than "Why did I have that fight?", and blames no one)
- "Is this a good week to decide?" (Sitara does not answer yes or no to "Should I...")
- "Is tonight good to talk to Riya?" (the first person added, as today; without anyone added: "Is tonight good for a hard conversation?")

**Built 7 Dec 2026** as 1.0.0 (build 19). Uploaded to TestFlight on 8 Dec 2026, right after the engine
upgrade (rules v2) went live; Hitesh uploads the Play file.

Which question pulls most: tapping the field also logs which question was showing, as a number
(`fake_door`, door `ask_sitara`, `opt0` to `opt4`; `docs/analytics.md` 5). Never the person's words. It uses
an event the server already accepts, so it needs no SQL, no deploy and no new privacy line.

**Decided with it (Hitesh, 7 Dec 2026):** the free app gets no "ask, then tell" door at launch. Nothing is added
to the reading screen. Explaining why a day feels heavy belongs to the paid Ask Sitara, under the
honesty rules in the design doc (https://claude.ai/artifact/BPgxj3GAYGxosuahuBQ9KP): one real reason
the reading already worked out, with its end time, or plainly "your sky is light". The "Who with?" path
(with Add someone, and no invite sent while things are tense) is part of that later design.

**Considered and dropped (Hitesh, 7 Dec 2026):** a preview where tapping the tile opened the Ask Sitara
chat screen with one example conversation and "Tell me when it's ready" (mockup
https://claude.ai/artifact/FFpcYBijnU6Gbs6h2BvDuF). Too much for now. The tile stays a plain
"Coming soon".

## Website: iPhone invite links lead nowhere useful yet

In the website repo (`hitrai007/sitara-web`), `functions/_lib/stores.js` still has `IOS_BETA_URL` and
`IOS_APP_STORE_ID` empty. So an iPhone that taps an invite link (`sitara.today/i/CODE` or `/get`)
without the app installed sees the "Sitara is coming to iPhone" page. Set `IOS_BETA_URL` to the public
TestFlight link once Apple's external beta review passes, and `IOS_APP_STORE_ID` (App Store Connect >
App Information > Apple ID) once the app is live. Website change only, no app build.

## Server only, built, waiting (not part of the app build)

**Headline agrees with the day part rows.** At 10:19pm on 6 Dec the headline said "An even evening"
while the Evening row said "A slow patch". The headline was taken from a different measure than the
rows. The fix takes headlines from the part shown, and says "An even evening, after a slow patch
until X" when a slow patch came first. Built in the engine (commit `f4e1bbc`, branch
`claude/headline-agree-1796577139`, on Hitesh's Mac, not yet on GitHub). It waits for Hitesh's "push"
and then "deploy" (all six functions). Readings already seen do not change; new ones use the fix.

## Already shipped, not in this list

Checked in the code on 7 Dec 2026, so nobody queues them again:

| Item | Shipped in | Where |
| --- | --- | --- |
| Daily note explainer with a sample note (approved 5 Dec, mockup https://claude.ai/artifact/MCYqC9WsLSPjRBvjjFYAii) | v0.9.5 | commit `0662c99` |
| Today and Tomorrow read the same: theme carry-over wording ("Today is still a people day, but quieter than yesterday") and no headline repeating across Yesterday, Today and Tomorrow | v0.9.6 | commit `f70cb9f`, engine templates, writer rule and validator |
| "The awkward task feels lighter early on" presumed a task; part lines now use "if" ("If there's a task you've been putting off...") | v0.9.6 | commit `f70cb9f` |
| "Suits today's Moon" on the Tomorrow tab now follows the tab ("Suits tomorrow's Moon") | v0.9.6 | `SmallThingV5` in `app/lib/features/home/reading_v5.dart` |
| One small thing replaces the remedies (D101: one easy, free action tied to a planet in the day's sky) | engine and app on main since 5 Dec; in the v0.9.7 app and the server deployed for it | commits `d77fc4e`, `e3f358a` |
