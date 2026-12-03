# App Store declarations for Anchor

Every answer TestFlight and App Store Connect ask for, in the order they ask, with the reason and where in the code the answer comes from. Written 3 Dec 2026 from the code on `v2-recovery` and Apple's pages as they stood that day. Apple moves wording, so an answer marked (check) is my reading and should be compared with the live form before you press save.

I am not a lawyer. Where an answer is a legal call, this file gives the facts and the options and leaves the choice to you.

## 1. At a glance

| Item | Answer | Settled by | Needs you |
| --- | --- | --- | --- |
| App Privacy label | No, we do not collect data from this app | Section 4 | Read it once |
| Privacy manifests | Tracking off, nothing collected, three API categories declared in the app | RL1 and `scripts/check-privacy-manifest.mjs` | Run Validate on your archive (section 5) |
| Age rating | Answer the questionnaire as in section 3 | Section 3 | Check each answer against the live wording |
| New age rating descriptors | Shared Location: no. Dating and Relationships: no | No location code, no dating features | Answer by 12 Jan 2027 at the latest |
| Export compliance | Open: the project says NO, and I think that is probably wrong | Section 6 | D85 |
| Health data and iCloud | Open: App Review could read its rule on iCloud broadly | Section 7 | D86 |
| Copyright | 2026 Kousei Uchu | D80 | Nothing |
| Third-party licence text for `ambient.wav` and `ambient.mp3` | Still open in `REMAINING.md` | | Send the text, or replace the files |
| CloudKit schema in Production | Must be deployed before any TestFlight or App Store build can sync | `RELEASE_GUIDE.md`, Part 4b | D72 |

## 2. App information

| Field | Answer |
| --- | --- |
| Name | Anchor. If App Store Connect says it is taken, "Anchor: Safety & Support" |
| Subtitle | Your private safety & support (29 of 30 characters) |
| Primary category | Health & Fitness |
| Secondary category | Leave empty. Avoid Medical: it invites a stricter review and Anchor makes no medical claims |
| Content rights | Select that the app does not contain, show or access third-party content. The two ambient sound files and the speaker model are licensed and credited in About and `THIRD-PARTY-NOTICES.md`, which is a licence matter and not a content rights one |
| Price | Free |
| Availability | All countries. The crisis numbers are region aware, with a generic fallback |
| Privacy Policy URL | https://anchor.aspens.page/privacy |
| Privacy Choices URL | Leave empty. There is nothing to opt out of |
| Support URL | https://anchor.aspens.page/support |
| Marketing URL | Optional. https://anchor.aspens.page works |
| Copyright | 2026 Kousei Uchu |
| Accessibility (check) | If App Store Connect asks which accessibility features the app supports, I have not audited VoiceOver, Dynamic Type or the others, so do not claim support you have not tried. Leave it unanswered until you have |
| Health regulatory status (check) | Apple said that from spring 2026 apps in Health & Fitness or Medical can state their regulatory status in some regions. Anchor is not a medical device and is not regulated as one, so if the form asks, that is the answer. The store text says so too |

The store text is in `APP_STORE_COPY.md`. The privacy page and the support page must be live before you submit, and Apple checks both URLs.

## 3. Age rating

Apple's questionnaire now has the 4+, 9+, 13+, 16+ and 18+ ratings, with new required questions on in-app controls, capabilities, medical or wellness topics and violent themes. From 16 Nov 2026 it also asks about Shared Location and Dating and Relationships, and every app has to answer those by 12 Jan 2027. You will be asked again when you next submit anything.

My reading, from the code. The form's own wording decides, so read each question.

| Question group | Answer | Why |
| --- | --- | --- |
| In-app controls (parental controls, age assurance) | None | Anchor has neither |
| Unrestricted web access | No | Links open in the browser or in Spotify or Discord. There is no web view in the app |
| User-generated content, messaging, chat between users | No | Everything stays in the person's own app. Messages open the iOS composer and are sent by the person |
| Advertising | No | |
| AI features (check) | Describe them as optional tools that ask before every use, not a chatbot | See `OPTIONAL_FEATURES.md`. If the form asks about a chatbot or assistant, the answer is no: there is no conversation, only single actions on text the person picks |
| Health and wellness topics | Yes | It is a safety plan, journal and check-in app |
| Medical or treatment information | None, or the lowest choice on offer | Anchor gives no diagnosis, treatment or medication guidance. The crisis numbers are a directory. Everything else is the person's own words. Do not pick a higher answer than the form's own definition asks for, and do not pick a lower one either |
| Alcohol, tobacco or drug references (check) | Infrequent | The Recovery counters can be named for a substance by the person, and Anchor adds no such content of its own |
| Self-harm and suicide (check) | Answer honestly if there is a question. The app shows crisis lines and a safety plan, and it contains no depiction of either | |
| Violence, sexual content, profanity, horror, gambling, loot boxes | None | |
| Shared Location | No | No Core Location anywhere in the code |
| Dating and Relationships | No | |

I will not guess the rating Apple computes. After you answer, read what it shows. Apple lets you set a higher rating than it calculates and never a lower one; a higher one is a fair choice for an app whose subject is distress, and I would take 13+ over a lower one. That is a choice about the audience, not a rule.

## 4. App Privacy (the nutrition label)

**Answer: No, we do not collect data from this app.** Nothing else to fill in, and no data types to select.

Apple's definition of collect is sending data off the device in a way that lets you or your third-party partners reach it for longer than it takes to answer the request in real time. Its third-party partners are analytics tools, ad networks, SDKs and other vendors whose code is in the app. Walking every way data can leave Anchor:

| Path | Where it goes | Why it is not collected |
| --- | --- | --- |
| iCloud sync (off until switched on) | The person's own private CloudKit database and key-value store | The developer has no access to it. It is locked on the phone first, and the key never leaves the phone |
| AI tools, Ollama on the person's own computer | An address the person typed, confirmed for that exact address | Not the developer's server or a vendor's code. Nothing reaches anyone but the person's computer |
| AI tools, Other provider | An https address, key and model the person typed | The app names no provider and sends nothing until the person taps Send, each time. The service is chosen by the person and is not a partner of mine. This is my reading and Apple has not ruled on it (D68). If you ever add a default provider, or one the app suggests, this answer changes |
| Dictate and speaker separation | On the phone only | On-device recognition is required and the speaker model runs inside the app. FluidAudio is told to stay offline (`forbidDownloads()` in `SpeakerSeparation.swift`) and the model files are bundled |
| Apple Health | Read on the phone, never sent | Not included in sync, not sent anywhere |
| Widgets, Live Activity | App group on the phone | Never leaves the device |
| Exports, backups, share sheet | Where the person sends them | The person's act, not a transmission to me |
| Apple Music, Journaling Suggestions, Calendar, Photos, Reminders, Contacts | Handled by iOS | Apple's own privacy terms apply, and Anchor gets only what the person picks |
| Crash reports | Apple's own, if the person turns on sharing in iOS | Anchor has no crash reporter or analytics |

Things that would change this answer, each needing a new label and a new `Privacy.tsx`: analytics, a crash reporting SDK, a server of any kind, a default AI provider, ads, a sign-in. `scripts/check-privacy-manifest.mjs` fails if the app manifest ever lists collected data types, so the two cannot drift apart quietly.

Anchor does not track. `NSPrivacyTracking` is false in both manifests and there are no tracking domains. There is no App Tracking Transparency prompt and none is needed.

## 5. Privacy manifests

The app and the widget each have a `PrivacyInfo.xcprivacy`.

| Category | Reason | Where |
| --- | --- | --- |
| User defaults | CA92.1 (app) and 1C8F.1 (app and widget, for the app group) | Settings and flags throughout |
| File timestamp | C617.1: the date and size of files inside the app's own folders | `Support/LockMyData.swift` reads a file's modified date. It was not declared before RL1, which is the kind of gap Apple's upload email (ITMS-91053) points at |
| Disk space | E174.1: checking there is room before writing files | The FluidAudio package, which Anchor links, contains a free space check for its model download. Anchor never calls it (models are bundled and downloads are forbidden). I declared it anyway, because the code is in the binary and Apple's scan reads the binary. Leaving a declaration in that is not needed does no harm. If the privacy report in step 2 below does not list disk space, you can delete this block |

FluidAudio 0.18.3 ships no privacy manifest of its own. Apple's manifest requirement is strictest for a short list of widely used SDKs, and I do not know whether FluidAudio will ever be on it, so the app's own manifest covers it.

Before you submit, once, on your Mac:

1. Archive, then in the Organizer choose Validate App. Read any warning that mentions a privacy manifest or a required reason API.
2. In the Organizer, right-click the archive and choose Generate Privacy Report (check: Apple moves menu items). It combines every manifest in the build. Check it says no tracking and no collected data, and see whether it lists disk space.
3. If you get an ITMS-91053 email after upload, forward it to me. It names the category that is missing.

## 6. Export compliance (open, D85)

The project has `ITSAppUsesNonExemptEncryption = NO`, which tells Apple the app uses no encryption, or only kinds that are exempt from the paperwork. I do not think that matches what Anchor does.

What the code does: AES-256-GCM through CryptoKit for encrypted backups (`DataControlView.swift`), for password-protected web exports (`BridgeExportView.swift`, PBKDF2-SHA256 with 600,000 rounds) and for Lock my data and sync, with PBKDF2 through CommonCrypto. All of these are standard algorithms. None is proprietary.

What Apple says: its help pages list apps that use standard encryption algorithms in addition to the encryption in Apple's own operating system as needing an export compliance determination, and say that you carry the responsibility for claiming an exemption correctly. Using Apple's own HTTPS through `URLSession` is the exempt kind. Anchor's own encryption of its own data is not the same thing.

Options:

- **A. Leave it as NO.** Only if you have decided, as the exporter, that Anchor's use is exempt. I cannot tell you it is.
- **B. Change it to YES (or remove the key), and answer Apple's questions.** App Store Connect asks a short questionnaire on the first upload: whether the algorithms are standard, whether any are proprietary, and whether the app is available in France. Apple's page says what to upload for each answer, and if you give Apple documentation the separate year-end report is not needed. This is the one that matches Apple's own examples, and it is the one I would choose.
- **C. Ask someone qualified** (an export lawyer, or the BIS help line) before you choose.

Nothing in the project changes until you answer, because B changes what every upload asks.

## 7. Health data and iCloud (open, D86)

Apple's health guideline (5.1.3) says apps may not store personal health information in iCloud. Apple's own forums have several open questions about whether encrypted data in a developer's own private CloudKit container counts, and I could not find an answer from Apple.

The facts about Anchor:

- Apple Health data is never synced. Nights read from Health are removed from Anchor when sync is turned on, and Anchor stops bringing them in while it is on. `scripts/check-sync.mjs` checks this.
- What does sync is what the person typed: the safety plan, journal, check-ins, typed sleep nights, tasks, Recovery counters and the rest. It is locked on the phone first, the key never leaves the phone, and it goes only to the person's own private iCloud.
- Sync is off by default, starts only once every field that holds the person's words is locked, and has its own switch for voice notes and photos.
- Health data is not used for advertising, marketing or data mining, and goes to no one.

Two readings: that the rule means Apple Health data, which Anchor satisfies fully, or that it means anything about someone's health, in which case a mental health journal in CloudKit is exposed even when encrypted.

Options:

- **A. Keep sync, and say so in the review notes.** The notes in `APP_STORE_COPY.md` now state the facts above. If App Review accepts that, nothing is lost.
- **B. Ship the first release without the sync switch, and add it back once Apple has said how it reads the rule.** Safer for the first submission. The cost is a build with sync hidden, and the CloudKit Production schema should not be deployed until you choose, because it cannot be taken back.
- **C. Ask App Review first** with a question to the review team before you submit, which Apple offers through the contact option in App Store Connect.

I lean to A with B ready: if App Review rejects on this ground, tell me and I will write the patch that hides sync for the release. That is not decided for you.

## 8. App Review information

- Contact details, phone number included, so App Review can call.
- Sign-in required: no. There are no accounts.
- Notes: the text under App Review notes in `APP_STORE_COPY.md`. It covers every permission, the optional AI tools, Dictate, iCloud sync, the Health rules and Showcase mode.
- Showcase mode (Settings, Your data and help) shows every screen on made-up content, so a reviewer does not need to set anything up.
- A demo video is not required.

Likely questions, answered in the notes:

- *Is this a medical app?* No. It is a personal planning and journaling tool with no diagnosis or treatment claims. It links to crisis lines and says it cannot call anyone for you.
- *What is the Face ID prompt?* The app's own lock, optional, in Settings.
- *Why does it ask for the camera?* Only when a person taps Scan a QR code to read a recovery key from their other device. Nothing is saved or sent.
- *Why a local network permission?* Only when someone has typed the address of their own computer for the AI tools.

## 9. TestFlight

**Internal testing** (just you, and anyone on your team) needs no review.

**External testing, including a public link**, needs a short Beta App Review of the first build. It asks for:

| Field | What to put |
| --- | --- |
| Beta App Description | The text under TestFlight beta description in `APP_STORE_COPY.md` |
| Feedback Email | anchor@aspens.page |
| Contact information | Your name, phone and email |
| Privacy Policy URL | https://anchor.aspens.page/privacy |
| What to Test | The text under TestFlight What to test in `APP_STORE_COPY.md` |
| Review notes | The same App Review notes |
| Sign-in | Not required |

When the build is approved, make an external group, turn on its **public link** and copy the link. Then in `website/src/content/beta.ts` set `BETA_TESTFLIGHT_URL` to that link and `BETA_SIGNUP_OPEN` to `true`, build the site and deploy it. The `/beta` page stays unlisted and `noindex`.

A TestFlight build lasts 90 days. Later builds in the same version usually go to existing testers without a second review.

## 10. Submit checklist

Do these in order. Everything that needs only the code is done.

1. Answer D85 (encryption) and D86 (Health data and iCloud).
2. Send the licence text for the two ambient sound files, or replace them (`REMAINING.md`).
3. Read the privacy page and open its links (D28 says this was done on 9 Nov; read it again, because AB3, 47 and 48 changed pages since).
4. Deploy the CloudKit schema to Production (`RELEASE_GUIDE.md`, Part 4b), if D86 is A.
5. `bash scripts/check-all.sh`, then `bash scripts/version-status.sh`.
6. Archive, Validate App, Generate Privacy Report (section 5).
7. Upload. Then `PUSH=1 bash scripts/tag-build.sh`.
8. TestFlight: fill section 9, submit the build for Beta App Review.
9. When you are ready for the App Store: create the app record, paste the store text, upload screenshots from `scripts/make-screenshots.sh`, answer section 3 and section 4, and add the same build.
10. Press Add for Review, then Submit.
