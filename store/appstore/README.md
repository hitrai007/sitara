# App Store listing (iPhone, English U.S.)

Everything typed or uploaded into **App Store Connect > Apps > Sitara: How is your day?** for bundle id
`today.sitara.app` (SKU `sitara-ios`). Prepared 4 Dec 2026, reusing the approved Google Play copy
(`store/play/`). The public submission waits for version 1.0.0; TestFlight needs none of this.
If anything changes in App Store Connect, change it here too.

## Why the App Store listing differs from Play

App Store Review guideline **4.3(b)** rejects apps in "saturated categories" (astrology is named)
unless they offer something distinct. So everything leads with what only Sitara does: how today is
likely to feel plus your best hour to the minute (search card, first screenshot) and the hour you
share with someone close (second screenshot, promotional text, review notes).

## The listing story (reworked 15 Dec 2026, ships with version 1.0.5)

Hitesh reviewed the live 1.0.4 listing on an iPhone on 15 Dec 2026. What was wrong, and the rule each
problem taught (these rules apply to every future listing change):

- **The search result card said only "sitara / How is your day?"**, wasting the one image most people
  see. Rule: the search card answers the question with a real sample reading.
- **The subtitle "Your good hour, to the minute" was not dumb proof** (what is a "good hour"?). Rule:
  the subtitle says what the app is in words anyone gets at a glance.
- **Captions sold feelings or non-features**: "Hard days, said kindly" (a feeling), "One small, free
  thing" (free is not a feature), "Tell Sitara how yesterday felt" and "Share your day as a simple card"
  (not reasons to download). Rule: every caption names something the app does for you; never sell a
  feeling ("calm", "kind", "plain words") as a feature; never say "free" as a feature.
- **Eight screenshots were too many and told no story.** Rule: five, in story order.

Decided by Hitesh on the mockup canvas (https://claude.ai/artifact/88FviuzMbWMfMabFQ8wLvz), with a
review by Fable and a prompt for Grok in `/mnt/project-files/appstore-listing/story-2026-12-15/`:

| Item | Decision | Why |
| --- | --- | --- |
| Subtitle | "Your day, read from the stars" | Says what the app is. "Horoscope" was rejected because it pushes away people who glance at newspaper horoscopes but don't "do astrology"; "horoscope" stays in the hidden keywords for search |
| Search card + header | "How is your day?" / "Slow until 1pm, then **lighter**." / "Your best hour: 1:03 to 1:54pm" | The brand question, answered the way the app answers it. A soft, realistic day, not a perfect one. A heavier "it's the day, not you" line felt disconnected and less soft, so it moved to ads only (see Custom Product Page) |
| Screenshots | 5, see below | One story: your day and hour, with someone, on heavy days, part by part, why |
| Promotional text + description | Dropped "Calm, plain words" (a feeling) and "free" (not a feature); Yesterday check-in no longer sold | Same rules as the captions |

**iOS 27 fact (checked 15 Dec 2026):** on iOS 27 the optional **Search Results asset replaces the
three screenshots** in search results, and the optional **Header asset** sits at the top of the
product page and pushes the screenshots below the fold. On older iOS, search still shows the first
three screenshots. So both the search card and the first three screenshots must tell the story alone.

**Custom Product Page (planned, for ads):** a second product page for paid traffic that opens on the
heavier line that matches the "it's not you" ad ("A heavy start. That's the day, not you. It should
feel lighter from 1:03pm."), so the ad and the store page match. Custom Product Pages need only a metadata review and
report their traffic separately in App Store Connect. Not made yet.

**When this goes live:** subtitle and screenshots can only change with a new version, so all of this is
entered in App Store Connect when 1.0.5 is submitted (Hitesh does it; steps in the PR that added this
section). Promotional text can change any time.

## Text fields

| App Store Connect field | Where it lives | Limit (used) |
| --- | --- | --- |
| Name | `Sitara: How is your day?` (reserved) | 30 (24) |
| Subtitle | `subtitle.txt` | 30 (29) |
| Promotional text | `promotional-text.txt` (can change any time without review) | 170 (110) |
| Description | `description.txt` (differs from Play since 15 Dec 2026: no "free", no Yesterday, heavy-day and reason lines) | 4,000 (976; first line differs from the promotional text, which shows right above it) |
| Keywords | `keywords.txt` | 100 (97) |
| Support URL | `https://sitara.today` (must show a way to contact us: hello@sitara.today) | |
| Marketing URL | `https://sitara.today` | |
| Privacy Policy URL | `https://sitara.today/privacy` | |
| Copyright | `2026 Hitesh Rai Rajwania` | |
| Primary category | Lifestyle | |
| Secondary category | none (Entertainment undercuts the premium positioning) | |
| Version | `1.0` (matches the 1.0.0 build; App Store Connect drops the last `.0`) | |
| App Review: sign-in required | **Untick it.** Sitara has no login; every install is an invisible anonymous account | |
| App Review: notes | `review-notes.txt` | 4,000 (863) |
| App Review: contact | Hitesh's name, phone and an email he reads (Apple calls if review is stuck); not shown publicly | |
| Version release | **Manually release this version**, so the store launch can line up with Play and the website | |
| Header asset (Header tab) | `header-3840x1646.png` (source `header-3840x1646.html`): top of the product page | 1 |
| Search Results asset | `search-3840x2560.png` (source `search-3840x2560.html`; Apple takes 5244x2950, 3840x2560 or 1920x1280). On iOS 27 it replaces the three screenshots in search; leaving it empty shows the first screenshots | 1 |

**Keywords, how Apple uses them:** Apple searches the name, subtitle and keyword field together, so
no keyword repeats a word from the name or subtitle (sitara, how, is, your, day, read, from, the, stars).
Commas only, no spaces after them. Apple does not search the description, which is why it can stay
plain. The keyword field is never shown to users, so it can carry search terms (horoscope, kundli,
jyotish, muhurat, rahu kaal) that the visible copy avoids.

## Header and search assets

Both are the same card at two sizes: wordmark, the small lavender question "How is your day?", the
answer "Slow until 1pm, then lighter." (only "lighter" in lavender, one lavender word per image), the
line "Your best hour: 1:03 to 1:54pm", and the faint day arc with the Bindu dot. Text stays in the
middle third because Apple crops the sides by orientation. The sample day is illustrative, written in
the engine's own wording. Rebuild either PNG by rendering its HTML at its exact size (Playwright or a
browser screenshot); fonts load from Google Fonts.

## Screenshots

`screenshots-6.3/01` to `05`, 1206x2622 PNG: App Store Connect (Dec 2026) asks for "iPhone with
Dynamic Island (medium display)", 6.1 or 6.3 inch, at 1206x2622 or 1179x2556, and rejected 1320x2868
there. They are the 1320x2868 set in `screenshots/` scaled down (kept in case a 6.9-inch slot is needed).
The screens are the real 1.0.4 screens retaken 11 Dec 2026 with `tools/store-screens/` (preset `ios`);
on 15 Dec 2026 only the captions were redrawn (the top 640px repainted in the background colour and the
new caption set in the preset's type), so no recapture was needed. Order and captions (decided 15 Dec):

1. How today is likely to feel, and your best hour.
2. Find the hour that suits you and someone close.
3. Heavy day? It's the day, not you. See when it eases.
4. Plan around the easier part of your day.
5. See the reason behind every reading.

Dropped on 15 Dec: one small thing, Yesterday, share card (not reasons to download).
Not live features are kept out, as on Play (see `store/play/README.md`). The people are made up;
what they read comes from the live engine. No. 2 shows Thursday 3 Dec, because James and Riya have no shared
hour on the 5th.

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
Interaction. Other Diagnostic Data for our own error reports is to be added in 1.0.0
(`docs/RELEASE-1.0.md` B5); Firebase's own manifests cover its part.

## Pricing, availability and EU trader status

Decided by Hitesh on 5 Dec 2026: Sitara is free and launches in **every country except China mainland**, on both the App Store and Google Play, **including the 27 EU countries from day 1**.

- **Why China mainland is excluded:** distribution there needs extra licensing, and the AI writer behind the readings (Anthropic) isn't offered there.
- **What including the EU requires:**
  1. **EU Digital Services Act (DSA) trader status.** A "trader" is anyone distributing apps as a business. Sitara qualifies, because ads and paid reads are planned.
     - **Apple:** declared under Business > Agreements > Compliance > Digital Services Act. Apple checks the email and phone with codes, then needs a document proving your name and address. The address, phone and email show on EU product pages only. Developers report this review can take weeks, and the app isn't sold in the EU until the status is Active. **Verified by Apple on 7 Dec 2026; the details are live on the EU App Store.**
     - **Google Play:** declared under Manage account > Account details > About you, then confirmed per app under App content. From 1 Mar 2027 Google shows a trader's phone and address to users worldwide, whatever countries the app is in.
  2. **GDPR.** The privacy policy must cover GDPR (lawful basis, user rights, transfers out of the EU) before the 1.0.0 public release. An EU representative (GDPR Article 27) is likely needed, because Sitara handles EU users' data regularly.
- **Mac and Vision Pro:** the "make available" boxes are unticked. The app hasn't been tested on either device.
