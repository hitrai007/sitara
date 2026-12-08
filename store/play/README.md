# Google Play store listing (default, English en-US)

Everything pasted or uploaded into **Play Console > Grow users > Store presence > Main store
listing** for `today.sitara.app` ("Sitara: How is your day?"). Made 4 Dec 2026 against app v0.8.0.
If the listing changes in the Console, change it here too, so this folder is always what is live.

| Console field | File | Limits Play sets |
| --- | --- | --- |
| App name | (typed) `Sitara: How is your day?` | 30 characters (24 used) |
| Short description | `short-description.txt` | 80 characters (67 used) |
| Full description | `full-description.txt` | 4,000 characters (about 1,300 used; kept short on purpose, Hitesh 4 Dec 2026: calm and premium, no jargon). 7 Dec 2026 for 1.0.0, approved by Hitesh: added people you add, the good wish, the daily note and "No sign-up needed" |
| App icon | `app-icon-512.png` (source `app-icon-512.svg`) | 512x512 PNG, up to 1 MB (11 KB) |
| Feature graphic | `feature-graphic-1024x500.png` | 1024x500 PNG or JPEG, up to 15 MB |
| Phone screenshots | `screenshots/01` to `08` | 2 to 8, 9:16 or 16:9, each side 320 to 3,840 px; at least 4 at 1080 px or more to be eligible for promotion. Ours: 8 at 1080x1920 |

Skipped on purpose (optional): video, foldable, tablet, Chromebook and XR screenshots.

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
- **Feature graphic:** the brand kit's `04-dev-and-store/google-play/feature-graphic-1024x500.png`
  unchanged: wordmark, "How is your day?" with "day" in lavender, and the faint day arc with the Bindu dot.

## The screenshots

Real screens of the 1.0.0 app (build 20, with the reopen greeting), retaken 8 Dec 2026 from the **production engine's** own
readings (rules plus the template writer, `engine/scripts/make_readings.ts`), not the old Python mock.
Each sits in a paper card under a one-line caption in Fraunces, on a slightly darker paper background.
Captions are unchanged from the approved 4 Dec set.

| File | Caption | What the screen is |
| --- | --- | --- |
| `01-today.png` | How your day will feel, and when it turns. | Today, a strong evening (James, London, 9am, 5 Dec) |
| `02-hard-days.png` | Hard days, said kindly. It's the sky, not you. | Today, a heavy start (Meera, Delhi, 10am, 4 Dec) |
| `03-day-in-parts.png` | The whole day, part by part. | Meera's day in parts, with a Night part |
| `04-small-thing.png` | One small, free thing for today. | What moved today and One small thing |
| `05-why-this.png` | The reasons, in plain words. | Why this reading, open: Moon and Sun sign chips, tagged reasons |
| `06-you-and-a-friend.png` | Find the hour you share with someone close. | You and Riya, with the shared good hour |
| `07-yesterday.png` | Tell Sitara how yesterday really felt. | Yesterday check-in (Easy, Mixed, Hard) |
| `08-share-card.png` | Share your day as a simple card. | The share card |

**Honest by construction.** Not-live features are painted out: Ask Sitara (Coming soon) and the paid
"How you two really are together" door. The readings are what the engine writes when the AI writer is
not used, so the wording is plainer than a written day, never fancier.

**Retake them** when the screens change:

1. Install Flutter (3.50.1). Copy the repo somewhere else (the steps below change files that must
   not be committed). In the copy:
   - `cd engine && npm install && node --experimental-strip-types scripts/make_readings.ts ../mocks/readings`
     (puts the production engine's readings where the app's preview mode reads them).
   - In `app/lib/services/analytics.dart` and `version_gate.dart`, replace `Platform.isIOS` with
     `false` and `Platform.operatingSystemVersion` with `"0"`: `dart:io` Platform throws on the web,
     which shows a grey screen.
   - In `app/`: `flutter create --platforms web .` then
     `flutter build web --release --no-web-resources-cdn --dart-define=SITARA_SYNC=false`
     (preview data; `--no-web-resources-cdn` bundles CanvasKit because the cloud sandbox blocks www.gstatic.com).
2. Serve it: `cd build/web && python3 -m http.server 8765`.
3. From `tools/store-screens/` in this repo (Node, Playwright with Chromium, Python with Pillow):
   `MOCKS=../../mocks node capture.js spec.json`, then `python3 crop.py`, then
   `node frame.js play ../../store/play/screenshots` and `node frame.js ios ../../store/appstore/screenshots`,
   and scale the iOS set to 1206x2622 for `store/appstore/screenshots-6.3/` (the size App Store Connect accepts).
   `DSF=1` before `node capture.js` captures at 1x, handy for finding tap points.

`capture.js` writes a saved profile into the web app's storage (a mock persona, a city, a friend
"Riya" who joined), sets the browser clock and time zone to the city's, and taps through to each
screen. Captures are 412 logical px wide at 960 px. `crop.py` cuts each one to 960x1520 and
`frame.js` adds the caption and card. The crop offsets and tap points fit today's mocks and
layout; check each image by eye after a re-run.
