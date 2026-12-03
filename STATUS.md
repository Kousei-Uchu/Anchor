# Anchor: where things stand

*Short current picture, kept up to date by the patches. The running plan is `ANCHOR_PATCH_PLAN.md`, the history of each patch is `docs/PLAN_CHANGELOG.md`, and one line per patch is in `CHANGELOG.md`. The old build log is kept whole in `docs/BUILD_STATUS_HISTORY.md`.*

## What it is

A private safety plan, contacts and journal app for iPhone and iPad, in SwiftUI with SwiftData. Five tabs: Now, Plan, Journal, Bridge, Thread. Recovery (counters and streaks) is its own area, and sleep, tasks, routines, lists and a focus timer sit under Plan. A WidgetKit extension shows contacts, a counter and the focus timer on the lock screen. Anchor sends no data, or at most the minimum a feature you switch on needs: everything is stored on the phone, exports are files you choose to share, and the two optional extras that can send data (iCloud sync to your own private iCloud, and AI tools that ask before every send) are off until you turn them on.

## Branch and build

- Work is on `v2-recovery`. Patches are written as `.sh` files and pasted into Terminal; the Progress table in `ANCHOR_PATCH_PLAN.md` says which are pushed and which are written and waiting. Everything through R4 is pushed, and it builds and launches on your phone; what is left is trying each patch (see `REMAINING.md`). The sync work through SY3, R5 and the who-is-speaking work through VN5 are pushed too; the sync work through SY1b2 is confirmed to build, and SY2, SY3 and VN4a1 to VN5 are not yet.
- The code has never been compiled by the tool that writes the patches, which has no Xcode. It does run `bash scripts/check-all.sh`, which reads every Swift file with a parser and runs the content checks; that finds syntax slips, not compile errors. A patch is marked as building only after you have built it and told me so; on 9 Nov 2026 you confirmed everything pushed through R3 builds and works, and each newer patch stays "build not yet confirmed" until you do the same. 
- iCloud sync is off. The iCloud entitlement is in the app, and every store is opened with `cloudKitDatabase: .none` (FIX2) until SY1b makes the schema ready and turns sync on.
- Open `iOS/Anchor/Anchor.xcodeproj` in Xcode 26 or later. Two targets: the app and `AnchorWidget` (the widget extension). App group `group.page.aspens.anchor`; a shared Keychain item for the widget key (Patch 35a2).

## Where things live

| What | Where |
| --- | --- |
| The app | `iOS/Anchor/Anchor/` (Views by tab, Models, Support) |
| Widgets | `iOS/Anchor/AnchorWidget/`; `Support/WidgetDataStore.swift` is the only bridge |
| Privacy and support pages, website | `website/` (Vite and React); the privacy page is `src/pages/Privacy.tsx` |
| Promo video | `remotion-project/` |
| Screenshots, checks, backup tools | `scripts/` |
| Release steps, App Store text and every App Store Connect answer | `docs/RELEASE_GUIDE.md`, `docs/APP_STORE_COPY.md`, `docs/APP_STORE_DECLARATIONS.md` |
| Feature notes | `docs/` (`SLEEP.md`, `SHOWCASE.md`, `ENCRYPTION.md`, `EXPORT.md`, `OPTIONAL_FEATURES.md`, `BACKUP.md`, `RECOVERY_V2.md`, `REVIEW.md`, `SCREENSHOTS.md`) |
| Decisions in plain words | `docs/DECISIONS_EXPLAINED.md` |

## Fixed rules

- No scores, streak pressure, or readings of how you have been. Check-ins show your own values and nothing summed up.
- Reminders and notifications use generic lock-screen wording. Escalation is a local reminder to you, never an automatic message to anyone.
- Reminders are optional and off by default.
- AI is optional, off by default, never front and centre, never a chatbot, and turned off completely by one switch. The app never suggests a cloud model. Nothing is sent without the person seeing it first, and the original is always kept. See `docs/OPTIONAL_FEATURES.md`.
- Every question for the user is tracked in section 0.4 of the plan.
- The NSW mental health law screen is compiled only with the `PERSONAL_BUILD` flag and is not in the public build.

## Words used in the app

Tabs: Now, Plan, Journal, Bridge, Thread. The area for counters is Recovery. Message log is what you sent to people; Things I haven't said is the unsent drafts. In the data viewer each kind is named as its screen is (Contacts, Message log, To future me, Things I haven't said, Decision presets, Lists). The copy edit of every screen against this list was done in Patch 46b2.

## Not done

See the ⬜ rows in the Progress table of `ANCHOR_PATCH_PLAN.md`: the locking work (35b1, 35b2 and 35b3 are pushed, and 35d, the voice notes and photos, is pushed and waits for a build), the website pages and video (52 and 53; the Features and Philosophy pages, 47, the About page with the Support and Privacy updates, 48, and the unlisted beta page, 51, are written and wait to be pushed), the optional extras (Phase I: the AI switch and tools, dictation with voice notes, iCloud sync), and the web demo and Android work at the end.
