//
//  SettingsView.swift
//  Anchor
//
//  The one place app-wide settings live. Plan (and every other read screen)
//  is for things to reach; anything you switch on or off, or set a time for,
//  is configured here, behind the gear. Deliberately plainer than the card
//  screens: flat grouped rows on the quieter settings background.
//

import SwiftUI
import SwiftData
import UIKit

/// Daily check-in preferences, shared by Settings (which edits them) and Plan
/// (which re-applies the schedule when it appears, so the notification never
/// silently lapses just because Settings wasn't opened).
enum DailyCheckInSettings {
    static let enabledKey = "anchor.dailyCheckIn.enabled"
    static let hourKey = "anchor.dailyCheckIn.hour"
    static let minuteKey = "anchor.dailyCheckIn.minute"

    @MainActor
    static func reapplyIfEnabled(using context: ModelContext) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: enabledKey) else { return }
        let hour = defaults.object(forKey: hourKey) as? Int ?? 20
        let minute = defaults.object(forKey: minuteKey) as? Int ?? 0
        NotificationScheduler(context: context).scheduleDailyCheckIn(hour: hour, minute: minute)
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecoveryCounter.sortOrder) private var allCounters: [RecoveryCounter]
    @Query private var routinesStored: [Routine]
    /// Sorted after the items are opened, because a locked value cannot be sorted by the database (Patch 35g3).
    private var routines: [Routine] { routinesStored.sortedByKey { $0.createdAt } }
    @Query(sort: \TrustedContact.sortOrder) private var helloContacts: [TrustedContact]

    @StateObject private var appLock = AppLock.shared
    @State private var faceIDEnabled = AppLock.shared.isEnabled
    @AppStorage(PrivacyCoverSettings.hideInSwitcherKey) private var hideInSwitcher = true
    @AppStorage(FeatureSwitch.offKey) private var featuresOffRaw = ""
    @State private var showTour = false

    @AppStorage(TabLayoutStyle.storageKey) private var layoutRaw = TabLayoutStyle.widgets.rawValue
    @AppStorage(DailyCheckInSettings.enabledKey) private var dailyCheckInEnabled = false
    @AppStorage(DailyCheckInSettings.hourKey) private var dailyCheckInHour = 20
    @AppStorage(DailyCheckInSettings.minuteKey) private var dailyCheckInMinute = 0

    @AppStorage(PomodoroSettings.alertsKey) private var focusAlertsEnabled = false
    @AppStorage(PomodoroSettings.lockScreenKey) private var focusLockScreenEnabled = false

    @AppStorage(RecoverySettings.pledgeEnabled) private var pledgeEnabled = false
    @AppStorage(RecoverySettings.pledgeHour) private var pledgeHour = 8
    @AppStorage(RecoverySettings.pledgeMinute) private var pledgeMinute = 0
    @AppStorage(RecoverySettings.reviewEnabled) private var reviewEnabled = false
    @AppStorage(RecoverySettings.reviewHour) private var reviewHour = 20
    @AppStorage(RecoverySettings.reviewMinute) private var reviewMinute = 30
    @AppStorage(RecoverySettings.milestonesEnabled) private var milestonesEnabled = false
    @AppStorage(RecoverySettings.hideStreaks) private var hideStreaks = false
    @AppStorage(RecoverySettings.showLongest) private var showLongest = false
    @AppStorage(AppointmentReminders.dayBeforeKey) private var remindDayBefore = false
    @AppStorage(AppointmentReminders.sameDayKey) private var remindSameDay = false
    @AppStorage(AppointmentReminders.eveningHourKey) private var eveningHour = AppointmentReminders.defaultEveningHour
    @AppStorage(AppointmentReminders.eveningMinuteKey) private var eveningMinute = 0
    @AppStorage(SleepSettings.nowCardKey) private var sleepNowCard = false
    @AppStorage(SleepSettings.journalKey) private var sleepInJournal = false
    @AppStorage(SleepSettings.checkInKey) private var sleepInCheckIn = false
    @AppStorage(SleepSettings.reminderEnabledKey) private var sleepReminderOn = false
    @AppStorage(SleepSettings.reminderHourKey) private var sleepReminderHour = 8
    @AppStorage(SleepSettings.reminderMinuteKey) private var sleepReminderMinute = 0
    @AppStorage(DictationSettings.enabledKey) private var dictationOn = false
    @AppStorage(DictationSettings.keepVoiceNoteKey) private var dictationKeepsNote = false
    @AppStorage(DictationSettings.labelSpeakersKey) private var dictationLabels = false
    @AppStorage(PeopleSettings.key) private var findSpeakersOn = false
    @AppStorage(WidgetTab.plan.hiddenKey) private var planHiddenRaw = WidgetTab.plan.defaultHiddenRaw
    @Query private var sleepEntries: [SleepEntry]

    /// Recovery is optional and discreet: its settings only appear once the
    /// user has a counter (or already has a recovery reminder switched on, so
    /// it can always be turned back off).
    private var showsRecovery: Bool {
        allCounters.contains { !$0.isArchived } || pledgeEnabled || reviewEnabled || milestonesEnabled
    }

    /// Sleep is invisible until it is used: its setting only appears once the
    /// Sleep widget has been turned on or a night has been written down (or
    /// the card is already on, so it can always be turned back off).
    private var showsSleep: Bool {
        !sleepEntries.isEmpty || sleepNowCard || sleepInJournal || sleepInCheckIn || sleepReminderOn || !WidgetLayoutStore.decode(planHiddenRaw).contains(.sleep)
    }

    var body: some View {
        NavigationStack {
            Form {
                Anchor.SettingsSection(
                    title: "Privacy",
                    footer: (appLock.canAuthenticate()
                        ? "Locks Anchor independently of your phone's own lock."
                        : "This device doesn't have Face ID, Touch ID, or a passcode set up.")
                        + " Hiding Anchor in the app switcher shows a plain screen instead of what was open, whether or not Face ID is on."
                ) {
                    Anchor.SettingsToggle(title: "Require Face ID", isOn: $faceIDEnabled)
                    Anchor.SettingsToggle(title: "Hide Anchor in the app switcher", isOn: $hideInSwitcher)
                }

                Anchor.SettingsSection(title: nil) {
                    pageLink("Reminders") { remindersPage }
                    if showsRecovery && FeatureSwitch.isOn(.recovery, in: featuresOffRaw) {
                        pageLink("Recovery") { recoveryPage }
                    }
                    if showsSleep && FeatureSwitch.isOn(.sleep, in: featuresOffRaw) {
                        pageLink("Sleep") { sleepPage }
                    }
                    if FeatureSwitch.isOn(tab: .journal, in: featuresOffRaw) {
                        pageLink("Journal") { journalPage }
                    }
                }

                Anchor.SettingsSection(
                    title: "Layout",
                    footer: "Widgets show live content you can use directly. Icons is the classic grid of buttons."
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Plan, Bridge & Thread")
                            .font(.system(.subheadline, design: .rounded))
                        Picker("Plan, Bridge & Thread", selection: $layoutRaw) {
                            Text("Widgets").tag(TabLayoutStyle.widgets.rawValue)
                            Text("Icons").tag(TabLayoutStyle.icons.rawValue)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                    .padding(.vertical, 2)

                    if layoutRaw != TabLayoutStyle.icons.rawValue {
                        NavigationLink {
                            CustomiseWidgetsView()
                        } label: {
                            Text("Customise widgets")
                                .font(.system(.subheadline, design: .rounded))
                        }
                    }
                }

                Anchor.SettingsSection(title: nil) {
                    pageLink("Features") { FeaturesGateView() }
                    pageLink("Your data and help") { dataAndHelpPage }
                }
            }
            .anchorSettingsStyle()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .guideButton("settings", placement: .topBarLeading)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: faceIDEnabled) { _, isOn in appLock.isEnabled = isOn }
            .onChange(of: dailyCheckInEnabled) { _, _ in applyDailyCheckIn() }
            .onChange(of: sleepReminderOn) { _, isOn in
                if isOn { NotificationScheduler.askForPermissionIfNeeded() }
                SleepReminder.refresh()
            }
            .onChange(of: remindDayBefore) { _, isOn in
                if isOn { NotificationScheduler.askForPermissionIfNeeded() }
                AppointmentReminders.refresh(using: modelContext)
            }
            .onChange(of: remindSameDay) { _, isOn in
                if isOn { NotificationScheduler.askForPermissionIfNeeded() }
                AppointmentReminders.refresh(using: modelContext)
            }
            .onChange(of: eveningHour) { _, _ in AppointmentReminders.refresh(using: modelContext) }
            .onChange(of: eveningMinute) { _, _ in AppointmentReminders.refresh(using: modelContext) }
            .onChange(of: sleepReminderHour) { _, _ in SleepReminder.refresh() }
            .onChange(of: sleepReminderMinute) { _, _ in SleepReminder.refresh() }
            .onChange(of: focusAlertsEnabled) { _, isOn in PomodoroSettings.alertsChanged(isOn) }
            .onChange(of: focusLockScreenEnabled) { _, isOn in PomodoroSettings.lockScreenChanged(isOn) }
            .onChange(of: dailyCheckInHour) { _, _ in applyDailyCheckIn() }
            .onChange(of: dailyCheckInMinute) { _, _ in applyDailyCheckIn() }
            .onChange(of: pledgeEnabled) { _, isOn in recoveryRemindersChanged(isOn) }
            .onChange(of: reviewEnabled) { _, isOn in recoveryRemindersChanged(isOn) }
            .onChange(of: milestonesEnabled) { _, isOn in recoveryRemindersChanged(isOn) }
            .onChange(of: pledgeHour) { _, _ in RecoveryNotifications.refresh(using: modelContext) }
            .onChange(of: pledgeMinute) { _, _ in RecoveryNotifications.refresh(using: modelContext) }
            .onChange(of: reviewHour) { _, _ in RecoveryNotifications.refresh(using: modelContext) }
            .onChange(of: reviewMinute) { _, _ in RecoveryNotifications.refresh(using: modelContext) }
        }
    }

    // MARK: Settings pages (Patch 56)

    /// A row in the Settings list that opens one of the pages below. The page names are the old section names,
    /// so the directions the app gives ("Settings, Journal", "Settings, Reminders") still lead to the same place.
    private func pageLink<Page: View>(_ title: String, @ViewBuilder page: @escaping () -> Page) -> some View {
        NavigationLink {
            page()
        } label: {
            Text(title).font(.system(.subheadline, design: .rounded))
        }
    }

    private var remindersPage: some View {
        Form {
            Anchor.SettingsSection(
                title: "Reminders",
                footer: "Gentle and optional. Totally fine to skip when one comes."
            ) {
                Anchor.SettingsToggle(title: "Daily check-in", isOn: $dailyCheckInEnabled)
                if dailyCheckInEnabled {
                    Anchor.SettingsTimeRow(time: timeBinding($dailyCheckInHour, $dailyCheckInMinute))
                }
                Anchor.SettingsToggle(title: "Focus timer alerts", isOn: $focusAlertsEnabled)
                Anchor.SettingsToggle(title: "Focus timer on the lock screen", isOn: $focusLockScreenEnabled)
            }

            if routines.contains(where: { !$0.isBlank }) {
                Anchor.SettingsSection(
                    title: "Routine reminders",
                    footer: "Off until you switch one on. The days are set in the routine itself, and the lock screen never shows its name."
                ) {
                    ForEach(routines.filter { !$0.isBlank }) { routine in
                        RoutineReminderSettingsRow(routine: routine)
                    }
                }
            }

            Anchor.SettingsSection(
                title: "Session reminders",
                footer: "Off until you switch one on. The evening before comes at the time you choose, from 4 pm to 10:59 pm. The lock screen only says something you planned is coming up, never who it is with. Tap a reminder and Anchor opens Session prep for that person."
            ) {
                Anchor.SettingsToggle(title: "The evening before", isOn: $remindDayBefore)
                if remindDayBefore {
                    Anchor.SettingsTimeRow(title: "Evening time", time: eveningBinding)
                }
                Anchor.SettingsToggle(title: "A couple of hours before", isOn: $remindSameDay)
            }

            if helloContacts.contains(where: { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                Anchor.SettingsSection(
                    title: "Hello reminders",
                    footer: "Off until you switch one on. At most one comes on any day, and the lock screen never shows a name."
                ) {
                    ForEach(helloContacts.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { contact in
                        HelloReminderSettingsRow(contact: contact, all: helloContacts)
                    }
                }
            }

            if helloContacts.contains(where: { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                Anchor.SettingsSection(
                    title: "Support day reminders",
                    footer: "Off until you switch one on. For a person who can see a day on your Support calendar, a reminder at 9 am the morning of that day or the day before. It takes the place of a hello that day, and at most one comes on any day. The lock screen never shows a name."
                ) {
                    ForEach(helloContacts.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { contact in
                        SupportDayReminderSettingsRow(contact: contact, all: helloContacts)
                    }
                }
            }

            if helloContacts.contains(where: { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                Anchor.SettingsSection(
                    title: "Follow-up reminders",
                    footer: "Off unless you choose one when you write to someone. It comes a few days later at 10 am. It takes the place of a hello that day, and at most one comes on any day. The lock screen never shows a name."
                ) {
                    FollowUpSettingsRow()
                }
            }

            if helloContacts.contains(where: { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                Anchor.SettingsSection(
                    title: "Hard-time reminders",
                    footer: "Off until you switch one on. At the start of a trigger window you pick, a reminder that this person is one option. A support day or a follow-up keeps its day over it, it takes the place of a hello, and at most one comes on any day. The lock screen never shows a name or says what it is about."
                ) {
                    ForEach(helloContacts.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { contact in
                        CompanionSettingsRow(contact: contact)
                    }
                }
            }

            if helloContacts.contains(where: { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                Anchor.SettingsSection(
                    title: "After-session reminders",
                    footer: "Off until you switch one on. After a session you have scheduled, a reminder to ask whether you want to tell this person how it went. It comes at 6 pm, or at least two hours after a late session starts, and if that would be after 9 pm it comes the next morning at 9. A support day, a follow-up or a hard-time reminder keeps its day over it, and at most one comes on any day. The lock screen never shows a name or says what it is about."
                ) {
                    ForEach(helloContacts.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { contact in
                        AfterSessionSettingsRow(contact: contact)
                    }
                }
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var recoveryPage: some View {
        Form {
            Anchor.SettingsSection(
                title: "Recovery",
                footer: "Reminders and widgets use generic wording, like \"A quiet moment for yourself?\", so nobody reading your lock screen learns what you're tracking. You can show a counter's name outside the app by turning that on for the counter. Your longest run stays hidden until you switch on Show my longest run."
            ) {
                Anchor.SettingsToggle(title: "Daily pledge", isOn: $pledgeEnabled)
                if pledgeEnabled {
                    Anchor.SettingsTimeRow(time: timeBinding($pledgeHour, $pledgeMinute))
                }
                Anchor.SettingsToggle(title: "Evening review", isOn: $reviewEnabled)
                if reviewEnabled {
                    Anchor.SettingsTimeRow(time: timeBinding($reviewHour, $reviewMinute))
                }
                Anchor.SettingsToggle(title: "Milestones", isOn: $milestonesEnabled)
                if !hideStreaks {
                    Anchor.SettingsToggle(title: "Show my longest run", isOn: $showLongest)
                }
                Anchor.SettingsToggle(title: "Hide streaks everywhere", isOn: $hideStreaks)
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Recovery")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sleepPage: some View {
        Form {
            Anchor.SettingsSection(
                title: "Sleep",
                footer: "These are off until you switch them on. Last night is a card on Now in the morning, until you write down last night or tap Not now. The Journal gets a small row for each night and a mark on the month. A check-in gets one more optional question, unless last night is already written down. The reminder never says on the lock screen what it is about."
            ) {
                Anchor.SettingsToggle(title: "Show Last night on Now", isOn: $sleepNowCard)
                Anchor.SettingsToggle(title: "Show sleep in the Journal", isOn: $sleepInJournal)
                Anchor.SettingsToggle(title: "Ask about sleep in check-ins", isOn: $sleepInCheckIn)
                Anchor.SettingsToggle(title: "Morning reminder", isOn: $sleepReminderOn)
                if sleepReminderOn {
                    Anchor.SettingsTimeRow(time: timeBinding($sleepReminderHour, $sleepReminderMinute))
                }
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Sleep")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var journalPage: some View {
        Form {
            Anchor.SettingsSection(
                title: "Journal",
                footer: "Off until you switch it on. Dictate is a microphone button on a Journal page that turns what you say into text, on this phone only. Nothing you say is sent anywhere. If your language is not ready on the phone, Dictate says so and does not start. The sound is not kept unless you also switch on Keep a voice note while dictating, which saves it on this phone as a voice note on the page and lets you choose afterwards whether to keep the words, the voice note or both. Label who is speaking adds Speaker 1 and Speaker 2 buttons while Dictate listens: you tap one when the speaker changes, and the words that follow go on a new line with that label. Label who is speaking does not tell voices apart; it only starts a new line when you say so. Find who is speaking, which is separate and also off to begin with, adds buttons to a voice note on a Journal page. One listens to that recording once, on this phone only, with a model inside Anchor, to tell the voices in it apart, and the other lets you replay it and tap who is speaking yourself. A voice is compared only with the other voices in that one recording, nothing about a voice is kept, nothing is sent anywhere, and the words are added to the page only when you tap Add to this page."
            ) {
                Anchor.SettingsToggle(title: "Dictate in the Journal", isOn: $dictationOn)
                if dictationOn {
                    Anchor.SettingsToggle(title: "Keep a voice note while dictating", isOn: $dictationKeepsNote)
                    Anchor.SettingsToggle(title: "Label who is speaking", isOn: $dictationLabels)
                }
                Anchor.SettingsToggle(title: "Find who is speaking", isOn: $findSpeakersOn)
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Journal")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var dataAndHelpPage: some View {
        Form {
            Anchor.SettingsSection(title: "Crisis numbers") {
                NavigationLink {
                    CrisisNumbersSettingsView()
                } label: {
                    Text("Crisis numbers").font(.system(.subheadline, design: .rounded))
                }
            }

            Anchor.SettingsSection(title: "Your data") {
                NavigationLink {
                    DataControlView()
                } label: {
                    Text("Your data").font(.system(.subheadline, design: .rounded))
                }
                NavigationLink {
                    SafetyCopyView()
                } label: {
                    Text("Safety copy").font(.system(.subheadline, design: .rounded))
                }
                NavigationLink {
                    SyncSettingsView()
                } label: {
                    Text("iCloud sync").font(.system(.subheadline, design: .rounded))
                }
                NavigationLink {
                    LockMyDataView()
                } label: {
                    Text("Lock my data").font(.system(.subheadline, design: .rounded))
                }
                NavigationLink {
                    EncryptionSettingsView()
                } label: {
                    Text("Encryption").font(.system(.subheadline, design: .rounded))
                }
            }

            Anchor.SettingsSection(title: "Help") {
                Button {
                    showTour = true
                } label: {
                    Text("Take the tour")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.primary)
                }
                NavigationLink {
                    AboutView()
                } label: {
                    Text("About Anchor").font(.system(.subheadline, design: .rounded))
                }
            }

            Anchor.SettingsSection(title: "More") {
                NavigationLink {
                    ShowcaseSettingsView()
                } label: {
                    Text("Showcase mode").font(.system(.subheadline, design: .rounded))
                }
                NavigationLink {
                    AIToolsSettingsView()
                } label: {
                    Text("AI tools").font(.system(.subheadline, design: .rounded))
                }
                #if DEBUG
                NavigationLink {
                    SpeakerTryItView()
                } label: {
                    Text("Who is speaking (test build)").font(.system(.subheadline, design: .rounded))
                }
                #endif
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Your data and help")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showTour) {
            OnboardingTourView()
        }
    }

    private func applyDailyCheckIn() {
        let scheduler = NotificationScheduler(context: modelContext)
        if dailyCheckInEnabled {
            scheduler.scheduleDailyCheckIn(hour: dailyCheckInHour, minute: dailyCheckInMinute)
        } else {
            scheduler.cancelDailyCheckIn()
        }
    }

    private func recoveryRemindersChanged(_ isOn: Bool) {
        if isOn { NotificationScheduler.askForPermissionIfNeeded() }
        RecoveryNotifications.refresh(using: modelContext)
    }

    /// The evening time, kept between 4 pm and 10:59 pm so it is always the evening of the day before.
    private var eveningBinding: Binding<Date> {
        Binding(
            get: {
                let time = AppointmentReminders.clampedEvening(hour: eveningHour, minute: eveningMinute)
                return Calendar.current.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: .now) ?? .now
            },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                let time = AppointmentReminders.clampedEvening(hour: parts.hour ?? eveningHour, minute: parts.minute ?? eveningMinute)
                eveningHour = time.hour
                eveningMinute = time.minute
            }
        )
    }

    private func timeBinding(_ hour: Binding<Int>, _ minute: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: hour.wrappedValue, minute: minute.wrappedValue, second: 0, of: .now) ?? .now
            },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                hour.wrappedValue = parts.hour ?? hour.wrappedValue
                minute.wrappedValue = parts.minute ?? minute.wrappedValue
            }
        )
    }
}

/// One person's hello reminder in Settings: the switch, then the time and the days once it is on.
private struct HelloReminderSettingsRow: View {
    @Bindable var contact: TrustedContact
    let all: [TrustedContact]
    @Environment(\.modelContext) private var modelContext

    private var timeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: contact.helloHour, minute: contact.helloMinute,
                                      second: 0, of: .now) ?? .now
            },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                contact.helloHour = parts.hour ?? contact.helloHour
                contact.helloMinute = parts.minute ?? contact.helloMinute
            }
        )
    }

    private var sharedNote: String? {
        let days = HelloReminders.sharedDays(for: contact.id, in: HelloReminders.entries(of: all))
        guard !days.isEmpty else { return nil }
        let names = days.map { Calendar.current.shortWeekdaySymbols[$0 - 1] }.joined(separator: ", ")
        return "Not on \(names): another person's hello is set for that day."
    }

    var body: some View {
        Group {
            Anchor.SettingsToggle(title: contact.name, isOn: $contact.helloEnabled)
            if contact.helloEnabled {
                Anchor.SettingsTimeRow(time: timeBinding)
                RoutineWeekdayRow(days: $contact.helloDays)
                if let summary = contact.helloSummary {
                    Text(summary).font(.footnote).foregroundStyle(.secondary)
                } else {
                    Text("No days picked yet.").font(.footnote).foregroundStyle(.secondary)
                }
                if let note = sharedNote {
                    Text(note).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .onChange(of: contact.helloEnabled) { _, isOn in
            if isOn {
                if contact.helloDays.isEmpty { contact.helloDays = [1] }
                NotificationScheduler.askForPermissionIfNeeded()
            }
            HelloReminders.refresh(using: modelContext)
        }
        .onChange(of: contact.helloHour) { _, _ in HelloReminders.refresh(using: modelContext) }
        .onChange(of: contact.helloMinute) { _, _ in HelloReminders.refresh(using: modelContext) }
        .onChange(of: contact.helloDays) { _, _ in HelloReminders.refresh(using: modelContext) }
    }
}

/// One person's support day reminder in Settings: the switch, then when it comes once it is on.
private struct SupportDayReminderSettingsRow: View {
    @Bindable var contact: TrustedContact
    let all: [TrustedContact]
    @Query private var entriesStored: [SupportCalendarEntry]
    /// Sorted after the items are opened, because a locked date cannot be sorted by the database (Patch 35g2).
    private var entries: [SupportCalendarEntry] { entriesStored.sortedByKey { $0.date } }
    @Environment(\.modelContext) private var modelContext

    private var skippedNote: String? {
        let days = HelloReminders.skippedSupportDays(for: contact.id, contacts: all, entries: entries)
        guard !days.isEmpty else { return nil }
        let names = days.map { $0.formatted(.dateTime.day().month(.abbreviated)) }.joined(separator: ", ")
        return "No reminder for \(names): another person's comes that day."
    }

    var body: some View {
        Group {
            Anchor.SettingsToggle(title: contact.name, isOn: $contact.supportDaysEnabled)
            if contact.supportDaysEnabled {
                Picker("When it comes", selection: $contact.supportDaysDayBefore) {
                    Text("The morning of").tag(false)
                    Text("The day before").tag(true)
                }
                .pickerStyle(.segmented)
                if let note = skippedNote {
                    Text(note).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .onChange(of: contact.supportDaysEnabled) { _, isOn in
            if isOn { NotificationScheduler.askForPermissionIfNeeded() }
            HelloReminders.refresh(using: modelContext)
        }
        .onChange(of: contact.supportDaysDayBefore) { _, _ in HelloReminders.refresh(using: modelContext) }
    }
}

/// One person's hard-time reminder in Settings: the switch, then the trigger windows it is for once it is on.
private struct CompanionSettingsRow: View {
    @Bindable var contact: TrustedContact
    @Query private var windowsStored: [TriggerWindow]
    /// Sorted after the items are opened, because a locked value cannot be sorted by the database (Patch 35g3).
    private var windows: [TriggerWindow] { windowsStored.sortedByKey { $0.startHour } }
    @Environment(\.modelContext) private var modelContext

    private var activeWindows: [TriggerWindow] { windows.filter { $0.isActive } }

    private func isOn(_ window: TriggerWindow) -> Binding<Bool> {
        Binding(
            get: { contact.companionWindowIDs.contains(window.id) },
            set: { on in
                var ids = contact.companionWindowIDs
                if on {
                    if !ids.contains(window.id) { ids.append(window.id) }
                } else {
                    ids.removeAll { $0 == window.id }
                }
                contact.companionWindowIDs = ids
            }
        )
    }

    var body: some View {
        Group {
            Anchor.SettingsToggle(title: contact.name, isOn: $contact.companionEnabled)
            if contact.companionEnabled {
                if activeWindows.isEmpty {
                    Text("No trigger windows are switched on. Add one in Plan, then pick it here.")
                        .font(.footnote).foregroundStyle(.secondary)
                } else {
                    ForEach(activeWindows) { window in
                        let label = window.label.trimmingCharacters(in: .whitespacesAndNewlines)
                        Anchor.SettingsToggle(title: label.isEmpty ? "Unnamed window" : label, isOn: isOn(window))
                    }
                }
            }
        }
        .onChange(of: contact.companionEnabled) { _, on in
            if on {
                if contact.companionWindowIDs.isEmpty { contact.companionWindowIDs = activeWindows.map { $0.id } }
                NotificationScheduler.askForPermissionIfNeeded()
            }
            HelloReminders.refresh(using: modelContext)
        }
        .onChange(of: contact.companionWindowIDs) { _, _ in HelloReminders.refresh(using: modelContext) }
    }
}

/// One person's after-session reminder in Settings: the switch, then when it comes once it is on.
private struct AfterSessionSettingsRow: View {
    @Bindable var contact: TrustedContact
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        Group {
            Anchor.SettingsToggle(title: contact.name, isOn: $contact.afterSessionEnabled)
            if contact.afterSessionEnabled {
                Picker("When it comes", selection: $contact.afterSessionNextMorning) {
                    Text("That evening").tag(false)
                    Text("The next morning").tag(true)
                }
                .pickerStyle(.segmented)
            }
        }
        .onChange(of: contact.afterSessionEnabled) { _, isOn in
            if isOn { NotificationScheduler.askForPermissionIfNeeded() }
            HelloReminders.refresh(using: modelContext)
        }
        .onChange(of: contact.afterSessionNextMorning) { _, _ in HelloReminders.refresh(using: modelContext) }
    }
}

/// Follow-ups are chosen when a message is written, so this only shows how many are waiting and
/// removes them all.
private struct FollowUpSettingsRow: View {
    @Query private var messagesStored: [ThreadMessage]
    /// Sorted after the items are opened, because a locked timestamp cannot be sorted by the database (Patch 35g2).
    private var messages: [ThreadMessage] { messagesStored.sortedByKey { $0.timestamp } }
    @Environment(\.modelContext) private var modelContext
    @State private var confirming = false

    private var waiting: [ThreadMessage] {
        messages.filter { message in
            guard let day = message.followUpAt, let at = HelloReminders.followUpTime(on: day) else { return false }
            return at > .now
        }
    }

    var body: some View {
        Group {
            if waiting.isEmpty {
                Text("None waiting.").foregroundStyle(.secondary)
            } else {
                Text(waiting.count == 1 ? "1 waiting." : "\(waiting.count) waiting.")
                Button("Remove all follow-ups", role: .destructive) { confirming = true }
            }
        }
        .confirmationDialog("Remove every follow-up?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Remove all", role: .destructive) {
                for message in waiting { message.followUpAt = nil }
                try? modelContext.save()
                HelloReminders.refresh(using: modelContext)
            }
            Button("Keep them", role: .cancel) {}
        }
    }
}

/// One routine's reminder in Settings: the switch, and the time once it is on.
/// The days are chosen in the routine itself.
private struct RoutineReminderSettingsRow: View {
    @Bindable var routine: Routine
    @Environment(\.modelContext) private var modelContext

    private var timeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: routine.reminderHour, minute: routine.reminderMinute,
                                      second: 0, of: .now) ?? .now
            },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                routine.reminderHour = parts.hour ?? routine.reminderHour
                routine.reminderMinute = parts.minute ?? routine.reminderMinute
            }
        )
    }

    var body: some View {
        Group {
            Anchor.SettingsToggle(title: routine.displayName, isOn: $routine.reminderEnabled)
            if routine.reminderEnabled {
                Anchor.SettingsTimeRow(time: timeBinding)
                if let summary = routine.reminderSummary {
                    Text(summary).font(.footnote).foregroundStyle(.secondary)
                } else {
                    Text("No days picked yet. Choose them in the routine.").font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .onChange(of: routine.reminderEnabled) { _, isOn in
            if isOn {
                if routine.reminderDays.isEmpty { routine.reminderDays = Array(1...7) }
                NotificationScheduler.askForPermissionIfNeeded()
            }
            RoutineReminders.refresh(using: modelContext)
        }
        .onChange(of: routine.reminderHour) { _, _ in RoutineReminders.refresh(using: modelContext) }
        .onChange(of: routine.reminderMinute) { _, _ in RoutineReminders.refresh(using: modelContext) }
    }
}

// MARK: - About

/// One entry in What's new.
struct AboutNote: Identifiable {
    let title: String
    let body: String
    var id: String { title }
}

/// What one version of the app added, changed and removed. A group with nothing in it is not shown.
struct AboutVersion: Identifiable {
    let version: String
    var added: [AboutNote] = []
    var changed: [AboutNote] = []
    var removed: [AboutNote] = []
    var id: String { version }
}

/// Anchor's version, written v<major>.<minor>.<patch><tag>. The numbers are written into the app by
/// scripts/version.sh when it is built (see docs/VERSIONING.md). The tag is worked out here, when the app runs,
/// because the same file can go to TestFlight and then be released on the App Store.
enum AppVersion {
    enum Channel {
        case appStore, testFlight, dev

        /// "" for the App Store, "-pre" for TestFlight, "-dev" for a run from Xcode.
        var tag: String {
            switch self {
            case .appStore: return ""
            case .testFlight: return "-pre"
            case .dev: return "-dev"
            }
        }
    }

    static var channel: Channel {
        #if DEBUG
        return .dev
        #else
        // TestFlight builds carry a "sandboxReceipt"; the App Store's is "receipt". Neither exists on a run from Xcode.
        guard let url = Bundle.main.appStoreReceiptURL, FileManager.default.fileExists(atPath: url.path) else { return .dev }
        return url.lastPathComponent == "sandboxReceipt" ? .testFlight : .appStore
        #endif
    }

    /// For example "1.4.0".
    static var number: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    /// For example "v1.4.0-pre".
    static var display: String { "v" + number + channel.tag }
}

/// The words on the About screen. The same copy is in
/// website/src/content/about.ts, and scripts/check-about-content.mjs fails if
/// the two stop matching, so the app and the website say the same thing.
/// Keep the string literals here in the same order as in that file.
enum AboutContent {
    static let websiteURL = "https://anchor.aspens.page"
    static let privacyURL = "https://anchor.aspens.page/privacy"
    static let sourceURL = "https://github.com/Kousei-Uchu/Anchor"
    static let supportEmail = "anchor@aspens.page"
    static let creatorSiteURL = "https://aspens.page"

    static let purpose = "Anchor is a private place for your safety plan, your people and your journal, for the hard days and the ordinary ones. It is an early build and parts of it will change."

    static let principles: [String] = [
        "No scores and no streak pressure. Anchor does not grade how you are doing.",
        "Local first. What you write stays on your phone, with no account, no ads and no tracking. iCloud sync is off until you switch it on.",
        "Nothing is shared unless you choose to share it. Messages and exports go only where you send them, and iCloud sync runs only if you switch it on.",
    ]

    static let licences = "Anchor is built with Apple's own frameworks and has no third-party fonts. Finding who is speaking uses the FluidAudio code (Apache License 2.0) from Fluid Inference, and speaker-separation models that Fluid Inference converted to Core ML from pyannote's speaker-diarization-community-1, with parts from WeSpeaker and BUT Speech@FIT, licensed under CC-BY-4.0 (creativecommons.org/licenses/by/4.0). The models are modified conversions. They run on your phone and nothing is sent anywhere."

    static let contactNote = "I can't reply in real time. If you are in danger right now, call your local emergency number or a crisis line."

    static let creatorName = "Aspen, they/them (Kousei-Uchu)"

    static let creatorIntro: [String] = [
        "I'm a Sydney based dev with a passionate hatred for commercialisation and the commodification of privacy. I love open source software, and I do what I can to provide support tools for mental health and for marginalised communities.",
        "I was sick of paying for several subscriptions across multiple apps and sending my mental health data to who knows where. So I made a support toolkit that feels warm, secure and yours, modelled on the tools I would actually use, and built in the most user controlled and private way I could.",
    ]

    static let creatorLine = "Anchor is a toolkit designed for you, not for my wallet."

    static let creatorValues = "Private, Free, and Yours. Entirely, Honestly, and Eternally."

    static let creatorStory: [AboutNote] = [
        AboutNote(title: "Who it is for", body: "Anchor is for privacy-minded people who want a toolkit to help them along their mental health journey without becoming the product themselves. It is also for care providers who want to recommend a tool they can trust, if they choose to. And it is for the average person too, because you don't need a diagnosis to look after yourself."),
        AboutNote(title: "Where it came from", body: "I built it for myself, around tools I already use or want to use. After I showed it to my family and my care providers, they encouraged me to keep working on it and to put it out into the world."),
        AboutNote(title: "Why there are no accounts", body: "I refused to build accounts. As soon as you have to enter an email, your data is being collected and you can no longer trust that it is private."),
        AboutNote(title: "A toolkit, not a therapist", body: "You can buy an IKEA flatpack, but it gets hard to put together well without consulting the manual. Anchor is a collection of tools that are useful on their own, and it does not replace a professional. If you are really having a hard time, or it is an emergency, please get some outside help."),
        AboutNote(title: "About the AI", body: "A hand was given by an LLM while I built this, and it did not replace the human in the room. It is not vibe-coded slop. It is a passion project built alongside real-world commitments and, ironically, mental health struggles, where some help was needed. As of release I am the solo dev. I am being open about using AI in making this app, and I ask that you please don't shrink my effort, passion and care down to vibe-coded slop-scripts pumped out by a plagiarism machine on a Sunday afternoon over a cup of coffee."),
        AboutNote(title: "Thank you", body: "Thank you to my psychologist, who advised on the details of this app. I am not naming them, out of respect for their privacy and their own interest."),
    ]

    static let creatorContact = "Feedback, bug reports and ideas are welcome, by email at anchor@aspens.page or on GitHub. Questions about the licence go to licensing@aspens.page."

    /// Newest version first. The first one is open in What's new and the others are folded.
    /// To add a version, put it at the top with what it added, changed and removed.
    static let versions: [AboutVersion] = [
        AboutVersion(version: "1.0", added: [
            AboutNote(title: "Sleep journal", body: "An optional sleep journal under Plan, with Apple Health if you want it. Nothing is scored."),
            AboutNote(title: "Export for someone", body: "Choose who it is for and what goes in, then make a PDF or a web page to share."),
            AboutNote(title: "Look at what's stored", body: "See everything Anchor holds, behind Face ID or your passcode, in plain language."),
            AboutNote(title: "Tasks and routines", body: "Tasks with steps, a focus timer, Plan my day, quick lists, routines and checklists."),
            AboutNote(title: "People and providers", body: "A page for each person in Thread, and more than one provider in Bridge."),
            AboutNote(title: "Sections of your own", body: "The safety plan and the Boundaries list are sections you rename, reorder and hide."),
            AboutNote(title: "A new Journal page", body: "The page works like Apple's Journal, with bookmarks and a month and year view."),
            AboutNote(title: "Feedback loops", body: "Draw a loop or a free map from a template, and share it as a picture or a PDF."),
            AboutNote(title: "Sleep calendar", body: "A month calendar of your sleep that you scroll back through. Each day shows the night and any nap, and tapping a day shows all of it."),
            AboutNote(title: "Naps and earlier days", body: "Log a nap, more than one sleep in a day, or sleep for an earlier day. Naps stay out of the usual range."),
            AboutNote(title: "Sleep stages", body: "With a watch that records them, core, deep, REM and awake time can show on each sleep. They are read when needed and never saved in Anchor."),
            AboutNote(title: "More in the safety plan", body: "Subheadings, a line under each heading, and lists with a note on each item. You choose the fields for each entry."),
            AboutNote(title: "Links in the safety plan", body: "A section can point at your people, grounding tools or goals, or open a website or phone number. The names are always the current ones."),
            AboutNote(title: "Share the safety plan", body: "Send only the safety plan, as text or a PDF, after you have read it as it will go."),
            AboutNote(title: "Switch parts off", body: "Switch whole tabs and tiles off under Settings, Features. You can lock that page with a password of its own and a recovery code."),
            AboutNote(title: "Your own crisis numbers", body: "Add numbers of your own to the crisis card, and switch on lines for LGBTQIA+ and Indigenous people in your region. Find a helpline is always there."),
            AboutNote(title: "Short or long term goals", body: "Mark a goal as short term or long term, only to help you sort."),
            AboutNote(title: "Delete from what's stored", body: "Delete one entry, or several, from the screen that shows what Anchor holds."),
            AboutNote(title: "Hidden in the app switcher", body: "Anchor shows a plain screen in the app switcher, and the lock now covers any page you had open. You can switch this off."),
            AboutNote(title: "The exact version", body: "About shows the version, the build and the commit it came from, and a support email starts with them."),
        ], changed: [
            AboutNote(title: "Apple Health nights", body: "Nights from Apple Health are now read each time and never saved in Anchor, so they never reach iCloud."),
            AboutNote(title: "Saving sleep to Health", body: "Only another source's time asleep stops a night from being saved, and the screen says why when a night is left alone or Health refuses."),
            AboutNote(title: "Relapse days", body: "A relapse day on the calendar no longer has an x."),
            AboutNote(title: "Streaks and milestones", body: "Streaks can be switched off everywhere in Recovery. Milestones show only when their switch is on."),
        ]),
    ]

    /// For example "v1.4.0-pre (build 140, a1b2c3d)". Falls back to the version alone.
    static var versionLine: String {
        let info = Bundle.main.infoDictionary
        let build = info?["CFBundleVersion"] as? String ?? ""
        let commit = info?["AnchorGitCommit"] as? String ?? ""
        if AppVersion.number.isEmpty { return "Version not available" }
        var details: [String] = []
        if !build.isEmpty { details.append("build \(build)") }
        if !commit.isEmpty, commit != "none" { details.append(commit) }
        return details.isEmpty ? AppVersion.display : "\(AppVersion.display) (\(details.joined(separator: ", ")))"
    }

    /// The device model as the system names it, such as iPhone15,2.
    static var deviceModel: String {
        var system = utsname()
        uname(&system)
        return Mirror(reflecting: system.machine).children.reduce("") { text, element in
            guard let value = element.value as? Int8, value != 0 else { return text }
            return text + String(UnicodeScalar(UInt8(truncatingIfNeeded: value)))
        }
    }

    /// A mail link that starts with the app version, the iOS version and the
    /// device model, and nothing else about the person.
    static var supportMailURL: URL? {
        let body = "\n\n\nAnchor \(versionLine.replacingOccurrences(of: "Version ", with: ""))\n"
            + "iOS \(UIDevice.current.systemVersion)\n"
            + "\(deviceModel)\n"
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = supportEmail
        parts.queryItems = [
            URLQueryItem(name: "subject", value: "Anchor support"),
            URLQueryItem(name: "body", value: body),
        ]
        return parts.url
    }
}

struct AboutView: View {
    @State private var copiedEmail = false
    @State private var creatorStoryOpen = false

    var body: some View {
        Form {
            Anchor.SettingsSection(title: nil) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Anchor").font(.system(.title2, design: .rounded).weight(.semibold))
                    Text(AboutContent.versionLine).font(.footnote).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }

            Anchor.SettingsSection(title: "About Anchor") {
                Text(AboutContent.purpose).font(.system(.subheadline, design: .rounded))
                ForEach(AboutContent.principles, id: \.self) { line in
                    Text(line).font(.system(.subheadline, design: .rounded))
                }
            }

            Anchor.SettingsSection(title: "About the creator") {
                HStack(spacing: 14) {
                    MascotCharacterView(mood: .neutral)
                        .frame(width: 56, height: 56)
                        .accessibilityHidden(true)
                    Text(AboutContent.creatorName)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                }
                .padding(.vertical, 4)
                ForEach(AboutContent.creatorIntro, id: \.self) { paragraph in
                    Text(paragraph).font(.system(.subheadline, design: .rounded))
                }
                Text(AboutContent.creatorLine)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                Text(AboutContent.creatorValues)
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
                DisclosureGroup(isExpanded: $creatorStoryOpen) {
                    ForEach(AboutContent.creatorStory) { note in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(note.title).font(.system(.subheadline, design: .rounded).weight(.medium))
                            Text(note.body).font(.footnote).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        .accessibilityElement(children: .combine)
                    }
                } label: {
                    Text("The longer story")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                }
                Text(AboutContent.creatorContact).font(.footnote).foregroundStyle(.secondary)
            }

            Anchor.SettingsSection(title: "Get in touch", footer: AboutContent.contactNote) {
                if let url = AboutContent.supportMailURL {
                    Link(destination: url) {
                        aboutRowLabel("Email support", systemImage: "envelope")
                    }
                }
                Button {
                    UIPasteboard.general.string = AboutContent.supportEmail
                    copiedEmail = true
                } label: {
                    aboutRowLabel(copiedEmail ? "Copied" : "Copy \(AboutContent.supportEmail)", systemImage: "doc.on.doc")
                }
                .foregroundStyle(.primary)
            }

            Anchor.SettingsSection(title: "Links") {
                aboutLink("Website", AboutContent.websiteURL)
                aboutLink("Privacy policy", AboutContent.privacyURL)
                aboutLink("Source code on GitHub", AboutContent.sourceURL)
                aboutLink("My website", AboutContent.creatorSiteURL)
            }

            Anchor.SettingsSection(title: "Licences") {
                Text(AboutContent.licences).font(.system(.subheadline, design: .rounded))
            }

            Anchor.SettingsSection(title: nil) {
                NavigationLink {
                    WhatsNewView()
                } label: {
                    Text("What's new").font(.system(.subheadline, design: .rounded))
                }
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
        .guideButton("settings.about")
    }

    @ViewBuilder
    private func aboutLink(_ title: String, _ address: String) -> some View {
        if let url = URL(string: address) {
            Link(destination: url) {
                aboutRowLabel(title, systemImage: "arrow.up.right")
            }
        }
    }

    private func aboutRowLabel(_ title: String, systemImage: String) -> some View {
        HStack {
            Text(title).font(.system(.subheadline, design: .rounded))
            Spacer(minLength: 12)
            Image(systemName: systemImage)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
    }
}

struct WhatsNewView: View {
    /// The newest version starts open, the rest folded.
    @State private var open: Set<String> = Set(AboutContent.versions.prefix(1).map(\.id))

    var body: some View {
        Form {
            ForEach(AboutContent.versions) { version in
                Anchor.SettingsSection(title: nil) {
                    DisclosureGroup(isExpanded: expanded(version.id)) {
                        group("Added", version.added)
                        group("Changed", version.changed)
                        group("Removed", version.removed)
                    } label: {
                        Text("Version \(version.version)")
                            .font(.system(.subheadline, design: .rounded).weight(.medium))
                    }
                }
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("What's new")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func expanded(_ id: String) -> Binding<Bool> {
        Binding(
            get: { open.contains(id) },
            set: { isOpen in
                if isOpen { open.insert(id) } else { open.remove(id) }
            }
        )
    }

    @ViewBuilder
    private func group(_ title: String, _ notes: [AboutNote]) -> some View {
        if !notes.isEmpty {
            Text(title)
                .font(.system(.footnote, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            ForEach(notes) { item in
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title).font(.system(.subheadline, design: .rounded).weight(.medium))
                    Text(item.body).font(.footnote).foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - Encryption: the data key and the recovery key
//
// Patch 34. Reached from Settings. Lock my data (Patch 35b3) uses this key to lock the stored text;
// since Patch 35e the screen is in every build.

private struct ShownRecoveryKey: Identifiable {
    let id = UUID()
    let text: String
}

private enum KeyEntryKind: Identifiable {
    case check
    case restore

    var id: Self { self }
}

func keyMessage(for error: Error) -> String {
    switch (error as? DataKeyError) ?? .storage {
    case .notARecoveryKey: return "That is not a whole recovery key. Check it against what you wrote down."
    case .wrongRecoveryKey: return "That recovery key does not match."
    case .damagedFile: return "The recovery file is damaged."
    case .noRecoveryFile: return "The recovery file is not on this device."
    case .otherKey: return "The recovery file was made for a different key."
    case .noKey: return "There is no key on this device."
    case .alreadySetUp: return "A key is already here."
    case .storage: return "That could not be saved. Try again."
    }
}

struct EncryptionSettingsView: View {
    @StateObject private var keys = DataKeyManager.shared
    @State private var shownKey: ShownRecoveryKey?
    @State private var entryKind: KeyEntryKind?
    @State private var resultLine: String?
    @State private var confirmRemove = false

    private var statusText: String {
        switch keys.status {
        case .notSetUp: return "Not made yet"
        case .ready: return "On this device"
        case .needsRecovery: return "Not on this device"
        case .unavailable: return "Cannot be read right now"
        }
    }

    var body: some View {
        Form {
            Anchor.SettingsSection(
                title: "Data key",
                footer: LockMyData.isOn
                    ? "Your stored text is locked with this key. Without this key or the recovery key, it cannot be opened."
                    : "Stored text is not locked with this key yet. Lock my data does that."
            ) {
                keyRow("Data key", statusText)
                if keys.status == .notSetUp {
                    Button {
                        makeKey()
                    } label: {
                        rowText("Make a key and a recovery key")
                    }
                }
                if keys.status == .needsRecovery {
                    Button {
                        entryKind = .restore
                    } label: {
                        rowText("Restore with your recovery key")
                    }
                }
            }

            if keys.status == .ready || keys.hasRecoveryFile {
                Anchor.SettingsSection(title: "Recovery key") {
                    keyRow("Recovery file", keys.hasRecoveryFile ? "Kept with your data" : "Missing")
                    if keys.hasRecoveryFile {
                        Button {
                            entryKind = .check
                        } label: {
                            rowText("Check my recovery key")
                        }
                    }
                    if keys.status == .ready {
                        Button {
                            makeNewRecoveryKey()
                        } label: {
                            rowText("Make a new recovery key")
                        }
                    }
                }
            }

            if let resultLine {
                Anchor.SettingsSection(title: nil) {
                    Text(resultLine).font(.system(.subheadline, design: .rounded))
                }
            }

            #if DEBUG
            if !LockMyData.isOn {
                Anchor.SettingsSection(title: "Test build only") {
                    Button(role: .destructive) {
                        confirmRemove = true
                    } label: {
                        rowText("Remove the key and the recovery file")
                    }
                }
            }
            #endif
        }
        .anchorSettingsStyle()
        .navigationTitle("Encryption")
        .navigationBarTitleDisplayMode(.inline)
        .guideButton("settings.encryption")
        .onAppear {
            keys.refresh()
            #if DEBUG
            DataKeySelfTest.run()
            #endif
        }
        .sheet(item: $shownKey) { shown in
            RecoveryKeyShownSheet(text: shown.text)
        }
        .sheet(item: $entryKind) { kind in
            switch kind {
            case .check:
                RecoveryKeyEntrySheet(title: "Check recovery key", buttonTitle: "Check") { typed in
                    do {
                        try keys.checkRecoveryKey(typed)
                        resultLine = "That recovery key opens your recovery file."
                        return nil
                    } catch {
                        return keyMessage(for: error)
                    }
                }
            case .restore:
                RecoveryKeyEntrySheet(title: "Restore the key", buttonTitle: "Restore") { typed in
                    do {
                        try keys.restore(with: typed)
                        resultLine = "The key is back on this device."
                        return nil
                    } catch {
                        return keyMessage(for: error)
                    }
                }
            }
        }
        .confirmationDialog("Remove the key and the recovery file?", isPresented: $confirmRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                #if DEBUG
                keys.removeEverything()
                resultLine = nil
                #endif
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func keyRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.system(.subheadline, design: .rounded))
            Spacer(minLength: 12)
            Text(value)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    private func rowText(_ title: String) -> some View {
        Text(title).font(.system(.subheadline, design: .rounded))
    }

    @MainActor
    private func makeKey() {
        resultLine = nil
        do {
            let text = try keys.setUp()
            shownKey = ShownRecoveryKey(text: text)
        } catch {
            resultLine = keyMessage(for: error)
        }
    }

    @MainActor
    private func makeNewRecoveryKey() {
        resultLine = nil
        Task {
            let present = await AppLock.shared.confirmPresence(reason: "Make a new recovery key for Anchor.")
            guard present else { return }
            do {
                let text = try keys.makeNewRecoveryKey()
                shownKey = ShownRecoveryKey(text: text)
            } catch {
                resultLine = keyMessage(for: error)
            }
        }
    }
}

/// The recovery key, once. It cannot be closed until the last four characters are typed
/// back, so a key is not lost to a stray swipe.
private struct RecoveryKeyShownSheet: View {
    let text: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var typed = ""
    @State private var copied = false
    @State private var showQR = false

    private var lastGroup: String { String(text.suffix(4)) }

    private var isConfirmed: Bool {
        RecoveryKeyText.canonical(typed) == RecoveryKeyText.canonical(lastGroup)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("This is the only time your recovery key is shown. Write it down, or keep it somewhere safe that is not on this phone.")
                        .font(.system(.subheadline, design: .rounded))

                    Text(text)
                        .font(.system(.title3, design: .monospaced).weight(.medium))
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.secondary.opacity(0.12))
                        )

                    HStack(spacing: 12) {
                        Button {
                            UIPasteboard.general.setItems(
                                [["public.utf8-plain-text": text]],
                                options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)]
                            )
                            copied = true
                        } label: {
                            Label(copied ? "Copied for 2 minutes" : "Copy", systemImage: "doc.on.doc")
                        }
                        ShareLink(item: text) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                    }
                    .buttonStyle(.bordered)

                    qrSection

                    VStack(alignment: .leading, spacing: 6) {
                        Text("To check you have it, type the last four characters.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        TextField("Last four characters", text: $typed)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                    }
                }
                .padding(20)
            }
            .navigationTitle("Your recovery key")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .disabled(!isConfirmed)
                }
            }
        }
        .interactiveDismissDisabled()
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { showQR = false }
        }
    }

    /// The key as a QR code for a second device (Patch SY3). Off until asked for, hidden again when Anchor leaves the
    /// screen, made in memory and never saved. Typing the key stays the way that always works.
    @ViewBuilder
    private var qrSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                showQR.toggle()
            } label: {
                Label(showQR ? "Hide the QR code" : "Show a QR code for another device", systemImage: "qrcode")
            }
            .buttonStyle(.bordered)

            if showQR {
                if let image = RecoveryKeyQR.image(for: text) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 260)
                        .padding(14)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("A QR code holding your recovery key. Use Scan a QR code on your other device.")
                }
                Text("On your other device, open Settings, iCloud sync, Type my recovery key, then Scan a QR code. Anyone who can see this code can use your recovery key, so show it only where no one else can see your screen. It is not saved anywhere and goes away when you close this.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Asks for a recovery key. The action returns text to show when it fails, or nil when it
/// worked and the sheet can close.
struct RecoveryKeyEntrySheet: View {
    let title: String
    let buttonTitle: String
    let action: (String) -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var typed = ""
    @State private var errorText: String?
    @State private var scanNote: String?
    @State private var showScanner = false

    /// Written out because a view with private state has a memberwise init that other files cannot reach.
    init(title: String, buttonTitle: String, action: @escaping (String) -> String?) {
        self.title = title
        self.buttonTitle = buttonTitle
        self.action = action
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Recovery key", text: $typed, axis: .vertical)
                        .font(.system(.body, design: .monospaced))
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    if let errorText {
                        Text(errorText).font(.footnote).foregroundStyle(.red)
                    }
                    if let scanNote {
                        Text(scanNote).font(.footnote).foregroundStyle(.secondary)
                    }
                    if RecoveryKeyQR.cameraAvailable {
                        Button {
                            showScanner = true
                        } label: {
                            Label("Scan a QR code", systemImage: "qrcode.viewfinder")
                                .font(.system(.subheadline, design: .rounded))
                        }
                    }
                }
                Section {
                    Button(buttonTitle) {
                        if let failure = action(typed) {
                            errorText = failure
                        } else {
                            dismiss()
                        }
                    }
                    .disabled(typed.isEmpty)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showScanner) {
                RecoveryKeyScanSheet { key in
                    typed = key
                    errorText = nil
                    scanNote = "Scanned. Check that it reads as you expect, then tap \(buttonTitle)."
                }
            }
        }
    }
}

/// AI tools in Settings (Patch AI0, AI1): the one switch for every AI feature, off to begin with, and, once it
/// is on, where it runs and the list of tools that no longer ask first. The row shows in every build from the
/// first tool (AI2, Make shorter in the Journal); the rules it carries are in docs/OPTIONAL_FEATURES.md.
struct AIToolsSettingsView: View {
    @State private var isOn = AIGate.isChosen
    @State private var status: AIProviderStatus?
    @State private var skips: [AIConsentStore.Pair] = []
    @State private var chosen = AIProviders.chosen
    @State private var address = OllamaSettings.address
    @State private var model = OllamaSettings.model
    @State private var confirmedAway = OllamaSettings.confirmedAway
    @State private var otherAddress = OtherSettings.address
    @State private var otherModel = OtherSettings.model
    @State private var otherKey = ""
    @State private var otherHasKey = false
    @State private var showingAwayConfirm = false
    @State private var foundModels: [String] = []
    @State private var looking = false
    @State private var lookMessage = ""

    var body: some View {
        Form {
            Anchor.SettingsSection(
                title: "AI tools",
                footer: DemoMode.isOn
                    ? "Off while showcase mode is on."
                    : "Off to begin with. While it is off, nothing in Anchor uses AI and nothing is sent anywhere. The few buttons that need it stay on screen, greyed out."
            ) {
                Toggle(isOn: Binding(
                    get: { isOn },
                    set: { newValue in
                        isOn = newValue
                        AIGate.setChosen(newValue)
                        refresh()
                    }
                )) {
                    Text("Use AI tools")
                        .font(.system(.subheadline, design: .rounded))
                }
                .disabled(DemoMode.isOn)
            }

            if let status {
                Anchor.SettingsSection(
                    title: "Where it runs",
                    footer: runsFooter
                ) {
                    Picker("Where it runs", selection: Binding(
                        get: { chosen },
                        set: { newValue in
                            chosen = newValue
                            AIProviders.setChosen(newValue)
                            loadOtherKey()
                            refresh()
                        }
                    )) {
                        Text(AIProviderKind.apple.placeName).tag(AIProviderKind.apple)
                        Text(AIProviderKind.ollama.placeName).tag(AIProviderKind.ollama)
                        Text(AIProviderKind.other.placeName).tag(AIProviderKind.other)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(chosen.placeName)
                                .font(.system(.subheadline, design: .rounded))
                            Text(chosen.name)
                                .font(.system(.footnote, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(status.plainText)
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                    }
                    if status != .ready {
                        Button {
                            refresh()
                        } label: {
                            Text("Check again").font(.system(.subheadline, design: .rounded))
                        }
                    }
                }

                if chosen == .ollama {
                    ollamaSection
                }

                if chosen == .other {
                    otherSection
                }

                Anchor.SettingsSection(
                    title: "Asking",
                    footer: skips.isEmpty
                        ? "Don't ask again is a switch on that screen. Any you turn on are listed here, where you can turn them off."
                        : nil
                ) {
                    if skips.isEmpty {
                        Text("Anchor shows you exactly what is sent and asks before every use.")
                            .font(.system(.subheadline, design: .rounded))
                    } else {
                        ForEach(skips, id: \.self) { pair in
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pair.feature.title)
                                        .font(.system(.subheadline, design: .rounded))
                                    Text("Not asking again, " + pair.provider.name)
                                        .font(.system(.footnote, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    AIConsentStore.standard.setSkipsAsking(false, pair.feature, pair.provider)
                                    refresh()
                                } label: {
                                    Text("Ask again").font(.system(.subheadline, design: .rounded))
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }

                #if DEBUG
                AITryItSection()
                #endif
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("AI tools")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HelpNoteToolbarButton(icon: "slider.horizontal.3", title: "About AI tools", paragraphs: AIToolsHelp.paragraphs)
            }
        }
        .alert("Use an address away from home?", isPresented: $showingAwayConfirm) {
            Button("Use this address") {
                if let found = typedEndpoint {
                    OllamaSettings.confirm(found)
                    confirmedAway = OllamaSettings.confirmedAway
                    refresh()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(typedEndpoint?.reach.confirmText ?? "")
        }
        .onAppear {
            loadOtherKey()
            refresh()
        }
    }

    private var runsFooter: String {
        switch chosen {
        case .apple: return "The model runs on this phone. The text you pick does not leave it."
        case .ollama: return "The model runs on your own computer with Ollama. The text you pick goes to the address you give and nowhere else."
        case .other: return "The text you pick goes over the internet to the address you give, with your key, and nowhere else."
        }
    }

    /// The key is read from the Keychain only while AI tools are on and Other is the chosen place, to fill the field.
    private func loadOtherKey() {
        guard AIGate.isEnabled, chosen == .other, otherKey.isEmpty else { return }
        otherKey = OtherSettings.key
        otherHasKey = !otherKey.isEmpty
    }

    private var typedEndpoint: OllamaEndpoint? {
        if case .success(let found) = OllamaEndpoint.parse(address) { return found }
        return nil
    }

    /// The address and model for Ollama on the person's own computer (Patch AI5). Typing here connects to nothing.
    /// Look for models is the only thing on this screen that does, and it sends none of the person's words.
    private var ollamaSection: some View {
        let typedProblem: OllamaAddressProblem? = {
            if case .failure(let problem) = OllamaEndpoint.parse(address) { return problem }
            return nil
        }()
        return Anchor.SettingsSection(
            title: "Your computer",
            footer: "Use your computer's address and the name of a model Ollama has. Away from home, a Tailscale number or an https address works once you confirm it. The first time Anchor connects at home, the phone asks whether Anchor may find devices on your local network."
        ) {
            TextField("Address, such as 192.168.1.20", text: $address)
                .font(.system(.body, design: .rounded))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .onChange(of: address) { _, newValue in
                    OllamaSettings.address = newValue
                    OllamaSettings.keepConfirmation(onlyFor: newValue)
                    confirmedAway = OllamaSettings.confirmedAway
                    foundModels = []
                    lookMessage = ""
                    refresh()
                }
            if let typedProblem, typedProblem != .empty {
                Text(typedProblem.plainText)
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            if let away = typedEndpoint, away.isAway {
                Text(away.reach.settingsLine)
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
                if confirmedAway == away.confirmationKey {
                    Text("You confirmed this address.")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    Button {
                        showingAwayConfirm = true
                    } label: {
                        Text("Use this address").font(.system(.subheadline, design: .rounded))
                    }
                }
            }
            TextField("Model, such as llama3.2", text: $model)
                .font(.system(.body, design: .rounded))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: model) { _, newValue in
                    OllamaSettings.model = newValue
                    refresh()
                }
            Button {
                lookForModels()
            } label: {
                Text("Look for models").font(.system(.subheadline, design: .rounded))
            }
            .disabled(looking || typedProblem != nil || !addressIsUsable)
            if looking {
                ProgressView()
            }
            ForEach(foundModels, id: \.self) { name in
                Button {
                    model = name
                } label: {
                    HStack {
                        Text(name).font(.system(.subheadline, design: .rounded))
                        Spacer()
                        if name == model.trimmingCharacters(in: .whitespacesAndNewlines) {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
            if !lookMessage.isEmpty {
                Text(lookMessage)
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// A service the person chose themselves, in the common chat completions format (Patch AI6). It is empty to begin
    /// with, and typing here connects to nothing.
    private var otherSection: some View {
        let typedProblem: OtherAddressProblem? = {
            if case .failure(let problem) = OtherEndpoint.parse(otherAddress) { return problem }
            return nil
        }()
        return Anchor.SettingsSection(
            title: "Other provider",
            footer: "For a service that takes requests in the chat completions format. Anchor does not choose or suggest one, and cannot see how the one you pick keeps your text. The address must be https. The key is kept in this phone's Keychain, is not in a backup, and goes only to this address."
        ) {
            TextField("Address, starting with https://", text: $otherAddress)
                .font(.system(.body, design: .rounded))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .onChange(of: otherAddress) { _, newValue in
                    OtherSettings.address = newValue
                    refresh()
                }
            if let typedProblem, typedProblem != .empty {
                Text(typedProblem.plainText)
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            SecureField("Key", text: $otherKey)
                .font(.system(.body, design: .rounded))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: otherKey) { _, newValue in
                    OtherSettings.setKey(newValue)
                    otherHasKey = !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    refresh()
                }
            TextField("Model name", text: $otherModel)
                .font(.system(.body, design: .rounded))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: otherModel) { _, newValue in
                    OtherSettings.model = newValue
                    refresh()
                }
            if otherHasKey {
                Button(role: .destructive) {
                    OtherSettings.removeKey()
                    otherKey = ""
                    otherHasKey = false
                    refresh()
                } label: {
                    Text("Remove key").font(.system(.subheadline, design: .rounded))
                }
            }
        }
    }

    /// True for an address on the home network and for an away address the person has confirmed.
    private var addressIsUsable: Bool {
        guard let found = typedEndpoint else { return false }
        return OllamaSettings.isConfirmed(found)
    }

    /// Asks the computer which models it has, only when the person taps the button and only while AI tools are on.
    private func lookForModels() {
        guard AIGate.isEnabled, case .success(let endpoint) = OllamaEndpoint.parse(address), OllamaSettings.isConfirmed(endpoint) else { return }
        looking = true
        foundModels = []
        lookMessage = ""
        Task {
            do {
                let names = try await OllamaClient.models(at: endpoint)
                foundModels = names
                lookMessage = names.isEmpty ? "Ollama answered, but it has no models yet." : ""
            } catch let error as AIError {
                lookMessage = error.plainText
            } catch {
                lookMessage = AIError.cannotReach.plainText
            }
            looking = false
        }
    }

    /// Looks at the provider and the list only while AI tools are on, so nothing is asked of the model otherwise.
    private func refresh() {
        isOn = AIGate.isChosen
        chosen = AIProviders.chosen
        if AIGate.isEnabled {
            status = AIProviders.make(chosen).status()
            skips = AIConsentStore.standard.all
        } else {
            status = nil
            skips = []
            foundModels = []
            lookMessage = ""
        }
    }
}

#if DEBUG
/// A way to try the consent sheet and the on-device model before any real tool exists (Patch AI1, test builds
/// only). It runs Make shorter on the text in the box, shows the answer and keeps nothing. It is not offered in
/// a review run, because AI tools are switched off there.
private struct AITryItSection: View {
    @StateObject private var ask = AIAsk()
    @State private var sample = "On Tuesday I went to the clinic and waited for forty minutes before Dr Lee could see me. I told her the nights have been harder since the last appointment, and that I keep waking at three. She said we could look at the evening routine again and asked me to bring my notes next time."
    @State private var answer = ""
    @State private var message = ""

    var body: some View {
        Anchor.SettingsSection(
            title: "Try it (test build)",
            footer: "Runs Make shorter on the text above so you can see the sheet and the answer. Nothing is saved."
        ) {
            TextEditor(text: $sample)
                .font(.system(.body, design: .rounded))
                .frame(minHeight: 120)
            Button {
                Task { await run() }
            } label: {
                Text("Make shorter").font(.system(.subheadline, design: .rounded))
            }
            .disabled(ask.isWorking || sample.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .aiAsk(ask)
            if ask.isWorking && ask.pending == nil {
                ProgressView()
            }
            if !answer.isEmpty {
                Text(answer)
                    .font(.system(.subheadline, design: .rounded))
                    .textSelection(.enabled)
                Button {
                    answer = ""
                } label: {
                    Text("Clear").font(.system(.subheadline, design: .rounded))
                }
            }
            if !message.isEmpty {
                Text(message)
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func run() async {
        answer = ""
        message = ""
        do {
            answer = try await ask.run(.makeShorter, on: sample)
        } catch let error as AIError {
            message = error.plainText
        } catch {
            message = AIError.failed.plainText
        }
    }
}
#endif

/// Showcase mode in Settings (Patch 40b). Turning it on swaps the app to made-up content and makes the
/// window again, which closes this screen. While it is on, the same screen only offers to turn it off,
/// with the showcase passcode if one is set or with the phone's own Face ID or passcode, which always
/// works. What it does is explained in the help sheet and in docs/SHOWCASE.md.
struct ShowcaseSettingsView: View {
    @ObservedObject private var holder = ContainerHolder.shared
    @State private var confirmOn = false
    @State private var showExit = false
    @State private var showSetPasscode = false
    @State private var passcodeIsSet = ShowcasePasscode.isSet
    @State private var message: String?

    var body: some View {
        Form {
            if ShowcaseMode.isOn {
                Anchor.SettingsSection(title: "Showcase mode") {
                    Text("On. You are looking at made-up content.")
                        .font(.system(.subheadline, design: .rounded))
                    Button {
                        showExit = true
                    } label: {
                        Text("Turn off showcase mode")
                            .font(.system(.subheadline, design: .rounded))
                    }
                }
            } else {
                Anchor.SettingsSection(
                    title: "Showcase mode",
                    footer: "Shows made-up content in place of yours, so you can show someone the app."
                ) {
                    Text("Off.")
                        .font(.system(.subheadline, design: .rounded))
                    Button {
                        if ShowcaseMode.canTurnOn {
                            confirmOn = true
                        } else {
                            message = "This phone has no passcode or Face ID, so there would be no way back out. Set one first."
                        }
                    } label: {
                        Text("Turn on showcase mode")
                            .font(.system(.subheadline, design: .rounded))
                    }
                }
                Anchor.SettingsSection(
                    title: "Showcase passcode",
                    footer: "A passcode only for showing the app. Your phone's Face ID or passcode turns showcase mode off as well."
                ) {
                    if passcodeIsSet {
                        Text("Set")
                            .font(.system(.subheadline, design: .rounded))
                        Button {
                            changePasscode()
                        } label: {
                            Text("Change passcode")
                                .font(.system(.subheadline, design: .rounded))
                        }
                        Button(role: .destructive) {
                            removePasscode()
                        } label: {
                            Text("Remove passcode")
                                .font(.system(.subheadline, design: .rounded))
                        }
                    } else {
                        Text("Not set")
                            .font(.system(.subheadline, design: .rounded))
                        Button {
                            showSetPasscode = true
                        } label: {
                            Text("Set a passcode")
                                .font(.system(.subheadline, design: .rounded))
                        }
                    }
                }
            }
            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Showcase mode")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HelpNoteToolbarButton(icon: "rectangle.on.rectangle", title: "About showcase mode", paragraphs: ShowcaseHelp.paragraphs)
            }
        }
        .confirmationDialog("Turn on showcase mode?", isPresented: $confirmOn, titleVisibility: .visible) {
            Button("Turn on") {
                if !holder.enterShowcase() {
                    message = "Showcase mode could not start, so nothing was changed."
                }
            }
            if !passcodeIsSet {
                Button("Set a passcode first") { showSetPasscode = true }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(passcodeIsSet
                 ? "Anchor will show made-up content until you turn this off with your showcase passcode or your phone's Face ID or passcode."
                 : "Anchor will show made-up content until you turn this off with your phone's Face ID or passcode. You can set a showcase passcode first.")
        }
        .sheet(isPresented: $showSetPasscode) {
            ShowcasePasscodeSetView {
                passcodeIsSet = ShowcasePasscode.isSet
            }
        }
        .sheet(isPresented: $showExit) {
            ShowcaseExitView()
        }
    }

    /// Changing or removing the passcode asks for the phone's own Face ID or passcode first, so
    /// someone holding the phone in a showcase cannot swap it.
    private func changePasscode() {
        message = nil
        Task {
            let confirmed = await ShowcaseMode.confirmOwner(reason: "Change the passcode for showcase mode.")
            if confirmed {
                showSetPasscode = true
            } else {
                message = "Nothing was changed."
            }
        }
    }

    private func removePasscode() {
        message = nil
        Task {
            let confirmed = await ShowcaseMode.confirmOwner(reason: "Remove the passcode for showcase mode.")
            if confirmed {
                ShowcasePasscode.remove()
                passcodeIsSet = ShowcasePasscode.isSet
            } else {
                message = "Nothing was changed."
            }
        }
    }
}

/// Setting or changing the showcase passcode: 4 to 6 digits on the number pad, typed twice.
struct ShowcasePasscodeSetView: View {
    @Environment(\.dismiss) private var dismiss
    let onSaved: () -> Void
    @State private var first = ""
    @State private var second = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Anchor.SettingsSection(title: "New passcode", footer: "4 to 6 digits.") {
                    SecureField("Passcode", text: $first)
                        .keyboardType(.numberPad)
                        .onChange(of: first) { _, new in
                            let kept = ShowcasePasscode.digits(new)
                            if kept != new { first = kept }
                        }
                    SecureField("Type it again", text: $second)
                        .keyboardType(.numberPad)
                        .onChange(of: second) { _, new in
                            let kept = ShowcasePasscode.digits(new)
                            if kept != new { second = kept }
                        }
                }
                if let error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .anchorSettingsStyle()
            .navigationTitle("Showcase passcode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(first.isEmpty || second.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard first.count >= ShowcasePasscode.minimumLength else {
            error = "Use 4 to 6 digits."
            return
        }
        guard first == second else {
            error = "The two did not match."
            return
        }
        do {
            try ShowcasePasscode.set(first)
            onSaved()
            dismiss()
        } catch {
            self.error = "The passcode could not be saved."
        }
    }
}

/// The way out of showcase mode: the showcase passcode if one is set, or always the phone's own
/// Face ID or passcode. The phone's one is asked directly, not through Anchor's own lock, which is
/// not asked for while showcase mode is on.
struct ShowcaseExitView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var holder = ContainerHolder.shared
    @State private var attempt = ""
    @State private var message: String?
    @State private var isWorking = false
    private let hasPasscode = ShowcasePasscode.isSet

    var body: some View {
        NavigationStack {
            Form {
                if hasPasscode {
                    Anchor.SettingsSection(title: "Showcase passcode") {
                        SecureField("Passcode", text: $attempt)
                            .keyboardType(.numberPad)
                        Button {
                            tryPasscode()
                        } label: {
                            Text("Turn off showcase mode")
                                .font(.system(.subheadline, design: .rounded))
                        }
                        .disabled(attempt.isEmpty || isWorking)
                    }
                }
                Anchor.SettingsSection(title: hasPasscode ? "Or use your phone" : "Turn off showcase mode") {
                    Button {
                        useDevice()
                    } label: {
                        Text("Use Face ID or the phone's passcode")
                            .font(.system(.subheadline, design: .rounded))
                    }
                    .disabled(isWorking)
                }
                if let message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .anchorSettingsStyle()
            .navigationTitle("Turn off")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func tryPasscode() {
        guard !attempt.isEmpty, !isWorking else { return }
        switch ShowcasePasscode.check(attempt) {
        case .correct:
            holder.leaveShowcase()
        case .wrong:
            attempt = ""
            message = "That is not the passcode."
        case .wait(let seconds):
            attempt = ""
            message = "Too many tries. Wait \(Self.waitText(seconds)), or use Face ID or the phone's passcode."
        case .unavailable:
            attempt = ""
            message = "The passcode could not be read. Use Face ID or the phone's passcode."
        }
    }

    private func useDevice() {
        isWorking = true
        message = nil
        Task {
            let confirmed = await ShowcaseMode.confirmOwner(reason: "Turn off showcase mode and go back to your own content.")
            isWorking = false
            if confirmed {
                holder.leaveShowcase()
            } else {
                message = "Showcase mode is still on."
            }
        }
    }

    private static func waitText(_ seconds: Int) -> String {
        seconds < 90 ? "\(seconds) seconds" : "\((seconds + 59) / 60) minutes"
    }
}
