# Sitara 1.0.0: public release checklist (Android and iPhone)

Written 6 Dec 2026 (IST), revised 7 Dec for the early App Review plan. Live copy, kept in step with this file:
https://claude.ai/artifact/MVUWsBkKLPsdqpTb4QDK3m . If the two ever differ, this file in the repo is
the record; fix the other one.

This is the full list of what stands between the current test build (v0.9.7, build 17) and Sitara
being publicly downloadable on Google Play and the App Store. It says who does each step, what it
waits on, and when. Anyone picking this up cold should be able to run the release from this page and
the handbook (`docs/HANDBOOK.md`) alone.

How to read the tables: **Owner** is Hitesh (founder, holds every account and is the only person who
can click in Play Console, App Store Connect, Supabase, Anthropic and Cloudflare) or Claude (writes
code, docs, drafts and builds, through Hitesh's Mac when a build or deploy is needed). **Status** is
one of: Done, To do, Waiting (on Apple, Google or a person), Decide (a choice for Hitesh). Dates are
targets in India time.

---

## 1. The plan in one paragraph

Agreed by Hitesh on 6 Dec 2026: **features are frozen**. From now until launch only bugs get fixed.
v0.9.7 "soaks" (is used daily by real people) for about 12 days with 5 to 10 testers beyond Hitesh
and Richa, so problems show up before strangers see them. Google Play lets a new personal developer
account **apply** for a public ("production") release only after 12 testers have stayed opted in to a
closed test for 14 days in a row; Sitara reached 12 on 5 Dec, so the earliest application is
**19 Dec 2026**. Version 1.0.0 is the first public build on both stores.

**Revised 7 Dec 2026 (Hitesh):** 1.0.0 is v0.9.7 plus the iPhone privacy manifest fix and the
version number, nothing else. It goes to App Review about **9 Dec** with manual release, after the
privacy policy is live and the App Store screenshots and description are refreshed. The soak keeps
going; polish from it ships as 1.0.1. Play's timing is unchanged.

### Three corrections to the plan as first written

1. **19 Dec is when we can apply on Play, not when we ship.** Google says its review of a production
   application "usually takes seven days or less". Then the 1.0.0 release itself is reviewed (hours to
   a few days). A realistic public Android date is **about 23 to 28 Dec**. This still lands before the
   marketing plan's main paid push (from about 2 Jan, `docs/HANDBOOK.md` and the marketing plan).
2. **Apple review is the real critical path, so submit to Apple early (now about 9 Dec), not on 19 Dec.**
   Guideline 4.3(b) (Apple's rule against "saturated categories", and astrology is named) is
   rejecting astrology apps in 2026: Apple's developer forums show several such rejections between
   July and November 2026, one waiting about 15 days for review after resubmitting. App Store Connect
   can hold an approved build until we press Release ("Manually release this version" is already
   set), so an early submission costs nothing and buys time for one rejection and reply. Most reading
   and copy bugs are fixed on the server, with no new app build, so an early 1.0.0 is low risk. A bug
   that does need the app can ship as 1.0.1 (updates are reviewed too, usually faster).
3. **The privacy policy goes live now, with 0.9.7, not with 1.0.0.** Soak testers are real people
   whose birth details are stored on our server. Decision D83 (birth details stored in each person's
   own Supabase row) came with a rule: no real person's data is stored until a policy that matches the
   build is live. The live policy at sitara.today/privacy does not yet mention the push token,
   usage events, error reports or install source that v0.9.4 to v0.9.7 send. The held branch already
   has all of these and the GDPR wording. (Supabase Pro: Hitesh chose the day before launch; see P2.)

### Key dates

| Date (2026) | Milestone |
| --- | --- |
| Sun 6 Dec | Plan agreed, feature freeze. This checklist. |
| Mon 7 Dec, 7am | First daily note with the bowl tone heard (or not) on both phones |
| Mon 7 Dec | 0.9.7 live on Play closed test and TestFlight (uploaded 6 Dec); privacy policy merged |
| 7 to 9 Dec | Soak testers invited, feedback group open |
| 8 Dec | Headline mismatch bug diagnosed |
| 9 to 18 Dec | Soak. Bug fixes only (0.9.8, 0.9.9 if needed) |
| 8 Dec | 1.0.0 built on the Mac; privacy policy live; screenshots and description ready |
| about 9 Dec | 1.0.0 submitted to App Review, held for manual release (Hitesh, 7 Dec) |
| Sat 19 Dec | Play: Apply for production (14-day clock complete) |
| about 26 Dec | Play production access granted (Google: usually 7 days or less) |
| about 27 Dec | 1.0.0 to Play production, managed publishing on so it waits for our click |
| about 28 Dec to 2 Jan | Public launch: press Release on both stores the same day (or iPhone first, see 9) |

---

## 2. Soak: testers, feedback, monitoring

Why: two testers over a few days is a thin sample. Different phones, time zones, and birth details
(unknown birth time especially) find different bugs. Google's production application also asks how
engaged the closed testers were, and the current 16 Play testers are friends who mostly do not open
the app; a weak answer can make Google ask us to keep testing.

| # | Item | Owner | Status | Depends on | Date |
| --- | --- | --- | --- | --- | --- |
| S1 | Recruit 5 to 10 soak testers. Aim for: at least 3 on iPhone, at least 3 on Android, one who does not know their birth time, one living outside India (US or UK time zone), one small or older phone. Adults only (the app is 18+). | Hitesh asks; Claude drafts the invite message | To do | S2, P1 | 7 to 9 Dec |
| S2 | Give them access. Android: add their Gmail to the Play closed test list and send the opt-in link (guide G2). iPhone: the TestFlight public link (guide G3), which needs Apple's first external beta review to pass | Hitesh | Waiting on Apple for iPhone | 0.9.6 or 0.9.7 external beta review | 7 Dec |
| S3 | Ask the 16 existing Play testers to open the app on at least 3 or 4 days before 19 Dec, and nobody leaves the test (leaving resets their 14 days) | Hitesh | To do | E1 | 7 Dec |
| S4 | Feedback channel: one WhatsApp group "Sitara testers" for quick notes and screenshots, plus hello@sitara.today for anything private. Pinned rule: never post birth details or other people's names in the group. Claude drafts a day-3 and a day-7 check-in (5 short questions: did it feel true, anything confusing, anything that looked broken, did the 7am note arrive and sound, would you keep it) | Hitesh makes the group; Claude drafts | To do | S1 | 7 Dec |
| S5 | Triage every report: Claude logs it, labels it bug (fix now) or idea (park until after 1.0.0), and proposes fixes to Hitesh. No change ships without his go | Claude | Ongoing | S4 | 9 to 18 Dec |
| S6 | Daily health check, 2 minutes: alert emails at hello@sitara.today, `analytics.errors` (app and server failures), share of readings that fell back to the template wording, daily note sent and failed counts (`analytics.note_open_rate`, `note_stats`), Play Console Android vitals (crashes, freezes), App Store Connect crashes. Claude writes one saved SQL query for the Supabase SQL Editor | Claude writes; Hitesh runs (or Claude through the Mac when asked) | To do | P2 | Daily from 8 Dec |

What counts as a bug during the freeze: a crash or freeze, wrong data (wrong hour, wrong date or
zone), copy that breaks a written rule (`docs/voice-guide.md`, the headline and parts disagreeing, a
scary word), a broken layout, a flow that dead-ends. Not a bug: new copy ideas, new features, design
taste. Those go to the parked list for after 1.0.0.

---

## 3. Bugs and the 1.0.0 build

| # | Item | Owner | Status | Depends on | Date |
| --- | --- | --- | --- | --- | --- |
| B1 | **Headline mismatch.** At 10:19pm on 6 Dec the headline said "An even evening" while the Evening part was labelled "A slow patch". Every section must agree with the headline (content philosophy). Server-only fix merged to main 6 Dec (PR 10: evening and afternoon headlines follow the rows shown). No app rebuild | Claude | Merged; confirm the functions are deployed | Hitesh's "deploy" if not yet | 8 Dec |
| B2 | **Bowl tone audible.** No one has heard the daily note's tone yet (phones were on silent or connected to Android Auto). 7 Dec 7am: both phones with ringer on, not in Do Not Disturb. If Android stays silent, check Settings > Apps > Sitara > Notifications > Daily note > Sound; the channel locks its tone (handbook 12.5) | Hitesh and Richa listen; Claude fixes if silent | Done: the tone played at 7am on 7 Dec (Hitesh) | none | 7 Dec |
| B3 | Bug-fix builds as needed (0.9.8, 0.9.9). Each one: version number up, Play closed test, TestFlight | Claude builds; Hitesh uploads | As needed | S5 | 9 to 18 Dec |
| B4 | **Version 1.0.0.** `app/pubspec.yaml` 1.0.0+N, `kAppVersion` 1.0.0 (the server accepts 1.0.0 to 1.9.99), CHANGELOG, handbook, tag `v1.0.0`. A new build, not a relabel: the version is compiled in, and App Store Connect's "1.0" must match. Hitesh, 7 Dec: 1.0.0 also carries the polish (reopen greeting, midnight fixes, launch screens, daily-note card) and the new Ask Sitara questions | Claude | Done. **Build 20 is the one to submit and promote** (8 Dec: a reinstall starts fresh, handbook 8.5). Tested by Hitesh, on TestFlight, tagged `v1.0.0` on 8 Dec; Hitesh uploads the Play file to the closed track. Builds 18 and 19 came before it | none | 8 Dec |
| B5 | **iPhone privacy manifest.** Other Diagnostic Data (not linked; Analytics and App Functionality) in `app/ios/Runner/PrivacyInfo.xcprivacy` for our own error reports, matching App Store Connect | Claude | Done in build 18 (7 Dec) | none | 7 Dec |
| B6 | **Build and sign 1.0.0 on the Mac.** iPhone archive signed with the production entitlements copy (`aps-environment` production, `applinks:sitara.today`; the repo file says development), Xcode privacy report checked. Android: signed AAB | Claude through the Mac | Done for build 20 (8 Dec) | B4 | 8 Dec |
| B7 | **Full pass on real phones of 1.0.0**: onboarding with known and unknown birth time, reveal, Yesterday, Today, Tomorrow, add a person, invite on both phones, good wish, daily note and time change, offline, Delete my data, reinstall | Hitesh and Richa | Build 20 tested by Hitesh (8 Dec); the soak continues | B4 | to launch |
| B8 | Minimum version gate stays at 0.9.0. Raise it only if an old build would break (handbook 11.7) | Claude | Decided | none | none |

---

## 4. Privacy and legal

| # | Item | Owner | Status | Depends on | Date |
| --- | --- | --- | --- | --- | --- |
| P1 | **Put the privacy policy live before submitting.** Merge sitara-web branch `claude/privacy-goodwish-1796526470` to main. It holds the approved GDPR wording (lawful basis, rights, transfers, no EU representative named) plus every approved line since: push token, what Firebase receives, usage events, invite pre-fill, error reports, install source. Apple's reviewer reads the policy, so it must match the build. The good-wish thread owns the branch; it brings it up to date with main and checks the preview | Good-wish thread prepares; Hitesh says "merge" | Done: live 7 Dec (sitara-web PR 7, "Last updated 8 December 2026") | none | 7 Dec |
| P2 | **Supabase Pro** ($25 a month): daily backups and no free-tier limits. Hitesh decided on 6 Dec to switch the day before the public release. Claude's view, for the record: soak testers' birth details have no backup on the free plan, so switching at the soak start (about ₹2,000 more) is safer (guide G4) | Hitesh | Decided: day before launch | none | Day before launch |
| P3 | No EU or UK GDPR representative at launch (Hitesh, 5 Dec, on cost). Appoint at about 100 EU or UK users or the first sale (Euverify, about £490 a year, was the pick). Accepted risk | Hitesh | Decided | none | Later |
| P4 | EU trader (DSA) status. Apple verified the trader contact details on 7 Dec 2026, and they are now live on the EU App Store. Play's trader declaration was already done | Hitesh | Done | none | 7 Dec |
| P5 | Store privacy forms match 1.0.0. Play Data safety: personal info (name), location (approximate, typed city), app activity (app interactions), app info and performance (diagnostics), device or other IDs. App Store App Privacy: Name, Coarse Location, Other User Content, User ID, Device ID, Product Interaction, Other Diagnostic Data, Other Data Types; no tracking. Claude re-checks both against the code before submitting | Claude checks; Hitesh edits consoles if anything is off | To do | B4 | about 11 Dec |
| P6 | Consent line before anything is stored, and Delete my data, checked on 1.0.0 (part of B7) | Hitesh | To do | B4 | 12 to 17 Dec |

---

## 5. iPhone: App Store

| # | Item | Owner | Status | Depends on | Date |
| --- | --- | --- | --- | --- | --- |
| I1 | First external TestFlight review (0.9.6 build 16 waiting since 6 Dec). 0.9.7 (build 17) added to External Testers on 6 Dec; later builds pass quickly | Hitesh | Waiting on Apple | none | 7 to 8 Dec |
| I2 | **Launch task (Hitesh, 8 Dec): iPhone install link on the website.** Until it is set, iPhone taps on invites (`sitara.today/i/CODE`) and on sitara.today/get show "Sitara is coming to iPhone" and record no tap. Steps: (1) once Apple's external beta review passes, Hitesh turns on Public Link in the External Testers group and shares it; (2) Claude sets `IOS_BETA_URL` in sitara-web `functions/_lib/stores.js`; (3) at public launch, `IOS_APP_STORE_ID` (numeric Apple ID) and `IOS_PROVIDER_TOKEN` (the `pt` value from App Store Connect > Analytics > Campaigns) replace it (I9). Details: sitara-web README, `docs/analytics.md` 6a | Hitesh copies the link; Claude commits | To do (waiting on Apple's beta review) | I1 | when the beta review passes |
| I3 | **Screenshots from real readings.** The current ones show v0.8.0 screens and mock readings. Retake all 8 with `tools/store-screens/` at 1206x2622, the size App Store Connect accepted on 5 Dec (it refused 1320x2868 for that slot). Re-check after the engine upgrade goes live. Readings come from the engine's own preview output (`mocks/readings/`, regenerated by the real engine, PR 10). Good hour and shared hour first | Claude | Done 7 Dec on v0.9.7 screens; retake if the 1.0.0 polish changes these screens | B1 | 7 Dec |
| I4 | **Description refresh (approved by Hitesh 7 Dec, in `store/`)** for current features (daily note, good wish, people space). Promotional text can change any time without review; the description changes only with a new version, so it goes in with 1.0 | Claude proposes; Hitesh approves | To do | none | 8 Dec |
| I5 | **Review notes** (`store/appstore/review-notes.txt`): exact steps to see the good hour, the daily note and the shared hour; a reviewer has one device, so the notes say plainly how the shared hour works with two | Claude drafts; Hitesh approves | To do | none | 8 Dec |
| I6 | **Submit 1.0 for review** (guide G8): upload build 1.0.0 (20), select it under version 1.0, Add for Review, Submit. **Release stays manual**, so the soak continues and launch day stays ours | Hitesh | To do | B6, B7, I3 to I5, P5 | after the final screenshots |
| I7 | **If rejected under 4.3(b):** reply in App Store Connect asking which part looks the same as other apps, point to the good hour to the minute and the shared hour with exact steps and the video, and only then use the one appeal to the App Review Board. Do not strip features broadly. On a second try, consider dropping the most generic keywords (horoscope, zodiac) | Claude drafts; Hitesh sends | If needed | I6 | as it happens |
| I8 | Settled already: export compliance (`ITSAppUsesNonExemptEncryption` false, standard HTTPS only), age 18+, Lifestyle, every country except China mainland, EU included, Mac and Vision Pro off, push and invite links work on TestFlight builds | none | Done | none | 5 Dec |
| I9 | At release: put the numeric App Store id in `IOS_APP_STORE_ID` and the campaign provider token in `IOS_PROVIDER_TOKEN` (sitara-web `functions/_lib/stores.js`). Not earlier, or links would open an unreleased page | Hitesh gives the numbers; Claude commits | To do | Release | Launch day |

---

## 6. Android: Google Play

| # | Item | Owner | Status | Depends on | Date |
| --- | --- | --- | --- | --- | --- |
| E1 | Upload the 0.9.7 AAB (`~/Desktop/sitara-play/sitara-0.9.7-17.aab`) to the closed test (guide G1) | Hitesh | Done (6 Dec, 10:42pm) | none | 6 Dec |
| E2 | Keep 12 or more testers opted in, without a break, until 19 Dec. Do not remove testers or swap the tester list | Hitesh | Running | none | to 19 Dec |
| E3 | **Apply for production** on 19 Dec (guide G6). Google asks about the closed test (recruiting, engagement, feedback), the app (audience, value, first-year installs) and readiness (what changed after testing). Claude drafts honest answers from the soak log | Claude drafts; Hitesh submits | To do | E2, S5 | 19 Dec |
| E4 | Play listing: same text update as I4 and 8 new screenshots at 1080x1920 from real readings | Claude; Hitesh uploads and approves | To do | B1, I4 | about 10 Dec |
| E5 | Data safety re-check (P5) | Claude | To do | B4 | about 11 Dec |
| E6 | **Production release** of 1.0.0 (guide G7): Production track, all countries (EU included), full rollout (a staged rollout means nothing with no users yet), release notes, managed publishing on so it goes live only when we click Publish | Hitesh | To do | E3 approved, B4 | about 27 Dec |
| E7 | Read the pre-launch report (Google's own test devices) for crashes on each new upload | Claude reads what Hitesh shares | To do | E1 | each upload |
| E8 | Android app links verified: `assetlinks.json` lists the Play signing fingerprints | none | Done | none | 5 Dec |

---

## 7. Website and links (sitara.today)

| # | Item | Owner | Status | Depends on | Date |
| --- | --- | --- | --- | --- | --- |
| W1 | Until Play production, an Android visitor who is not a tester sees "item not found" on Play from sitara.today/get. Do not promote the Get button for Android before launch (the marketing plan's waitlist page covers Phase 0) | Hitesh | Known | E6 | to launch |
| W2 | iPhone links: beta link during soak (I2), App Store at launch (I9). The "coming to iPhone" text disappears by itself once either is set | Claude | To do | I2, I9 | 8 Dec, launch |
| W3 | Privacy policy live (P1) | Claude, Hitesh | To do | P1 | 7 Dec |

---

## 8. Launch-day operations

| # | Item | Owner | Status | Depends on | Date |
| --- | --- | --- | --- | --- | --- |
| L1 | Anthropic: monthly spend limit about $120 and an email alert near 80% (guide G5). Auto-reload was set with the error plan. If the limit is hit, readings fall back to template wording, so it is a quality issue, not an outage | Hitesh | To do | none | Launch day (or now) |
| L2 | Delete the 30-day test API key (`SITARA_ANTHROPIC_KEY`, used only by Claude's cloud tests) in the Anthropic Console, and remove it from the cloud environment. The production key `sitara-production` stays | Hitesh | To do | Testing ended | Launch day |
| L3 | Back up `~/.sitara/` (Play upload key, its password, Firebase service account) somewhere offline | Hitesh | To do | none | Before 1.0.0 |
| L4 | Press **Release this version** in App Store Connect and **Publish** in Play's managed publishing in the same hour; set I9; post on socials per the marketing plan | Hitesh | To do | I6 approved, E6 approved | Launch |
| L5 | First 48 hours: alerts, `analytics.errors`, writer cost per day (`engine_runs`), Supabase usage, store reviews | Claude watches with Hitesh | To do | L4 | Launch +2 days |

---

## 9. Decisions

1. **Decided 7 Dec (Hitesh): submit to Apple early, about 9 Dec, with manual release.** 1.0.0 is
   v0.9.7 plus the iPhone privacy manifest fix and the version number, nothing else. Polish found
   during the soak ships as 1.0.1. Why: guideline 4.3(b) rejections of astrology apps were common in
   2026, and an early submission leaves time for one rejection and a reply before Play opens.
2. **Open: same-day launch on both stores, or iPhone first if Apple approves first.** The marketing
   plan already suggests a quiet soft launch per store with the paid push from about 2 Jan. iPhone
   first gets real users and working iPhone invite links sooner; the cost is a split announcement.

## 10. Console guides, step by step

Menu names are as of December 2026 and can shift slightly. When a step is due, Claude walks
through it live.

### G1. Upload a build to the Play closed test
1. play.google.com/console, signed in as sitaratoday@gmail.com. Open "Sitara: How is your day?".
2. Left menu: Test and release > Testing > Closed testing. Open the existing track.
3. Create new release. Drag in the `.aab` file. Wait for it to process.
4. Release name fills itself (for example `17 (0.9.7)`). Release notes: one or two plain lines.
5. Next, then Save and publish. Google reviews it, usually within a day.

### G2. Add soak testers on Play
1. Same Closed testing track > Testers tab.
2. Open the email list in use and add each tester's Gmail (the address their Play Store uses). Save.
3. Copy the "Join on Android" or web opt-in link on that tab and send it to them. They tap it, accept,
   then install from Play. Joining late is fine; only the first 12 needed to be in by 5 Dec.

### G3. TestFlight public link
1. appstoreconnect.apple.com > Apps > Sitara > TestFlight.
2. Left: External Testers group. Once a build there shows as approved for testing, open the group.
3. Public Link: Enable Public Link. Optionally set a tester limit (for example 20). Copy the link.
4. Paste it to Claude in this project; Claude sets `IOS_BETA_URL` on the website. Testers open the
   link on an iPhone, install TestFlight, then Sitara.

### G4. Supabase to Pro
1. supabase.com/dashboard, signed in as sitaratoday@gmail.com.
2. Top left: the organisation. Organisation settings > Billing.
3. Change subscription plan > Pro. Add the card. Confirm. Nothing restarts; the project
   `kjnpvzagetqrtottsiql` stays as it is.
4. Under Billing, check spend cap is on (the default), so there are no surprise overage charges.

### G5. Anthropic spend limit and the test key
1. console.anthropic.com, signed in as sitaratoday@gmail.com.
2. Settings > Limits: set the monthly spend limit to about $120 and add an email notification near
   $95.
3. Settings > API keys: find the 30-day test key and Delete it (launch day, L2). Do not touch
   `sitara-production`.

### G6. Play: Apply for production (19 Dec or later)
1. Play Console > the app > Dashboard. The "Apply for production" step unlocks once 12 testers have
   been opted in for 14 days in a row.
2. Answer the three sections with Claude's draft (E3). Be honest about tester engagement.
3. Submit. Google usually replies within 7 days by email and on the dashboard.

### G7. Play: production release with managed publishing
1. Play Console > the app > Publishing overview > turn on Managed publishing (changes then wait for
   your click).
2. Test and release > Production > Countries / regions: add all countries.
3. Create new release, upload the 1.0.0 `.aab`, release notes, rollout 100%. Save, send for review.
4. When review passes, Publishing overview shows it ready. On launch day press Publish.

### G8. App Store: submit 1.0 for review
1. Upload the 1.0.0 build (Claude prepares the IPA; upload with Transporter). Wait for it to process
   (about 15 to 30 minutes, an email arrives).
2. App Store Connect > Sitara > App Store tab > iOS App 1.0 Prepare for Submission.
3. Build: pick 1.0.0. Screenshots: upload the new set. App Review Information: paste the new review
   notes and contact phone. Version release: Manually release this version.
4. Add for Review, then Submit to App Review. Apple replies in a day or a few (longer if questioned).
5. When approved the status reads "Pending Developer Release". On launch day: Release this version.

---

## 11. Words used here

- **Soak:** using a nearly final build daily for a while, changing only bugs, to see what breaks.
- **Closed test / production (Play):** a closed test reaches only listed testers; production is the
  public store page.
- **TestFlight:** Apple's beta app. Internal testers need no Apple review; external ones (anyone with
  the public link) need a light beta review once per version.
- **Guideline 4.3(b):** Apple rejects apps in crowded categories (astrology is named) unless they
  offer something clearly different. Sitara's difference: the good hour to the minute, and the hour
  two people share.
- **Managed publishing (Play) / Manual release (Apple):** an approved release waits for our click, so
  both stores and the website can go live together.
- **DSA trader status:** the EU Digital Services Act requires app sellers to show contact details on
  EU store pages.
- **GDPR Article 27 representative:** a company in the EU or UK that stands in for a non-EU business
  on data questions. Deferred (P3).
- **Template wording:** the plain, pre-written reading used when the AI writer is unavailable.

Sources checked 6 Dec 2026: Google Play Console Help "App testing requirements for new personal
developer accounts" (answer 14151465); Apple Developer Forums threads 852875, 839958 and others on
4.3(b) astrology rejections; App Store Connect behaviour recorded in `store/appstore/README.md`.
