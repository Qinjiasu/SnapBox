import SwiftUI
import UIKit

/// Settings for the privacy space: set / change / turn off the PIN, and the biometric
/// and background-blur switches. Everything sensitive is stored in Keychain.
struct PrivacyLockSettingsView: View {
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var lock: PrivacyLockStore
    @Environment(\.dismiss) private var dismiss

    private enum PinFlow: Equatable {
        case idle
        case setupNew(PrivacyLockStore.PinLength)
        case confirm(PrivacyLockStore.PinLength, String)
        case verifyToChange
        case verifyToDisable
    }

    @State private var flow: PinFlow = .idle
    @State private var setupLength: PrivacyLockStore.PinLength = .four
    @State private var errorMessage: String?
    @State private var resetToken = 0
    @State private var showPaywall = false

    private var bioKind: BiometricKind { BiometricAuth.availableKind() }

    var body: some View {
        Group {
            if flow == .idle {
                idleList
            } else {
                pinFlowView
            }
        }
        .navigationTitle(L10n.t("Private Space"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                if flow != .idle {
                    Button(L10n.t("Cancel")) {
                        errorMessage = nil
                        flow = .idle
                        resetToken += 1
                    }
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            ProPaywallView()
                .appAppearance()
        }
    }

    // MARK: - Idle

    private var idleList: some View {
        List {
            if !storeManager.isPro {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(.orange)
                            Text(L10n.t("Privacy space lock is a Pro feature"))
                                .font(.system(size: 14, weight: .semibold))
                        }
                        Text(L10n.f("Unlock the privacy space lock (PIN + Face ID + app-switcher blur), media sniffing in the built-in browser, and an unlimited offline library — one payment, %@.", storeManager.displayPrice))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            showPaywall = true
                        } label: {
                            Text(L10n.t("View SnapBox Pro"))
                                .font(.system(size: 13, weight: .semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(Color.orange.opacity(0.14)))
                                .foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                }
            } else if lock.hasPin {
                Section {
                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t("Privacy lock is on"))
                                .font(.system(size: 14, weight: .semibold))
                            Text(L10n.f("%@ PIN · saved in Keychain on this iPhone", lock.pinLength.label))
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)

                    Toggle(isOn: Binding(
                        get: { lock.biometricEnabled },
                        set: { lock.setBiometricEnabled($0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(bioKind == .none
                                 ? L10n.t("Biometric unlock")
                                 : L10n.f("Unlock with %@", bioKind.displayName))
                                .font(.system(size: 14, weight: .medium))
                            Text(bioKind == .none
                                 ? L10n.t("No Face ID or Touch ID is set up on this iPhone.")
                                 : L10n.t("The system checks your face or fingerprint; SnapBox only sees yes or no."))
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(.orange)
                    .disabled(bioKind == .none)

                    Toggle(isOn: Binding(
                        get: { lock.blurEnabled },
                        set: { lock.setBlurEnabled($0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t("Blur in the app switcher"))
                                .font(.system(size: 14, weight: .medium))
                            Text(L10n.t("Covers the screen with a blur the moment the app leaves the foreground."))
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(.orange)

                    Button {
                        Haptics.tap()
                        lock.lockNow()
                        dismiss()
                    } label: {
                        Label(L10n.t("Lock now"), systemImage: "lock.fill")
                            .foregroundStyle(.orange)
                    }

                    Button {
                        errorMessage = nil
                        flow = .verifyToChange
                    } label: {
                        Label(L10n.t("Change PIN"), systemImage: "key.fill")
                            .foregroundStyle(.primary)
                    }

                    Button(role: .destructive) {
                        errorMessage = nil
                        flow = .verifyToDisable
                    } label: {
                        Label(L10n.t("Turn off privacy lock"), systemImage: "lock.open")
                    }
                } header: {
                    Text(L10n.t("Privacy Lock"))
                } footer: {
                    Text(L10n.t("The PIN is stored only as a salted hash in this iPhone's Keychain. Switching apps or going to the Home Screen locks the box and the offline library automatically."))
                }
            } else {
                Section {
                    Picker(L10n.t("PIN length"), selection: $setupLength) {
                        ForEach(PrivacyLockStore.PinLength.allCases) { length in
                            Text(length.label).tag(length)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))

                    Button {
                        Haptics.tap()
                        errorMessage = nil
                        flow = .setupNew(setupLength)
                        resetToken += 1
                    } label: {
                        Label(L10n.t("Set PIN"), systemImage: "lock.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.orange)
                    }
                } header: {
                    Text(L10n.t("Privacy Lock"))
                } footer: {
                    Text(L10n.t("Add a 4- or 6-digit PIN to protect your box and offline library. With Face ID or Touch ID you can unlock without typing."))
                }

                Section {
                    infoRow(icon: "key.horizontal.fill",
                            title: L10n.t("Stored in Keychain"),
                            detail: L10n.t("Only a salted hash of the PIN and the on/off switches are kept in the system Keychain."))
                    infoRow(icon: "eye.slash.fill",
                            title: L10n.t("Blur before you switch apps"),
                            detail: L10n.t("A blur cover appears instantly when the app goes to the background or the app switcher."))
                    infoRow(icon: "square.and.arrow.up.on.square.fill",
                            title: L10n.t("Protects the offline library"),
                            detail: L10n.t("Saved media files cannot be opened until the lock is unlocked."))
                } header: {
                    Text(L10n.t("How it works"))
                }
            }
        }
    }

    private func infoRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - PIN flow

    private var pinFlowView: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    Spacer(minLength: 24)
                    PinPadView(title: flowTitle,
                               subtitle: flowSubtitle,
                               length: flowLength,
                               biometricEnabled: false,
                               biometricSymbol: "faceid",
                               errorMessage: $errorMessage,
                               resetToken: $resetToken,
                               onComplete: { pin in handleComplete(pin) })
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 24)
            }
        }
    }

    private var flowLength: Int {
        switch flow {
        case .setupNew(let length), .confirm(let length, _):
            return length.rawValue
        case .verifyToChange, .verifyToDisable:
            return lock.pinLength.rawValue
        case .idle:
            return 4
        }
    }

    private var flowTitle: String {
        switch flow {
        case .setupNew(let length):
            return length == .six ? L10n.t("Set a 6-digit PIN") : L10n.t("Set a 4-digit PIN")
        case .confirm:
            return L10n.t("Confirm your PIN")
        case .verifyToChange, .verifyToDisable:
            return L10n.t("Enter your current PIN")
        case .idle:
            return ""
        }
    }

    private var flowSubtitle: String {
        switch flow {
        case .setupNew:
            return L10n.t("Choose a PIN you will remember.")
        case .confirm:
            return L10n.t("Type the same PIN again.")
        case .verifyToChange:
            return L10n.t("Verify it before setting a new one.")
        case .verifyToDisable:
            return L10n.t("Verify it to turn off the privacy lock.")
        case .idle:
            return ""
        }
    }

    private func handleComplete(_ pin: String) {
        switch flow {
        case .idle:
            break

        case .setupNew(let length):
            errorMessage = nil
            flow = .confirm(length, pin)
            resetToken += 1

        case .confirm(let length, let first):
            if pin == first, lock.setPin(pin, length: length) {
                Haptics.success()
                errorMessage = nil
                flow = .idle
                resetToken += 1
            } else if pin != first {
                Haptics.warning()
                errorMessage = L10n.t("PINs did not match. Please set it again.")
                flow = .setupNew(length)
                resetToken += 1
            } else {
                Haptics.warning()
                errorMessage = L10n.t("Could not save the PIN. Try again.")
                flow = .setupNew(length)
                resetToken += 1
            }

        case .verifyToChange:
            if lock.verify(pin: pin) {
                errorMessage = nil
                flow = .setupNew(lock.pinLength)
                resetToken += 1
            } else {
                Haptics.warning()
                errorMessage = L10n.t("Wrong PIN. Try again.")
                resetToken += 1
            }

        case .verifyToDisable:
            if lock.disableLock(currentPin: pin) {
                Haptics.success()
                errorMessage = nil
                flow = .idle
                resetToken += 1
            } else {
                Haptics.warning()
                errorMessage = L10n.t("Wrong PIN. Try again.")
                resetToken += 1
            }
        }
    }
}
