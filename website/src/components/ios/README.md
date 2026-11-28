# Website copy of the app's design system

These files let the website draw the app's screens from real components instead of screenshots.

## How it fits together

- `scripts/sync-design.mjs` reads `Anchor.Theme` in `iOS/Anchor/Anchor/ContentView.swift` and writes
  `website/src/content/design.generated.json` and `website/src/styles/design.generated.css`.
  Colours (light and dark), corner radius and spacing come from there, so they follow the app automatically.
- `AnchorUI.tsx` and `anchor-ui.css` are hand-written copies of the shared Swift components: Card, SectionHeader,
  MenuRow, TileButtonLabel, TileRow, EmptyState and the two button styles. Sizes and font weights are copied from the Swift.
- The same script keeps a short fingerprint of each of those Swift components. If one changes, `scripts/check-all.sh`
  fails and names it. Update `AnchorUI.tsx` and `anchor-ui.css` to match, then run `node scripts/sync-design.mjs` once to accept it.
- The sample content (contacts, tasks, appointments, presets, recovery counter, affirmations and so on) comes from the app's own demo data.
  `scripts/sync-seed.mjs` reads `DemoMode.makeContainer` in `AnchorApp.swift` and writes `website/src/content/demo.seed.generated.json`.
  `website/src/content/seed.ts` turns that into what each card shows: the next appointment, the open tasks, the recovery counter and so on.
  Dates are worked out from today, so "In 4 days" stays correct. If the demo data changes in Swift, `check-all.sh` fails until you run `node scripts/sync-seed.mjs`.
- `scripts/sync-widgets.mjs` reads the widget table the Plan, Bridge and Thread tabs are built from (`WidgetID` and `WidgetTab` in
  `Views/Widgets`) into `website/src/content/widgets.generated.json`: each widget's title, icon and tint, which ones pair two to a row,
  the default order, and which are hidden by default (Sleep, so it sits under "More").
- `scripts/sync-seed.mjs` also expands helper calls the demo uses, such as `SafetyPlanSections.makeSections(...)`, by reading the helper's
  definition from the Swift.
- `IosApp.tsx` is the app shell: the status bar, help and settings buttons, large title and a tab bar that switches between the tabs in `tabs/`.
  `cards.tsx` holds the cards the Now tab and the Plan widgets share.
- Mascot text and the rest of the older demo content still come from `demo.generated.json` (`scripts/sync-demo.mjs`).

## Looking at it

Run `cd website && npm run dev` and open `/demo-now`. Add `?dark` for dark mode. The route exists only in dev.

## What is built

- **Now**: the whole tab, in the order `NowView.swift` lays it out. The Sleep card is left out because the app only shows it when its
  setting is on, and the demo does not turn it on.
- **Plan**: the widget layout from `PlanView.swift`, with half-width widgets paired, the "More" row and the Customise button.
- **Journal**: the Days timeline from `JournalView.swift`: day badges, entries with their recovery-day chips, check-ins with their five bars,
  bookmarks, search, and the title, search and Days / Month / Year control pinned while the entries scroll. 
- **Bridge** and **Thread**: their widget layouts, laid out by the same `WidgetStackView` as Plan. Things to raise has tickable rows, Next session has its two
  buttons, and Thread has the message log, the support calendar week strip, People, To future me, Things I haven't said and Boundaries.
- On tabs where the whole page scrolls (Now, Plan, Bridge, Thread), the large title collapses into a centred inline title as it does in the app.
- **Pushed screens**: each tab has its own navigation stack (`nav.tsx`, `IosApp.tsx`), with a back button, an inline title and a trailing pill, as in the app.
  Built so far, each opened from its widget: Contacts, Grounding tools, De-escalation scripts, Affirmations and the Safety plan (Plan);
  Personal goals and Feedback-loop diagrams (Bridge); Message log, Support calendar, People, To future me and Boundaries (Thread).
  Open one directly with `?tab=plan&screen=contacts`. The names are contacts, grounding, deescalation, affirmations, safety (tab plan),
  goals, diagrams (tab bridge), and messages, calendar, people, future, boundaries (tab thread).
  Tasks (quick lists, tasks grouped by when they are due, the facts on each card, ticking and adding) and Recovery are built too, opened from the Now and Plan cards.
  Session prep (for each clinician: next session, recovery, journal and sleep summaries worked out with the app's own rules, what is waiting to be raised, the bring list and prep notes, each card's "Add to prep notes"), Post-session notes,
  the Bridge draft list behind Things to raise, and Things I haven't said are built as well. The sleep numbers come from the demo's own loop, which `sync-seed.mjs` keeps a copy of so a change to it fails the check.
  The Feedback-loop diagram (the steps on a ring with arrows and plus or minus badges, then how each step leads to the next), a counter (the Summary's six swipeable pages, Savings, Calendar, Urges, Reasons and Today, with the Log an urge sheet, the pledge, the evening review and the Streaks and Times history),
  the Grounding tool editor (an iOS Form in a sheet, opened by tapping a tool) and the guided Grounding tool runner (`?sheet=runtool::5-4-3-2-1`) are built too. The check-in's optional questions open from the check-in sheet (`?sheet=checkin::questions`). Screens that need to know which item was tapped take an argument: `?screen=loop::Waking in the night`, `?screen=counter::Energy drinks`, `?screen=streaks::Energy drinks`, `?sheet=edittool::5-4-3-2-1`.
  Still to build: the editors behind each other row and the Map kind of Feedback-loop diagram. The counter's Today, pledge, review and Streaks screens were built from the Swift source before their reference pictures existed: run `scripts/save-reference-shots.sh` and compare them.
- **Sheets**: `nav.present('checkin')` shows the Now check-in over the whole app, with five working sliders (the Check in button on the Now tab opens it).
  Open it directly with `?sheet=checkin`.
- Inline titles are centred on the screen when they fit clear of the toolbar buttons, and sit next to the back button when they do not, as in iOS. Tapping the tab you are on goes back to its first screen.
- Cards and widgets that do not have a screen yet do nothing when tapped.
- Dates in the demo are worked out from a fixed "now" of 10:25 am on today's date (`demoNow` in `seed.ts`), which is the time of day the app's
  demo data is built around, so every visitor sees the same day grouping whatever their time zone.

Open `/demo-now` in `npm run dev`. Add `?tab=plan` (or journal, bridge, thread) to open a tab, `?full` to lay the whole screen out without scrolling,
and `?dark` for dark mode. Names, tasks you tick off or add, "Try another" and "Another" all work.

## Comparing against the app

`scripts/save-reference-shots.sh` (Mac with Xcode) records every screen of the real app into `reference-shots/` at 660 pixels wide,
with a `.json` beside each listing its buttons. Compare a rebuilt screen against `reference-shots/<name>.jpg`.
The older `website/public/shots/now.jpg` only shows the top of the Now tab as it was before the newer cards were added.

## Known differences from the app

- Icons are hand-drawn copies of the SF Symbols the app uses (SF Symbols cannot be used outside Apple platforms), so the shapes differ slightly.
- Rounded text uses `ui-rounded`, which only Safari has. Everywhere else it falls back to Nunito, which is close but not the same.
- Corners are circular, not iOS continuous corners.
- The tab bar is a plain frosted pill, not the system glass effect.
- The mascot in the app calls an `anchor` SF Symbol that does not appear on screen, so the website mascot has no anchor mark either.
- The crisis numbers are fixed for Australia, as in the app's demo.
