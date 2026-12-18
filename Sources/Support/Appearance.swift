import SwiftUI
import UIKit

/// Appearance: follow the system, or pin light / dark. The pinned choice is remembered.
enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return L10n.t("Follow system")
        case .light: return L10n.t("Day")
        case .dark: return L10n.t("Night")
        }
    }

    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// One shared appearance state: change it once and every screen and sheet follows.
@MainActor
final class AppearanceStore: ObservableObject {
    static let shared = AppearanceStore()

    static let defaultsKey = "snapbox.appearance"

    private let defaults: UserDefaults

    @Published private(set) var mode: AppAppearance = .system

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.string(forKey: Self.defaultsKey) ?? ""
        mode = AppAppearance(rawValue: stored) ?? .system
    }

    var colorScheme: ColorScheme? { mode.colorScheme }

    func select(_ next: AppAppearance) {
        guard next != mode else { return }
        mode = next
        defaults.set(next.rawValue, forKey: Self.defaultsKey)
    }

    /// One-tap ☀️ / 🌙: when it is dark switch to day, otherwise switch to night.
    func toggle(currentlyDark: Bool) {
        select(currentlyDark ? .light : .dark)
    }
}

/// Applies the chosen appearance to a layer (main window and every sheet share it).
private struct AppearanceModifier: ViewModifier {
    @ObservedObject private var appearance = AppearanceStore.shared

    func body(content: Content) -> some View {
        content.preferredColorScheme(appearance.colorScheme)
    }
}

extension View {
    func appAppearance() -> some View {
        modifier(AppearanceModifier())
    }
}

/// ☀️ / 🌙 in the top bar: shows a moon while light, a sun while dark.
struct ThemeToggleButton: View {
    var size: CGFloat = 34

    @EnvironmentObject private var appearance: AppearanceStore
    @Environment(\.colorScheme) private var colorScheme

    private var isDark: Bool {
        switch appearance.mode {
        case .dark: return true
        case .light: return false
        case .system: return colorScheme == .dark
        }
    }

    var body: some View {
        Button {
            appearance.toggle(currentlyDark: isDark)
            Haptics.tap()
        } label: {
            Image(systemName: isDark ? "sun.max.fill" : "moon.fill")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(isDark ? Color(hex: "F2B45F") : Color.secondary)
                .frame(width: size, height: size)
                .background(
                    Circle().fill(Color(uiColor: .secondarySystemGroupedBackground))
                )
                .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isDark ? L10n.t("Switch to light mode") : L10n.t("Switch to dark mode"))
    }
}

/// Settings: the three-way choice as three chips.
struct AppearancePicker: View {
    var tint: Color = .orange

    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        HStack(spacing: 8) {
            ForEach(AppAppearance.allCases) { mode in
                chip(mode)
            }
        }
    }

    private func chip(_ mode: AppAppearance) -> some View {
        let isOn = appearance.mode == mode
        return Button {
            appearance.select(mode)
            Haptics.tap()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: mode.symbol)
                    .font(.system(size: 13, weight: .semibold))
                Text(mode.label)
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .foregroundStyle(isOn ? Color.white : Color.primary)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isOn ? tint : Color(uiColor: .tertiarySystemFill))
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mode.label)
    }
}

/// Small shared feedback so taps feel physical.
enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
