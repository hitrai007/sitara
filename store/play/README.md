# Google Play store listing (default, English en-US)

Everything pasted or uploaded into **Play Console > Grow users > Store presence > Main store
listing** for `today.sitara.app` ("Sitara: How is your day?"). Made 4 Dec 2026 against app v0.8.0.
If the listing changes in the Console, change it here too, so this folder is always what is live.

| Console field | File | Limits Play sets |
| --- | --- | --- |
| App name | (typed) `Sitara: How is your day?` | 30 characters (24 used) |
| Short description | `short-description.txt` | 80 characters (66 used) |
| Full description | `full-description.txt` (same text as the App Store description since 16 Dec 2026) | 4,000 characters (976 used; kept short on purpose, Hitesh 4 Dec 2026: calm and premium, no jargon) |
| App icon | `app-icon-512.png` (source `app-icon-512.svg`) | 512x512 PNG, up to 1 MB (11 KB) |
| Feature graphic | `feature-graphic-1024x500.png` (source `feature-graphic-1024x500.html`) | 1024x500 PNG or JPEG, up to 15 MB |
| Phone screenshots | `screenshots/01` to `05` | 2 to 8, 9:16 or 16:9, each side 320 to 3,840 px; at least 4 at 1080 px or more to be eligible for promotion. Ours: 5 at 1080x1920 |

Skipped on purpose (optional): video, foldable, tablet, Chromebook and XR screenshots.

## Same story as the App Store (16 Dec 2026)

On 15 Dec 2026 Hitesh reworked the App Store listing story (rules and reasons in
`store/appstore/README.md`, "The listing story"). On 16 Dec he asked for the same on Play, so Play now
matches it before the production application (19 Dec 2026): short description = the welcome screen's
headline "See how today is likely to feel, and the hour that suits you best." (Play has no subtitle);
full description = the App Store description, whose first line was changed on 16 Dec so it does not repeat the short description (Play shows the short description right above "About this app"; on the App Store the promotional text sits in the same place); the same five screenshots and captions, in the same
order; and a feature graphic that is the App Store search card at 1024x500 ("How is your day?" /
"Slow until 1pm, then lighter." / "Your best hour: 1:03 to 1:54pm"). The rules that came with it:
captions name what the app does, never a feeling ("said kindly", "calm, plain words") and never "free";
the Yesterday check-in and the share card are not reasons to download, so they are no longer sold.

## The copy, and the rules it follows

The descriptions use the app's own voice (`docs/voice-guide.md`, HANDBOOK section 3): plain, warm,
"it's the sky, not you". On top of that:

- **Play's metadata policy:** no "best", "#1", "top" or price claims about the app, no emoji, no
  keyword lists, no testimonials, no other apps named. ("At its best" describes the hour, not the app.)
- **Only what v0.8.0 really does.** Not mentioned because they are not live: daily notifications,
  Ask Sitara answers, the paid "Planning something big?" and "How you two really are together"
  reads, Google sign-in. Add each line only when the feature ships.
- **Privacy lines must match the Data safety form.** The listing makes only claims that stay true
  before and after the storage build (D83, birth details stored in each user's own Supabase row):
  details you add about someone else stay on the phone, and Sitara never asks for contacts. It does
  not say "nothing leaves your phone", which stops being true with D83.
- **No advice or fear:** no medical, legal or money promises, a closing note that it is for
  reflection and planning, 18 and over (the audience set for the store).
- No em dashes. Signs always labelled (Moon sign, Sun sign).

## The icon and the feature graphic

- **Icon:** the decided Bindu on paper (D55), from `design/` and the brand kit
  (`/mnt/project-files/brand/01-logo/svg/app-icon.svg`), with the mark scaled up 1.4 times. Why: the
  launcher icon is an adaptive icon whose mark sits inside the 66/108 safe zone, because Android crops
  the edges. Play shows the whole 512 square with only rounded corners, so the unscaled mark looked
  small next to other apps. Scaling it 1.4 times makes it read about as large on Play as on a phone's
  home screen. Same shapes and colours; nothing redrawn.
- **Feature graphic:** since 16 Dec 2026 the App Store search card at 1024x500: wordmark, the small
  lavender question "How is your day?", the sample answer "Slow until 1pm, then lighter." (only
  "lighter" in lavender), "Your best hour: 1:03 to 1:54pm", and the faint day arc with the Bindu dot.
  The sample day is illustrative, in the engine's own wording. Rebuild by rendering
  `feature-graphic-1024x500.html` at 1024x500. (Before: the brand kit's plain "How is your day?" graphic.)

## The screenshots

Real screens of the 1.0.4 app, not mockups (retaken 11 Dec 2026, because the first set showed the old
"You and Riya" screen, "Leave empty" and a check-in line the app no longer has). Each sits in a paper card under a one-line caption in
Fraunces, on a slightly darker paper background.

| File | Caption | What the screen is |
| --- | --- | --- |
| `01-today.png` | How today is likely to feel, and your best hour. | Today, a good day with the best hour (James, London) |
| `02-you-and-a-friend.png` | Find the hour that suits you and someone close. | You and Riya, with the shared good hour |
| `03-hard-days.png` | Heavy day? It's the day, not you. See when it eases. | Today, a heavy start that lifts at 1:03pm (Meera, Delhi) |
| `04-day-in-parts.png` | Plan around the easier part of your day. | The day in parts, with a Night part |
| `05-why-this.png` | See the reason behind every reading. | Why this reading, open: Moon and Sun sign chips, tagged reasons |

Dropped on 16 Dec 2026: one small thing, Yesterday, share card. The 16 Dec set was made by redrawing
only the captions on the 11 Dec screens (`node tools/store-screens/recaption.js <old> <out> play`), so
the screens themselves are unchanged.

**Honest by construction.** The people are made up (James, Meera and Riya, from `mocks/`), and so is
Riya's birth time. Everything they read is what the live engine writes for those charts and dates
(3 to 5 Dec 2026), in its own template wording: no AI writer, and no line written for the store. Crops
keep out what is not live yet: Ask Sitara, "Planning something big?" and the paid "How you two really
are together" card. Where the bottom edge would cut a line in half, the rest is plain paper.

**Retake them** when the screens change. From the repo root, with Flutter, Node, Playwright with Chromium,
and Python with Pillow (`W` is any empty work folder outside the repo):

1. `sh tools/store-screens/prepare.sh $W` copies the app, writes the sample days with the engine
   (`make_data.ts`) and builds a web version. The copy differs from the app in two ways only, both
   explained in the script; `app/` is never touched.
2. Serve it: `cd $W/app/build/web && python3 -m http.server 8765`.
3. In another terminal, from a copy of `tools/store-screens/`: `MOCKS=<repo>/mocks node capture.js spec.json`,
   then `python3 crop.py play` and `node frame.js play <repo>/store/play/screenshots`. (The App Store set
   uses the preset `ios`; see `store/appstore/README.md`.)
4. A plain grey capture means the web copy crashed: read the "page error" lines, usually new code that
   uses something a browser lacks (`Platform` did this on 11 Dec 2026).

`capture.js` writes a saved profile into the web app's storage (a mock persona, a city, a friend
"Riya" who joined), sets the browser clock and time zone to the city's, and taps through to each
screen. Captures are 412 logical px wide at 960 px. `crop.py` cuts each one to 960x1520 and
`frame.js` adds the caption and card. The crop offsets and tap points fit today's mocks and
layout; check each image by eye after a re-run.
