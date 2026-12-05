# Sitara brand kit

Made 3 Dec 2026. Logo is the decided Bindu on paper (D55), unchanged: every icon PNG is a straight export of `logo/concepts/bindu/paper/icon-full.svg`, and every wordmark is a straight export of `sitara-web/public/lockup-*.svg`. Covers use the same style as the website OG image: wordmark above "How is your day?" with "day" in lavender, plus a faint day arc with the Bindu dot (the motion motif from D60). No other copy.

Preview of everything: `contact-sheet.png`.

## Colours and type

| Token | Hex |
|---|---|
| Paper (background) | `#f6f2ec` |
| Ink | `#1f1b2e` |
| Lavender (dot, accent) | `#6f5fa8` |
| Rule | `#e3dcd1` |
| Dark mode ink / dot | `#efebf5` / `#ab9ce0` |

Wordmark: lowercase "sitara", Fraunces 500, SOFT 100, lavender i-dot (outlined in the SVG, no font needed). Tagline on covers: Fraunces 400, SOFT 100.

## Files and where they go

### 01-logo (general use)
| File | Use |
|---|---|
| `app-icon-512/1024/2048.png` | Square icon on paper, any place that wants "the logo" |
| `mark-transparent-512/1024.png` | Ink s + lavender dot, no background. Light backgrounds only |
| `wordmark-light-transparent-1200w/2400w.png` | Wordmark for light backgrounds (docs, decks, press) |
| `wordmark-dark-transparent-1200w/2400w.png` | Wordmark for dark backgrounds |
| `svg/` | Source SVGs copied from the decided files. Use these for print or anything scalable |

### 02-profile-pictures
All are the app icon. The mark sits inside the adaptive icon's 66/108 safe circle, so circular crops never clip it.

| File | Platform | Crop |
|---|---|---|
| `instagram-1080x1080.png` | Instagram profile | circle |
| `facebook-720x720.png` | Facebook Page profile | circle |
| `linkedin-company-logo-400x400.png` | LinkedIn Company Page logo | square |
| `x-twitter-400x400.png` | X profile | circle |
| `youtube-800x800.png` | YouTube channel picture | circle |
| `whatsapp-business-640x640.png` | WhatsApp Business profile | circle |
| `generic-master-1024x1024.png` | Gmail / Google account (sitaratoday@gmail.com), Threads, anything else | either |

### 03-covers
| File | Platform | Notes |
|---|---|---|
| `linkedin-company-cover-1128x191.png` | LinkedIn Company Page cover | Content pushed slightly right because the logo overlaps the bottom left |
| `facebook-cover-1640x924.png` | Facebook Page cover | Mobile shows the full height, desktop crops top and bottom; content stays in the middle 624px band (see `_previews/facebook-safe-area-check.png`) |
| `x-header-1500x500.png` | X header | Avatar overlaps bottom left; content centred and clear of it |
| `youtube-banner-2560x1440.png` | YouTube banner | Wordmark and tagline sit inside the 1546x423 area every device shows (see `_previews/youtube-safe-area-check.png`) |

Instagram and WhatsApp have no cover image.

### 04-dev-and-store
| File | Where |
|---|---|
| `google-play/developer-page-icon-512x512.png` | Play Console > Developer page > icon |
| `google-play/developer-page-header-4096x2304.png` | Play Console > Developer page > header image |
| `google-play/feature-graphic-1024x500.png` | Play store listing > feature graphic |
| `google-play/app-icon-512x512.png` | Play store listing > app icon (opaque, 32-bit PNG) |
| `apple/app-store-icon-1024x1024.png` | App Store Connect app icon (opaque, square corners; Apple rounds them). The Apple Developer account itself has no profile picture |
| `google-oauth-firebase/consent-screen-logo-120x120.png` | Google Cloud > OAuth consent screen (Branding) logo, shown on the Google sign-in screen. Used by Firebase / Supabase Google sign-in |
| `google-oauth-firebase/account-avatar-512x512.png` | Google account / Firebase profile photo |
| `supabase/avatar-512x512.png` | Supabase account avatar, auth email templates |
| `meta-developer/app-icon-1024x1024.png` | Meta for Developers > App settings > App icon (needed for ads and FB login) |
| `github/avatar-500x500.png` | GitHub org or profile avatar if you want one |

### Other
- `_previews/`: safe-area checks with red guides. Do not upload.
- `_source-generate.js`: the Playwright script that renders everything. Run `node _source-generate.js /path/to/out` to rebuild after a change.

All non-transparent PNGs are flattened RGB with no alpha, so stores that reject transparency accept them.
