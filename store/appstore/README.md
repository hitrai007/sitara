# App Store listing (iPhone, English U.S.)

Everything typed or uploaded into **App Store Connect > Apps > Sitara: How is your day?** for bundle id
`today.sitara.app` (SKU `sitara-ios`). Prepared 4 Dec 2026, reusing the approved Google Play copy
(`store/play/`). The public submission waits for version 1.0.0; TestFlight needs none of this.
If anything changes in App Store Connect, change it here too.

## Why the App Store listing differs from Play

App Store Review guideline **4.3(b)** rejects apps in "saturated categories" (astrology is named)
unless they offer something distinct. So everything leads with what only Sitara does: the good hour
to the minute (subtitle, first screenshot) and the hour you share with someone close (second
screenshot, promotional text, review notes). The first three screenshots show in search results.

## Text fields

| App Store Connect field | Where it lives | Limit (used) |
| --- | --- | --- |
| Name | `Sitara: How is your day?` (reserved) | 30 (24) |
| Subtitle | `subtitle.txt` | 30 (29) |
| Promotional text | `promotional-text.txt` (can change any time without review) | 170 (141) |
| Description | `description.txt` (same as Play; 1.0.0 refresh approved by Hitesh 7 Dec 2026: people, good wish, daily note) | 4,000 (1,332) |
| Keywords | `keywords.txt` | 100 (97) |
| Support URL | `https://sitara.today` (must show a way to contact us: hello@sitara.today) | |
| Marketing URL | `https://sitara.today` | |
| Privacy Policy URL | `https://sitara.today/privacy` | |
| Copyright | `2026 Hitesh Rai Rajwania` | |
| Primary category | Lifestyle | |
| Secondary category | none (Entertainment undercuts the premium positioning) | |
| Version | `1.0` (matches the 1.0.0 build; App Store Connect drops the last `.0`) | |
| App Review: sign-in required | **Untick it.** Sitara has no login; every install is an invisible anonymous account | |
| App Review: notes | `review-notes.txt` (1.0.0: how to see the shared hour on one phone, the daily note and the good wish) | 4,000 (about 1,600). 7 Dec: the "different hours" claim replaced after the engine stress test showed people in one city often share a good hour (Hitesh OK) |
| App Review: contact | Hitesh's name, phone and an email he reads (Apple calls if review is stuck); not shown publicly | |
| Version release | **Manually release this version**, so the store launch can line up with Play and the website | |
| Header asset (Header tab) | `header-3840x1646.png` (optional; source `header-3840x1646.html`) | 1 |
| Search Results asset | `search-3840x2560.png` (optional; Apple wants 5244x2950, 3840x2560 or 1920x1280 here). Leaving it empty shows the first screenshots instead | 1 |

**Keywords, how Apple uses them:** Apple searches the name, subtitle and keyword field together, so
no keyword repeats a word from the name or subtitle (sitara, how, your, day, good, hour, minute).
Commas only, no spaces after them. Apple does not search the description, which is why it can stay
plain. The keyword field is never shown to users, so it can carry search terms (horoscope, kundli,
jyotish, muhurat, rahu kaal) that the visible copy avoids.

## Header asset

App Store Connect (2026) offers one optional header image at the top of the product page and in
search results, at 5244x2950 or 3840x1646. `header-3840x1646.png` is the Play feature graphic's
layout at that size: wordmark, "How is your day?" with "day" in lavender, the faint day arc with the
Bindu dot. Everything sits in the middle third, because Apple crops the sides differently by
orientation. Rebuild it by opening the HTML in a browser at 3840x1646 and taking a screenshot.

## Screenshots

`screenshots-6.3/01` to `08`, 1206x2622 PNG: App Store Connect (Dec 2026) asks for "iPhone with
Dynamic Island (medium display)", 6.1 or 6.3 inch, at 1206x2622 or 1179x2556, and rejected 1320x2868
there. They are the 1320x2868 set in `screenshots/` scaled down (kept in case a 6.9-inch slot is needed). Retaken 7 Dec 2026 for 1.0.0 from v0.9.7 screens with the production engine's readings, same tooling as Play
(`tools/store-screens/`, preset `ios`), reordered so the distinct features come first:

1. Your good hour, to the minute. 2. Find the hour you share with someone close. 3. Hard days, said
kindly. 4. The whole day, part by part. 5. One small, free thing for today. 6. The reasons, in plain
words. 7. Tell Sitara how yesterday felt. 8. Share your day as a simple card.

Not live features are kept out, as on Play (see `store/play/README.md`).

## Age rating answers

Apple's questionnaire (updated 2025): ratings 4+, 9+, 13+, 16+, 18+.

- In-app controls: Parental controls No. Age assurance No.
- Capabilities: all No (no unrestricted web access, no user-generated content shown to others, no
  social media, no messaging or chat, no shared location, no advertising). The friend invite sends
  one private WhatsApp message from the user's own WhatsApp; it is not in-app messaging.
- Mature themes: all None (including Dating and Relationships: the friend loop is about shared
  time, not dating).
- Medical or wellness: Medical or treatment information None. Health or wellness topics
  **Infrequent** (the "How you feel" line and small remedies like water). That alone gives 9+.
- Sexuality or nudity, violence, chance-based activities: all None / No.
- **Age Categories and Override: "Override to Higher Age Rating", 18+.** Why: Sitara's terms,
  privacy policy and Play target audience are 18 and over, and Apple says an app whose terms set a
  higher minimum age must override to match.

## App Privacy answers (the "nutrition label")

As filled in App Store Connect by Hitesh for v0.9.5 (6 Dec 2026), and true for 1.0.0. Data used to
track you: **No** for everything. Re-check against the code before submitting 1.0.0
(`docs/RELEASE-1.0.md` P5).

| Apple data type | Linked to the user? | Purpose | What it is in Sitara |
| --- | --- | --- | --- |
| Contact Info > Name | Yes | App Functionality | The first name you give, and a friend's name if you invite them |
| Location > Coarse Location | Yes | App Functionality | The current city you pick, which sets the day's hours (typed, never GPS) |
| User Content > Other User Content | Yes | App Functionality | Birth date, time and place |
| Identifiers > User ID | Yes | App Functionality | The anonymous Supabase account id |
| Identifiers > Device ID | Yes | App Functionality | The daily note's push token |
| Usage Data > Product Interaction | Yes | Analytics, App Functionality | First-party usage events (`docs/analytics.md`); App Functionality because the same events stop good-wish lines repeating |
| Diagnostics > Other Diagnostic Data | No | Analytics, App Functionality | Our own error reports (no account id, 90 days) and Firebase's SDK diagnostics |
| Other Data > Other Data Types | No | Analytics | Declared by Firebase's SDK privacy manifests |

Not collected: precise location, contacts, health, financial info, browsing or search history,
purchases. The Yesterday check-in and Ask Sitara questions stay on the phone.

**Keep these in step with `app/ios/Runner/PrivacyInfo.xcprivacy`.** On 6 Dec 2026 (v0.9.7) the
manifest declares Name, Coarse Location, Other User Content, User ID, Device ID and Product
Interaction. Since 1.0.0 it also declares Other Diagnostic Data (not linked) for
our own error reports; Firebase's own manifests cover its part.

## Pricing, availability and EU trader status

Decided by Hitesh on 5 Dec 2026: Sitara is free and launches in **every country except China mainland**, on both the App Store and Google Play, **including the 27 EU countries from day 1**.

- **Why China mainland is excluded:** distribution there needs extra licensing, and the AI writer behind the readings (Anthropic) isn't offered there.
- **What including the EU requires:**
  1. **EU Digital Services Act (DSA) trader status.** A "trader" is anyone distributing apps as a business. Sitara qualifies, because ads and paid reads are planned.
     - **Apple:** declared under Business > Agreements > Compliance > Digital Services Act. Apple checks the email and phone with codes, then needs a document proving your name and address. The address, phone and email show on EU product pages only. Developers report this review can take weeks, and the app isn't sold in the EU until the status is Active. **Verified by Apple on 7 Dec 2026; the details are live on the EU App Store.**
     - **Google Play:** declared under Manage account > Account details > About you, then confirmed per app under App content. From 1 Mar 2027 Google shows a trader's phone and address to users worldwide, whatever countries the app is in.
  2. **GDPR.** The privacy policy must cover GDPR (lawful basis, user rights, transfers out of the EU) before the 1.0.0 public release. An EU representative (GDPR Article 27) is likely needed, because Sitara handles EU users' data regularly.
- **Mac and Vision Pro:** the "make available" boxes are unticked. The app hasn't been tested on either device.
