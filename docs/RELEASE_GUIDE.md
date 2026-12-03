# Anchor release guide (TestFlight first, then App Store)

What I changed in the project is listed at the bottom. This guide is everything you still need to do yourself, in order. Every answer App Store Connect asks for (privacy label, age rating, export compliance, review notes) is in `APP_STORE_DECLARATIONS.md`, with the reason for each, and the text to paste is in `APP_STORE_COPY.md`.

You need: a Mac with **Xcode 26 or later** (Apple requires current-SDK builds for upload), your paid Apple Developer account signed in under Xcode, Settings, Accounts.

---

## Part 1: Open and sanity check the project

1. Unzip `Anchor-project.zip`. Open `iOS/Anchor/Anchor.xcodeproj`.
2. Click the project (blue icon), then the **Anchor** target, then **Signing & Capabilities**. Set **Team** to your paid team. Tick **Automatically manage signing**. Do the same for the **AnchorWidgetExtension** target.
3. On the Anchor target, check these capabilities are listed. If one is missing, press **+ Capability** and add it:
   - **App Groups** with `group.page.aspens.anchor` ticked
   - **Journaling Suggestions**
   - **HealthKit** (the sleep journal's Apple Health connection; the entitlements file already has it, and the full checklist is in `docs/SLEEP.md`)
4. On the widget target, check **App Groups** has the same `group.page.aspens.anchor` ticked.
5. If Xcode shows a red error about a provisioning profile and an entitlement, that is the Journaling Suggestions entitlement. Add the capability by hand (step 3) and it will resolve.
6. MusicKit: go to developer.apple.com, Account, Certificates, Identifiers and Profiles, Identifiers, click `page.aspens.anchor`, tick **MusicKit** under App Services (it may be under the "App Services" tab), and Save. Only needed if you keep the "recent music" suggestion.
7. Open the Anchor target, **General**. Under **App Icons and Launch Screen**, the App Icon source should be `AppIcon`. You should see the anchor icon in the project navigator as `AppIcon.icon`. Double-click it to open it in Icon Composer if you want to tweak colours.
8. Check **Supported Destinations** on the Anchor target lists iPhone, iPad, and Mac (Designed for iPad).
9. Build and run on a real iPhone, then on an iPad simulator (and a real iPad if you have one). Quick test list:
   - Face ID lock opens and relocks
   - Lock screen widget shows a contact and tapping it reaches the call confirmation (widgets only show data after you open Plan once)
   - Add a trigger window, confirm a notification arrives
   - Journal, then the sparkles "journaling suggestions" button: no permission question should appear until you tap Show events, Show photos or Show songs, and each should ask once
   - Focus timer with the lock screen switch on: the timer shows on the lock screen and in the Dynamic Island, and never shows the task
   - Crisis card on Now, tap the region line at the bottom, change region
   - Rotate the iPad, check nothing looks broken
10. Check that `SUPPORT_EMAIL` in `website/src/content/meta.ts` is the address you want to be public. It appears on the privacy and support pages, and Apple may use it to contact you.

## Part 2: Host the website, privacy and support pages

1. The site in `website/` is a Vite and React app that builds to static pages, including `/privacy`, `/support` and `/demo`. Check it builds: `cd website && npm install && npm run build`.
2. Deploy from the `website/` folder with `npx vercel --prod`, or connect the GitHub repo in Vercel and set Root Directory to `website`. Vercel detects Vite: the build command is `npm run build` and the output directory is `dist`.
3. In Vercel, add `anchor.aspens.page` as a domain on that project. In Cloudflare DNS, add the CNAME Vercel tells you to (set it to **DNS only** while Vercel verifies).
4. Open https://anchor.aspens.page/privacy and /support in a browser to confirm they load. Apple requires both URLs to work before submission.

## Part 3: Create the app in App Store Connect

1. Go to appstoreconnect.apple.com, then **Business** or **Agreements**, and make sure the Apple Developer Program agreement is accepted.
2. **Apps**, **+**, **New App**.
   - Platforms: iOS
   - Name: Anchor (if taken, try "Anchor: Safety & Support")
   - Primary language: English (Australia)
   - Bundle ID: `page.aspens.anchor` (appears after Xcode has registered it; if not in the list, open Xcode once with signing set up)
   - SKU: anything unique, e.g. `anchor-ios-1`
3. Do not create a separate record for the widget. It ships inside the app.

## Part 4: Upload a build

1. In Xcode, set the run destination to **Any iOS Device (arm64)**.
2. You do not set the version or build number by hand. `scripts/version.sh` sets both on every build (see `VERSIONING.md`): the build number is the commit count, so it only goes up, which App Store Connect needs, and the widget gets the same numbers. Run `bash scripts/version-status.sh` to see what the next archive will be. If you want a new major version first (the first archive after `bash scripts/new-release.sh` is `1.1.0`), do that before you archive. Make sure the hooks are installed (`bash scripts/install-hooks.sh`) and that your clone has the full history and tags, or the numbers will be wrong.
3. **Product**, **Archive**. Wait for the Organizer window.
4. Select the archive, **Distribute App**, **App Store Connect**, **Distribute** (keep the defaults: upload, automatically manage signing).
5. Wait for the email, or watch **TestFlight** in App Store Connect. Processing takes 5 to 30 minutes. After it uploads, run `PUSH=1 bash scripts/tag-build.sh` so the build is tagged.
6. Before you upload, choose **Validate App** in the Organizer and read what it says about the privacy manifest, and see `APP_STORE_DECLARATIONS.md`, section 5. If you get an email with "ITMS-" warnings, forward me the text. The encryption key is now YES (D85, decided): on the first upload App Store Connect asks Apple's export compliance questions, answered as in section 6 of the declarations file.

## Part 4b: iCloud sync needs its schema deployed (TestFlight and App Store builds only)

A build you run from Xcode on your own device talks to CloudKit's **Development** environment, which makes record types as the app first saves each kind of thing. A TestFlight or App Store build talks to **Production**, which only has the record types you have deployed. If you skip this, sync works from Xcode and then fails in TestFlight. The container is `iCloud.page.aspens.anchor`.

1. Run the build from Xcode on a real device that is signed in to iCloud. In Settings, iCloud sync, switch sync on, and switch on Voice notes and photos as well. Then add at least one of each kind of thing you want synced: a task, a Journal entry, a check-in, a night of sleep, a voice note and a Journal photo. This makes the record types exist in Development.
2. Open the CloudKit Console from developer.apple.com (Account, then CloudKit Console) and choose the container `iCloud.page.aspens.anchor`.
3. Choose the **Development** environment and look at Schema, Record Types. You should see types whose names start with `CD_` (one for each kind of thing the database keeps) and a type called `StoredFile` (voice notes and photos). If one you expect is missing, add one of that kind of thing in the app with sync on, wait a minute, and look again.
4. Choose **Deploy Schema Changes**, read the list it shows, and deploy to Production. Apple moves and renames buttons now and then, so if the wording differs, look for the option that deploys the Development schema to Production.
5. Do this again whenever a patch adds a new kind of stored thing or a new stored field that syncs. Record types and fields can be added to Production but not taken away, so be sure before you deploy.

As far as the code shows, neither the database sync nor the voice note and photo sync runs a CloudKit query (the voice note and photo sync reads changes by zone), so no extra indexes should be needed. If a TestFlight build says a record type or field is missing, step 4 is the first place to look.

## Part 5: TestFlight

**Just you.**

1. App Store Connect, your app, **TestFlight**. When the build shows up, it may ask about encryption, which is D85 in `APP_STORE_DECLARATIONS.md`.
2. **Internal Testing**, **+** to create a group, add yourself (you must be a user on your team). Internal builds need **no Apple review**.
3. Install **TestFlight** on your phone, accept the invite, install Anchor.

**A public beta (anyone with the link).** This needs a short Beta App Review of the first build.

1. TestFlight, **Test Information**: paste the beta description, feedback email and What to Test from `APP_STORE_COPY.md`, add your contact details, the privacy policy URL, and the App Review notes. Sign-in is not required.
2. **External Testing**, **+** to make a group, add the build, and **Submit for Review**. It is usually a day or so.
3. When it is approved, open the group, switch on the **Public Link**, and copy it.
4. Put the link in `website/src/content/beta.ts` as `BETA_TESTFLIGHT_URL`, set `BETA_SIGNUP_OPEN` to `true`, run `cd website && npm run build`, and deploy. `/beta` stays unlisted and `noindex`.
5. Do part 4b (the CloudKit schema) **before** the build goes out, or sync will fail for testers.

A build lasts 90 days. Later builds in the same version usually reach existing testers without a second review.

## Part 6: App Store submission

1. In the app's **App Store** tab, on the version that matches your uploaded build (`bash scripts/version-status.sh` shows it; Apple accepts any dotted number):
   - Paste the copy from `APP_STORE_COPY.md` (name, subtitle, promo text, description, keywords, support URL, marketing URL optional).
   - **Screenshots**: iPhone 6.9 inch (1320 x 2868) and iPad 13 inch (2064 x 2752) are required. Easiest: run on the biggest simulator (iPhone 17 Pro Max style, iPad Pro 13 inch), press Cmd+S to save, and upload 3 to 6 of Now, Plan, Journal, Bridge, Thread. Do not show real personal data.
   - **Privacy Policy URL**: `https://anchor.aspens.page/privacy`
   - **Support URL**: `https://anchor.aspens.page/support`
2. **App Privacy**: choose **No, we do not collect data from this app**. The reasoning for each way data can leave the app, including the optional iCloud sync and AI tools, is in `APP_STORE_DECLARATIONS.md`, section 4. If you ever add analytics, a crash reporter, a server or a default AI provider, this answer changes.
3. **Age Rating**: answer the questionnaire as in `APP_STORE_DECLARATIONS.md`, section 3, which also covers the new Shared Location and Dating and Relationships questions every app has to answer by 12 Jan 2027. The Recovery counters can reference substance use, so answer those questions honestly too (see `RECOVERY_V2.md`). Read the rating Apple calculates, and if it is lower than 13+, set it to 13+ (decided, D87).
4. **Category**: Health & Fitness (primary). Avoid "Medical", which draws stricter review.
5. **Export compliance** is asked on upload or with the build: answer it as decided in D85 (`APP_STORE_DECLARATIONS.md`, section 6).
6. **Price**: Free. **Availability**: all countries is fine now that crisis numbers are region aware. Leave Mac (Designed for iPad) availability on if you want it.
7. **App Review Information**: your contact details, and paste the review notes from `APP_STORE_COPY.md`. No demo account is needed (there are no accounts).
8. Pick the uploaded build under **Build**, then **Add for Review**, then **Submit**. Review is usually 1 to 3 days.

## Likely review questions

- "Is this a medical app?" Answer in notes: no, it is a personal planning and journaling tool, it makes no diagnosis or treatment claims, and links to crisis lines.
- Permission strings are all present and only requested on use. If they ask about the Face ID prompt, it is the app's own lock, optional in Plan, Settings.
- If they mention the red "could not open saved data" banner: that is a safety fallback if the on-device database cannot open.

## After release: one rule that matters

Once real users have data, **every SwiftData model change must be migration-safe** (adding optional fields is fine, renaming or deleting fields is not without a migration plan). Tell me before you change a model after launch.

---

## What I changed in the project

- App group in code is now `group.page.aspens.anchor` (was the old `com.sorren` one, which would have left the widget empty). URL scheme name tidied.
- Added Icon Composer icon `Anchor/AppIcon.icon` (terracotta background, sage halo, cream anchor) and removed the old empty icon set.
- Added `PrivacyInfo.xcprivacy` for the app and the widget, wired into both targets.
- Added the export-compliance key (`ITSAppUsesNonExemptEncryption`, set to YES in patch RL2 because Anchor uses its own standard encryption, D85).
- iPad: all four orientations allowed on iPad, and "Mac (Designed for iPad)" turned on.
- Crisis numbers are region aware (AU, US, CA, UK, IE, NZ, plus a generic fallback with a helpline directory), default to the phone's region, and can be overridden from the card.
- Journaling Suggestions: added the entitlement and an "Apple's journaling suggestions" picker at the top of the journal suggestions sheet.
- Fixed a launch-crash risk: the app used to `fatalError` if the database could not open. It now falls back to a temporary store with a visible red banner, and never deletes your real data.
- Changed data protection from `complete` to `completeUntilFirstUserAuthentication`. Still encrypted at rest, but the app can now open its database when iOS launches it in the background while the phone is locked (for example a notification action). With `complete` that case would have failed.
- Privacy and support pages in `website/`.
- Patch RL1 (3 Dec 2026): declared the file timestamp and disk space API categories in the app's privacy manifest, added `scripts/check-privacy-manifest.mjs` so the manifest and the code cannot drift apart, added `APP_STORE_DECLARATIONS.md`, updated the store text, the TestFlight text and the review notes, and corrected the versioning, TestFlight, privacy and age rating steps above.
