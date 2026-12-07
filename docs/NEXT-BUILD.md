# Next build queue

Changes approved for the build after 1.0.0 go here, with the why. When an item ships, move it to
`docs/CHANGELOG.md` and update `docs/HANDBOOK.md` in the same commit.

**App: nothing waiting.** Everything that was queued here went into 1.0.0 (build 18) on 7 Dec 2026:
how Today arrives, the midnight fixes, Reduce Motion, both launch screens, the daily note card, the
one-note-a-day docs and the iPhone privacy file. How and why: handbook 8.3 and `docs/daily-note.md` 8.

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
