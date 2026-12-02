//
//  FeatureSwitches.swift
//  Anchor
//
//  Switching a feature off as a whole (Patch FT1), and the optional password that locks the Features page (Patch FT2).
//
//  A feature that is switched off is gone from view: its tab or its tile on Plan, Bridge and Thread, its card on Now, and
//  its reminders. Nothing is deleted. Switch it on again and everything is back. What cannot be switched off, because it
//  must always be reachable: the crisis numbers, the check-in, and Settings.
//
//  The switches are one plain setting (the keys of the features that are off). The password is not in the data store at
//  all: it is kept only as a salted hash in this phone's Keychain, never backed up, never synced and never in an export.
//

import Foundation
import Security
import CommonCrypto

// MARK: - What can be switched off

enum AppFeature: Hashable, Identifiable {
    enum TabFeature: String, CaseIterable, Identifiable {
        case journal, bridge, thread

        var id: String { rawValue }

        var title: String {
            switch self {
            case .journal: return "Journal"
            case .bridge: return "Bridge"
            case .thread: return "Thread"
            }
        }
    }

    case tab(TabFeature)
    case tile(WidgetID)

    var id: String { key }

    /// What is stored for it when it is off. Never change one once shipped.
    var key: String {
        switch self {
        case .tab(let tab): return "tab." + tab.rawValue
        case .tile(let widget): return "tile." + widget.rawValue
        }
    }
}

enum FeatureSwitch {
    /// The setting that holds the keys of every feature that is switched off, separated by commas. Empty means all are on.
    static let offKey = "anchor.features.off"

    static var currentRaw: String { UserDefaults.standard.string(forKey: offKey) ?? "" }

    static func offSet(_ raw: String) -> Set<String> {
        Set(raw.split(separator: ",").map(String.init))
    }

    static func isOn(_ feature: AppFeature, in raw: String = FeatureSwitch.currentRaw) -> Bool {
        !offSet(raw).contains(feature.key)
    }

    /// A tile of Plan, Bridge or Thread (which is also its card on Now and its reminders).
    static func isOn(_ tile: WidgetID, in raw: String = FeatureSwitch.currentRaw) -> Bool {
        isOn(.tile(tile), in: raw)
    }

    static func isOn(tab: AppFeature.TabFeature, in raw: String = FeatureSwitch.currentRaw) -> Bool {
        isOn(.tab(tab), in: raw)
    }

    /// True when at least one of these is on, for a row of tiles that should disappear when none of them is.
    static func anyOn(_ tiles: [WidgetID], in raw: String = FeatureSwitch.currentRaw) -> Bool {
        tiles.contains { isOn($0, in: raw) }
    }

    static func set(_ feature: AppFeature, on: Bool) {
        var off = offSet(currentRaw)
        if on { off.remove(feature.key) } else { off.insert(feature.key) }
        UserDefaults.standard.set(off.sorted().joined(separator: ","), forKey: offKey)
    }
}

// MARK: - The password for the Features page

enum FeaturesLock {
    static let minimumLength = 6

    private static let service = "anchor.features.lock"
    private static let passwordAccount = "password"
    private static let recoveryAccount = "recovery"
    /// A plain marker that a password was set on this install. The Keychain outlives uninstalling the app, the settings do
    /// not, so a Keychain item with no marker is left over from an earlier install and is cleared.
    private static let markerKey = "anchor.features.lock.set"
    private static let failuresKey = "anchor.features.lock.failures"
    private static let lockedUntilKey = "anchor.features.lock.until"
    private static let iterations = 120_000
    /// No 0, O, 1 or I, so a code read off paper cannot be misread.
    private static let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")

    // MARK: Is there a password

    static var isSet: Bool {
        let defaults = UserDefaults.standard
        let hasItem = read(passwordAccount) != nil
        if defaults.bool(forKey: markerKey) {
            if hasItem { return true }
            defaults.set(false, forKey: markerKey)
            return false
        }
        if hasItem {
            remove(passwordAccount)
            remove(recoveryAccount)
        }
        return false
    }

    // MARK: Setting, checking and resetting

    /// Sets (or changes) the password and returns a new recovery code to show once, or nil if it could not be saved.
    static func setPassword(_ password: String) -> String? {
        guard password.count >= minimumLength, let passwordRecord = record(for: password) else { return nil }
        let code = makeRecoveryCode()
        guard let codeRecord = record(for: normalised(code)),
              write(passwordAccount, passwordRecord), write(recoveryAccount, codeRecord) else { return nil }
        UserDefaults.standard.set(true, forKey: markerKey)
        clearFailures()
        return displayed(code)
    }

    static func verify(_ password: String) -> Bool {
        guard lockoutRemaining == 0 else { return false }
        guard let stored = read(passwordAccount), matches(password, stored) else {
            registerFailure()
            return false
        }
        clearFailures()
        return true
    }

    /// Sets a new password when the recovery code is right, and returns the new recovery code (the old one stops working).
    static func resetPassword(recoveryCode: String, newPassword: String) -> String? {
        guard lockoutRemaining == 0, newPassword.count >= minimumLength else { return nil }
        guard let stored = read(recoveryAccount), matches(normalised(recoveryCode), stored) else {
            registerFailure()
            return nil
        }
        return setPassword(newPassword)
    }

    /// A new recovery code for the same password (the old one stops working). Only used while the page is unlocked.
    static func newRecoveryCode() -> String? {
        let code = makeRecoveryCode()
        guard let codeRecord = record(for: normalised(code)), write(recoveryAccount, codeRecord) else { return nil }
        return displayed(code)
    }

    static func removePassword() {
        remove(passwordAccount)
        remove(recoveryAccount)
        UserDefaults.standard.set(false, forKey: markerKey)
        clearFailures()
    }

    // MARK: Too many wrong tries

    /// Seconds left before another try is allowed. Five wrong tries in a row wait half a minute, and each further one
    /// doubles the wait, up to an hour.
    static var lockoutRemaining: TimeInterval {
        let until = UserDefaults.standard.double(forKey: lockedUntilKey)
        return max(0, until - Date.now.timeIntervalSince1970)
    }

    private static func registerFailure() {
        let defaults = UserDefaults.standard
        let failures = defaults.integer(forKey: failuresKey) + 1
        defaults.set(failures, forKey: failuresKey)
        if failures >= 5 {
            let wait = min(30.0 * pow(2.0, Double(failures - 5)), 3600)
            defaults.set(Date.now.timeIntervalSince1970 + wait, forKey: lockedUntilKey)
        }
    }

    private static func clearFailures() {
        UserDefaults.standard.set(0, forKey: failuresKey)
        UserDefaults.standard.set(0.0, forKey: lockedUntilKey)
    }

    // MARK: Recovery code

    private static func makeRecoveryCode() -> String {
        var bytes = [UInt8](repeating: 0, count: 20)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        // 32 letters and digits, and 256 is a multiple of 32, so every one is equally likely.
        return String(bytes.map { alphabet[Int($0) & 31] })
    }

    /// Five groups of four, XXXX-XXXX-XXXX-XXXX-XXXX, for reading and writing down.
    private static func displayed(_ code: String) -> String {
        stride(from: 0, to: code.count, by: 4).map { start in
            let from = code.index(code.startIndex, offsetBy: start)
            let to = code.index(from, offsetBy: min(4, code.count - start))
            return String(code[from..<to])
        }.joined(separator: "-")
    }

    /// What was typed, without spaces or dashes and in capitals, so how it was written down does not matter.
    private static func normalised(_ code: String) -> String {
        code.uppercased().filter { alphabet.contains($0) }
    }

    // MARK: Hashing

    private static func record(for secret: String) -> Data? {
        var salt = [UInt8](repeating: 0, count: 16)
        guard SecRandomCopyBytes(kSecRandomDefault, salt.count, &salt) == errSecSuccess,
              let hash = derive(secret, salt: salt, iterations: iterations) else { return nil }
        let text = "v1:\(iterations):\(Data(salt).base64EncodedString()):\(Data(hash).base64EncodedString())"
        return Data(text.utf8)
    }

    private static func matches(_ secret: String, _ stored: Data) -> Bool {
        guard let text = String(data: stored, encoding: .utf8) else { return false }
        let parts = text.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 4, parts[0] == "v1", let count = Int(parts[1]),
              let salt = Data(base64Encoded: parts[2]), let expected = Data(base64Encoded: parts[3]),
              let hash = derive(secret, salt: [UInt8](salt), iterations: count) else { return false }
        // The same time whatever the answer, so nothing can be learned from how long a wrong one takes.
        let a = hash, b = [UInt8](expected)
        guard a.count == b.count else { return false }
        var difference: UInt8 = 0
        for index in a.indices { difference |= a[index] ^ b[index] }
        return difference == 0
    }

    private static func derive(_ secret: String, salt: [UInt8], iterations: Int) -> [UInt8]? {
        let length = 32
        var derived = [UInt8](repeating: 0, count: length)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), secret, secret.utf8.count, salt, salt.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(iterations), &derived, length
        )
        return status == Int32(kCCSuccess) ? derived : nil
    }

    // MARK: Keychain (this phone only, never backed up or synced)

    private static func query(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    private static func write(_ account: String, _ data: Data) -> Bool {
        SecItemDelete(query(account) as CFDictionary)
        var item = query(account)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    private static func read(_ account: String) -> Data? {
        var request = query(account)
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    private static func remove(_ account: String) {
        SecItemDelete(query(account) as CFDictionary)
    }
}
