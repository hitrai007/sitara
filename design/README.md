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

## Mockups

- `mockups/logo-concepts.html`: the four logo directions explored (Arc, Bindu, Moon, Window).
- `mockups/bindu-refinements.html`: Bindu refinements, including the paper tile and small sizes.

Open them in a browser.
