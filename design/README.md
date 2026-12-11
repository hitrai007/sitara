# Design

Source files for Sitara's brand and design decisions. The developer handbook (`docs/HANDBOOK.md`,
section 4) explains how they are used in the app.

## Logo: Bindu on paper (chosen by Hitesh, 2 Dec 2026)

A serif "s" in ink with a lavender dot above it, the bindu (a point of light, and the dot that
makes "s" read as "si"). Shown on a cream paper tile, matching the app background.

| File | Use |
| --- | --- |
| `logo/icon-foreground.svg` + `logo/icon-background.svg` | Android adaptive icon layers (108dp canvas, 66dp safe zone) |
| `logo/icon-full.svg` | Full tile; Play Store 512px icon (`logo/play-icon-512.png`) and legacy launcher icons |
| `logo/icon-small-full.svg` | Small sizes, 32px and below |
| `logo/icon-monochrome.svg` | Android 13 themed icon layer |
| `logo/icon-small-monochrome.svg` | Status bar and notification icon (white on transparent, 24dp) |
| `logo/lockup-light.svg`, `logo/lockup-dark.svg` | Wordmark "sitara" with the dot, for light and dark backgrounds |
| `logo/README.txt` | The original mapping note from the logo work |

Colours in the logo: ink `#1F1B2E`, lavender `#6F5FA8`, paper `#F6F2EC`.

Generated from these (do not edit by hand, regenerate with `rsvg-convert`):
`app/android/app/src/main/res/mipmap-*/ic_launcher*.png`, `drawable-*/ic_stat_sitara.png`,
`mipmap-anydpi-v26/ic_launcher.xml`, and `app/assets/brand/wordmark.png` (lockup at 192px high).

## Brand kit (`brand/`)

Every exported logo, social profile picture, cover and developer-console image, made from the same
sources so the brand looks identical everywhere. `brand/contact-sheet.png` shows them all on one page;
`brand/README.md` lists each file, its size and where it is uploaded. `_source-generate.js` rebuilds
them. Copied from the shared project folder on 4 Dec 2026 (the zip is left out; it holds the same files).

| Folder | What |
| --- | --- |
| `brand/01-logo/` | App icon at 512, 1024 and 2048, the transparent mark, light and dark wordmarks, SVG sources |
| `brand/02-profile-pictures/` | Square avatars sized for Facebook, Instagram, LinkedIn, WhatsApp Business, X and YouTube |
| `brand/03-covers/` | Facebook, LinkedIn, X and YouTube banners |
| `brand/04-dev-and-store/` | Icons for Apple, GitHub, Google OAuth and Firebase, Google Play, Meta Developer and Supabase consoles |

## Mockups (`mockups/`, with full-page renders in `mockups/png/`)

Open the HTML in a browser, or look at the PNG (1280 px wide, full page) in any viewer or on GitHub.
Each was approved by Hitesh before it was built; the handbook (section 4.5) says what each decided.

| File | What it shows |
| --- | --- |
| `logo-concepts.html` | The four logo directions explored (Arc, Bindu, Moon, Window) |
| `bindu-refinements.html` | Bindu refinements, including the paper tile and small sizes |
| `daily-reading-redesign.html` | The v0.5.0 daily reading: time-aware headline, day in parts, one remedy, tagged Why |
| `home-declutter.html` | The v0.8.0 home: Yesterday, Today, Tomorrow pill, Ask Sitara, check-in, "Add someone close" |
| `data-consent-and-delete.html` | The v0.9.0 consent line and Delete my data |
| `daily-note.html` | The daily note: ask card, time sheet, Settings states, the notification (D88) |
| `daily-note-explainer.html` | The daily note explained: "Your daily note" sheet with a sample note, home card sample, Settings lines (approved 5 Dec 2026, built for the build after v0.9.4). The note icon is the S with bindu |
| `good-wish-and-invite.html` | The good wish card, writing sheet and sent card, the one people space, the share menu, both invite messages and their link preview cards, the joining friend's screens (approved 6 Dec 2026, built in v0.9.5) |
| `greeting-first.html` | 1.0.2: the greeting lands first, then the reading (replayable, two phones). The greeting's lines and order are on the canvas https://claude.ai/artifact/UVenw1vKsXevRJbJ5aX7qw (approved 9 Dec 2026; handbook 8.3) |
| `paid-flows.html` | Phase 2 paid one-offs, "Planning something big?" and "How you two really are together" |

Re-render a PNG after editing a mockup: open it in Chromium at 1280 px wide and take a full-page
screenshot (any headless browser works).

## Screenshots (`screenshots/`)

Captures of real builds from v0.2.0 to v0.7.0, kept as a visual history of how the app evolved. The
prefix is the version (`v3-` is v0.3.0, and so on; `sitara-` are the earliest). Store screenshots
live separately in `store/play/screenshots/` and `store/appstore/screenshots/`.

## Sounds (`sounds/`, arrives with the daily note branch)

`sitara-bowl.wav` (master), `.caf` (iPhone) and the Android `.ogg` copy of the daily note's bowl
tone, plus `make_tones.py`, which synthesised it. Handbook section 12.5.
