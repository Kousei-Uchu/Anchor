//
//  FeaturesSettingsView.swift
//  Anchor
//
//  Settings > Features (Patch FT1, FT2). Switch a feature off as a whole, and optionally lock this page with a password of
//  its own (not the phone's), with a recovery code in case it is forgotten. See Support/FeatureSwitches.swift.
//

import SwiftUI
import SwiftData

/// The page in Settings. With a password set it asks for it first, and locks itself again when Anchor is left.
struct FeaturesGateView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var unlocked = false
    @State private var passwordSet = FeaturesLock.isSet

    var body: some View {
        Group {
            if passwordSet && !unlocked {
                FeaturesUnlockView { unlocked = true }
            } else {
                FeaturesSettingsView {
                    passwordSet = FeaturesLock.isSet
                    // Setting or changing the password from inside the page must not lock the person out of it at once.
                    if passwordSet { unlocked = true }
                }
            }
        }
        .onAppear { passwordSet = FeaturesLock.isSet }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { unlocked = false }
        }
    }
}

// MARK: - Locked

private struct FeaturesUnlockView: View {
    let onUnlock: () -> Void

    @State private var password = ""
    @State private var message: String?
    @State private var forgot = false

    var body: some View {
        Form {
            Section {
                SecureField("Password", text: $password)
                    .textContentType(.password)
                    .onSubmit(tryUnlock)
                Button("Unlock", action: tryUnlock)
                    .disabled(password.isEmpty)
            } header: {
                Text("This page is locked")
            } footer: {
                if let message { Text(message) }
            }

            Section {
                Button("Forgot the password?") { forgot = true }
            } footer: {
                Text("This is the password you set for this page. It is not your phone's passcode.")
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Features")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $forgot) {
            FeaturesRecoverySheet {
                forgot = false
                onUnlock()
            }
        }
    }

    private func tryUnlock() {
        let wait = Int(FeaturesLock.lockoutRemaining.rounded(.up))
        if wait > 0 {
            message = "Too many wrong tries. Wait \(wait) seconds, then try again."
            return
        }
        if FeaturesLock.verify(password) {
            password = ""
            message = nil
            onUnlock()
        } else {
            let after = Int(FeaturesLock.lockoutRemaining.rounded(.up))
            message = after > 0 ? "That is not it. Wait \(after) seconds before the next try." : "That is not it."
        }
    }
}

// MARK: - The page

struct FeaturesSettingsView: View {
    /// Called after the password was set, changed or removed, so the gate can look again.
    var onPasswordChanged: () -> Void = {}

    @Environment(\.modelContext) private var modelContext
    @AppStorage(FeatureSwitch.offKey) private var offRaw = ""
    @State private var passwordSet = FeaturesLock.isSet
    @State private var choosingPassword = false
    @State private var confirmingRemove = false
    @State private var shownCode: String?

    private func binding(_ feature: AppFeature) -> Binding<Bool> {
        Binding(
            get: { FeatureSwitch.isOn(feature, in: offRaw) },
            set: { on in
                FeatureSwitch.set(feature, on: on)
                remakeReminders()
            }
        )
    }

    /// Reminders for a feature that is now off are cancelled, and for one that is back on are made again.
    private func remakeReminders() {
        RecoveryNotifications.refresh(using: modelContext)
        AppointmentReminders.refresh(using: modelContext)
        HelloReminders.refresh(using: modelContext)
        NotificationScheduler.resyncTriggerWindows(using: modelContext)
    }

    var body: some View {
        Form {
            Anchor.SettingsSection(
                title: "Tabs",
                footer: "Switching a feature off hides it everywhere: its tab or tile, its card on Now, and its reminders. Nothing you saved is deleted, and it all comes back when you switch it on. The crisis numbers, the check-in and Settings are always on."
            ) {
                ForEach(AppFeature.TabFeature.allCases) { tab in
                    Anchor.SettingsToggle(title: tab.title, isOn: binding(.tab(tab)))
                }
            }

            ForEach(WidgetTab.allCases) { tab in
                Anchor.SettingsSection(title: tab.title) {
                    ForEach(tab.defaultOrder) { widget in
                        Anchor.SettingsToggle(title: widget.title, isOn: binding(.tile(widget)))
                    }
                }
            }

            passwordSection
        }
        .anchorSettingsStyle()
        .navigationTitle("Features")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $choosingPassword) {
            FeaturesPasswordSheet(changing: passwordSet) {
                choosingPassword = false
                passwordSet = FeaturesLock.isSet
                onPasswordChanged()
            }
        }
        .sheet(item: Binding(get: { shownCode.map(ShownCode.init) }, set: { shownCode = $0?.text })) { code in
            FeaturesRecoveryCodeView(code: code.text) { shownCode = nil }
        }
        .confirmationDialog("Remove the password?", isPresented: $confirmingRemove, titleVisibility: .visible) {
            Button("Remove the password", role: .destructive) {
                FeaturesLock.removePassword()
                passwordSet = false
                onPasswordChanged()
            }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("Anyone who opens Settings will be able to switch features on and off.")
        }
    }

    @ViewBuilder
    private var passwordSection: some View {
        if passwordSet {
            Anchor.SettingsSection(
                title: "Password",
                footer: "This page asks for the password before it opens, and locks again when you leave Anchor. It is a password of its own, not your phone's passcode, and it is kept only on this phone: it is never in an export or a backup."
            ) {
                Button("Change the password") { choosingPassword = true }
                Button("Get a new recovery code") { shownCode = FeaturesLock.newRecoveryCode() }
                Button("Remove the password", role: .destructive) { confirmingRemove = true }
            }
        } else {
            Anchor.SettingsSection(
                title: "Password",
                footer: "Optional. With a password, nobody can open this page and switch a feature back on without it. It is a password of its own, not your phone's passcode, and it is kept only on this phone: it is never in an export or a backup. You are given a recovery code to keep in case you forget it."
            ) {
                Button("Set a password") { choosingPassword = true }
            }
        }
    }
}

private struct ShownCode: Identifiable {
    let text: String
    var id: String { text }
}

// MARK: - Setting a password

private struct FeaturesPasswordSheet: View {
    let changing: Bool
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var again = ""
    @State private var recoveryCode: String?
    @State private var failed = false

    private var problem: String? {
        if password.isEmpty { return nil }
        if password.count < FeaturesLock.minimumLength { return "Use at least \(FeaturesLock.minimumLength) characters." }
        if !again.isEmpty && again != password { return "The two do not match." }
        return nil
    }

    private var canSave: Bool { password.count >= FeaturesLock.minimumLength && password == again }

    var body: some View {
        NavigationStack {
            if let recoveryCode {
                FeaturesRecoveryCodeView(code: recoveryCode, onDone: onDone)
            } else {
                Form {
                    Section {
                        SecureField(changing ? "New password" : "Password", text: $password)
                            .textContentType(.newPassword)
                        SecureField("The same again", text: $again)
                            .textContentType(.newPassword)
                    } footer: {
                        if let problem { Text(problem) }
                        else if failed { Text("It could not be saved on this phone. Try again.") }
                    }
                }
                .anchorSettingsStyle()
                .navigationTitle(changing ? "Change the password" : "Set a password")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            if let code = FeaturesLock.setPassword(password) {
                                recoveryCode = code
                                failed = false
                            } else {
                                failed = true
                            }
                        }
                        .disabled(!canSave)
                    }
                }
            }
        }
    }
}

// MARK: - The recovery code

/// Shows the recovery code once, and does not let the sheet be closed until it has been saved somewhere.
private struct FeaturesRecoveryCodeView: View {
    let code: String
    let onDone: () -> Void

    @State private var saved = false

    var body: some View {
        Form {
            Section {
                Text(code)
                    .font(.system(.title3, design: .monospaced).weight(.semibold))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
                    .accessibilityLabel("Recovery code: " + code.map { String($0) }.joined(separator: " "))
            } header: {
                Text("Your recovery code")
            } footer: {
                Text("If you forget the password, this code lets you set a new one. Write it down or keep it in a password manager. It is shown only now, and it cannot be found again. A new one can be made while the page is unlocked, and then this one stops working.")
            }

            Section {
                Toggle("I have kept it somewhere safe", isOn: $saved)
                Button("Done", action: onDone)
                    .disabled(!saved)
            }
        }
        .anchorSettingsStyle()
        .navigationTitle("Recovery code")
        .navigationBarTitleDisplayMode(.inline)
        .interactiveDismissDisabled(!saved)
    }
}

/// Forgot the password: the recovery code and a new password.
private struct FeaturesRecoverySheet: View {
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var password = ""
    @State private var again = ""
    @State private var message: String?
    @State private var newCode: String?

    private var canReset: Bool {
        !code.isEmpty && password.count >= FeaturesLock.minimumLength && password == again
    }

    var body: some View {
        NavigationStack {
            if let newCode {
                FeaturesRecoveryCodeView(code: newCode, onDone: onDone)
            } else {
                Form {
                    Section {
                        TextField("Recovery code", text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.system(.body, design: .monospaced))
                    } header: {
                        Text("Your recovery code")
                    } footer: {
                        Text("The code you were shown when you set the password.")
                    }

                    Section {
                        SecureField("New password", text: $password)
                            .textContentType(.newPassword)
                        SecureField("The same again", text: $again)
                            .textContentType(.newPassword)
                    } footer: {
                        if let message { Text(message) }
                        else if !password.isEmpty && password.count < FeaturesLock.minimumLength {
                            Text("Use at least \(FeaturesLock.minimumLength) characters.")
                        }
                    }

                    Section {
                        Button("Set the new password") { reset() }
                            .disabled(!canReset)
                    } footer: {
                        Text("Without the password or the code, this page cannot be opened. Switching features on and off is then only possible by deleting Anchor and starting again, which also removes what is saved on this phone.")
                    }
                }
                .anchorSettingsStyle()
                .navigationTitle("Forgot the password")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
        }
    }

    private func reset() {
        let wait = Int(FeaturesLock.lockoutRemaining.rounded(.up))
        if wait > 0 {
            message = "Too many wrong tries. Wait \(wait) seconds, then try again."
            return
        }
        if let fresh = FeaturesLock.resetPassword(recoveryCode: code, newPassword: password) {
            newCode = fresh
            message = nil
        } else {
            let after = Int(FeaturesLock.lockoutRemaining.rounded(.up))
            message = after > 0 ? "That code is not right. Wait \(after) seconds before the next try." : "That code is not right."
        }
    }
}
