import Foundation
import Combine
import CryptoKit
import Security
import SwiftUI

/// The privacy-space lock: a 4- or 6-digit PIN plus Face ID / Touch ID, and a shield
/// that covers the app the moment it leaves the foreground.
///
/// The PIN itself is never stored: Keychain keeps a salted SHA-256 hash and the
/// on/off switches, all with `WhenUnlockedThisDeviceOnly`.
@MainActor
final class PrivacyLockStore: ObservableObject {
    static let shared = PrivacyLockStore()

    enum PinLength: Int, CaseIterable, Identifiable {
        case four = 4
        case six = 6

        var id: Int { rawValue }

        var label: String {
            switch self {
            case .four: return L10n.t("4 digits")
            case .six: return L10n.t("6 digits")
            }
        }
    }

    @Published private(set) var hasPin: Bool = false
    @Published private(set) var pinLength: PinLength = .four
    @Published private(set) var biometricEnabled: Bool = true
    @Published private(set) var blurEnabled: Bool = true
    @Published private(set) var isLocked: Bool = false
    @Published var isShielded: Bool = false

    private let keychain = KeychainStore(service: "com.qgg.snapbox.privacy")

    private enum Key {
        static let hash = "pin.hash"
        static let salt = "pin.salt"
        static let length = "pin.length"
        static let biometric = "switch.biometric"
        static let blur = "switch.blur"
    }

    init() {
        load()
        isLocked = hasPin
    }

    var isEnabled: Bool { hasPin }

    private func load() {
        if keychain.data(for: Key.salt) != nil, let hash = keychain.data(for: Key.hash), !hash.isEmpty {
            hasPin = true
            let storedLength = Int(keychain.string(for: Key.length) ?? "4") ?? 4
            pinLength = PinLength(rawValue: storedLength) ?? .four
        } else {
            hasPin = false
            pinLength = .four
        }
        let bio = keychain.string(for: Key.biometric)
        biometricEnabled = bio == nil ? true : bio == "1"
        let blur = keychain.string(for: Key.blur)
        blurEnabled = blur == nil ? true : blur == "1"
    }

    // MARK: - PIN management

    @discardableResult
    func setPin(_ pin: String, length: PinLength) -> Bool {
        guard pin.count == length.rawValue, pin.allSatisfy(\.isNumber) else { return false }
        var saltBytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, saltBytes.count, &saltBytes)
        let salt = Data(saltBytes)
        let hash = Self.hash(pin: pin, salt: salt)

        keychain.set(salt, for: Key.salt)
        keychain.set(hash, for: Key.hash)
        keychain.set(String(length.rawValue), for: Key.length)
        pinLength = length
        hasPin = true
        return true
    }

    @discardableResult
    func verify(pin: String) -> Bool {
        guard let salt = keychain.data(for: Key.salt),
              let stored = keychain.data(for: Key.hash) else { return false }
        let candidate = Self.hash(pin: pin, salt: salt)
        return Self.constantTimeEqual(candidate, stored)
    }

    /// Turns the lock off after confirming the current PIN.
    @discardableResult
    func disableLock(currentPin: String) -> Bool {
        guard verify(pin: currentPin) else { return false }
        keychain.remove(Key.hash)
        keychain.remove(Key.salt)
        keychain.remove(Key.length)
        hasPin = false
        isLocked = false
        isShielded = false
        return true
    }

    func setBiometricEnabled(_ enabled: Bool) {
        biometricEnabled = enabled
        keychain.set(enabled ? "1" : "0", for: Key.biometric)
    }

    func setBlurEnabled(_ enabled: Bool) {
        blurEnabled = enabled
        keychain.set(enabled ? "1" : "0", for: Key.blur)
    }

    // MARK: - Lock state

    func lockNow() {
        guard hasPin else { return }
        isLocked = true
    }

    func unlock() {
        isLocked = false
        isShielded = false
    }

    /// Called from the app root whenever the scene phase changes.
    /// - inactive (app switcher preview / control centre): cover the content at once;
    /// - background: cover and actually lock;
    /// - active: drop the cover; if the app was locked the lock screen is shown instead.
    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            isShielded = false
        case .inactive:
            if hasPin { isShielded = true }
        case .background:
            if hasPin {
                isShielded = true
                isLocked = true
            }
        @unknown default:
            break
        }
    }

    // MARK: - Hashing

    private static func hash(pin: String, salt: Data) -> Data {
        var input = Data()
        input.append(salt)
        input.append(Data(pin.utf8))
        return Data(SHA256.hash(data: input))
    }

    private static func constantTimeEqual(_ a: Data, _ b: Data) -> Bool {
        guard a.count == b.count else { return false }
        var diff: UInt8 = 0
        for (x, y) in zip(a, b) { diff |= x ^ y }
        return diff == 0
    }
}
