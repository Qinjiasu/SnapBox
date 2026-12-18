import Foundation

/// The single entry point for every user-facing string.
///
/// Keys are the source text written in code; translations live in
/// `Resources/zh-Hans.lproj/Localizable.strings` and `Resources/en.lproj/Localizable.strings`.
/// A key with no translation falls back to a readable value instead of an empty label.
enum L10n {
    /// Whether the interface is currently Chinese (follows the system / iOS in-app language).
    static var isChinese: Bool {
        let preferred = Bundle.main.preferredLocalizations.first
            ?? Locale.preferredLanguages.first
            ?? "zh-Hans"
        return preferred.lowercased().hasPrefix("zh")
    }

    static var languageLabel: String { isChinese ? "中文" : "English" }

    static func t(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: .main, value: key, comment: "")
    }

    static func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), arguments: args)
    }
}
