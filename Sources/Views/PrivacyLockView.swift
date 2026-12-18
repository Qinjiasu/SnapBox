import SwiftUI
import UIKit

/// The full-screen lock shown when the private space is locked.
struct PrivacyLockView: View {
    @EnvironmentObject private var lock: PrivacyLockStore

    @State private var errorMessage: String?
    @State private var resetToken = 0
    @State private var isAuthenticating = false
    @State private var didAutoPrompt = false

    private var bioKind: BiometricKind { BiometricAuth.availableKind() }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Spacer(minLength: 16)

                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.14))
                        .frame(width: 72, height: 72)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(.orange)
                }

                PinPadView(title: L10n.t("Private space locked"),
                           subtitle: L10n.t("Enter your PIN to open your box and offline library."),
                           length: lock.pinLength.rawValue,
                           biometricEnabled: lock.biometricEnabled && bioKind != .none,
                           biometricSymbol: bioKind.symbolName,
                           errorMessage: $errorMessage,
                           resetToken: $resetToken,
                           onComplete: { pin in submit(pin) },
                           onBiometric: { authenticate() })

                Spacer(minLength: 8)
            }
            .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await promptBiometricIfNeeded() }
    }

    private func submit(_ pin: String) {
        if lock.verify(pin: pin) {
            Haptics.success()
            errorMessage = nil
            lock.unlock()
        } else {
            Haptics.warning()
            errorMessage = L10n.t("Wrong PIN. Try again.")
            resetToken += 1
        }
    }

    private func promptBiometricIfNeeded() async {
        guard !didAutoPrompt, lock.biometricEnabled, bioKind != .none else { return }
        didAutoPrompt = true
        try? await Task.sleep(nanoseconds: 300_000_000)
        if lock.isLocked {
            authenticate()
        }
    }

    private func authenticate() {
        guard !isAuthenticating, bioKind != .none else { return }
        isAuthenticating = true
        Task {
            let ok = await BiometricAuth.authenticate(reason: L10n.t("Unlock your private space."))
            isAuthenticating = false
            if ok {
                Haptics.success()
                errorMessage = nil
                lock.unlock()
            }
        }
    }
}

/// Covers the screen while the app is leaving the foreground (app switcher preview,
/// Control Centre, etc.) so nobody can peek at the box or the offline library.
struct PrivacyShieldView: View {
    @EnvironmentObject private var lock: PrivacyLockStore

    var body: some View {
        ZStack {
            if lock.blurEnabled {
                BlurEffectView(style: .systemChromeMaterial)
                    .ignoresSafeArea()
                Color(uiColor: .systemBackground)
                    .opacity(0.32)
                    .ignoresSafeArea()
            } else {
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()
            }

            VStack(spacing: 10) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.orange)
                Text("SnapBox")
                    .font(.system(size: 17, weight: .bold))
                Text(L10n.t("Content hidden"))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }
}

/// Shared PIN pad used by both the lock screen and the privacy settings flow.
struct PinPadView: View {
    let title: String
    let subtitle: String
    let length: Int
    let biometricEnabled: Bool
    let biometricSymbol: String
    @Binding var errorMessage: String?
    @Binding var resetToken: Int
    let onComplete: (String) -> Void
    var onBiometric: (() -> Void)? = nil

    @State private var input = ""

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 20, weight: .bold))
                    .multilineTextAlignment(.center)
                Text(errorMessage ?? subtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(errorMessage == nil ? Color.secondary : Color.red)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            PinDots(length: length, filled: input.count)

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(1...9, id: \.self) { number in
                    digitButton(String(number))
                }

                biometricKey

                digitButton("0")

                deleteKey
            }
            .frame(maxWidth: 300)
        }
        .onChange(of: resetToken) { _, _ in
            input = ""
        }
    }

    // MARK: - Keys

    private func digitButton(_ digit: String) -> some View {
        Button {
            append(digit)
        } label: {
            Text(digit)
                .font(.system(size: 25, weight: .medium, design: .rounded))
                .foregroundStyle(.primary)
                .frame(width: 68, height: 68)
                .background(Circle().fill(Color(uiColor: .secondarySystemGroupedBackground)))
                .overlay(Circle().strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(digit)
    }

    @ViewBuilder
    private var biometricKey: some View {
        if biometricEnabled, let onBiometric {
            Button {
                Haptics.tap()
                onBiometric()
            } label: {
                Image(systemName: biometricSymbol)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(.orange)
                    .frame(width: 68, height: 68)
                    .background(Circle().fill(Color.orange.opacity(0.12)))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("Unlock with biometrics"))
        } else {
            Color.clear
                .frame(width: 68, height: 68)
        }
    }

    private var deleteKey: some View {
        Button {
            guard !input.isEmpty else { return }
            input.removeLast()
            Haptics.tap()
        } label: {
            Image(systemName: "delete.left")
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 68, height: 68)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.t("Delete"))
    }

    private func append(_ digit: String) {
        guard input.count < length else { return }
        if errorMessage != nil { errorMessage = nil }
        input.append(digit)
        Haptics.tap()
        if input.count == length {
            let pin = input
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                onComplete(pin)
            }
        }
    }
}

/// The row of dots showing how many digits have been typed.
struct PinDots: View {
    let length: Int
    let filled: Int

    var body: some View {
        HStack(spacing: 16) {
            ForEach(0..<length, id: \.self) { index in
                if index < filled {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 13, height: 13)
                } else {
                    Circle()
                        .strokeBorder(Color.primary.opacity(0.25), lineWidth: 1.5)
                        .frame(width: 13, height: 13)
                }
            }
        }
        .animation(.easeInOut(duration: 0.12), value: filled)
    }
}
