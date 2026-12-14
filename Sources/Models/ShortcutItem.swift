import Foundation

/// One light-weight web app in the box: a title, an address, an icon and a colour.
struct ShortcutItem: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var title: String
    var urlString: String
    var category: ShortcutCategory
    var symbolName: String
    var colorHex: String
    var isBuiltIn: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         title: String,
         urlString: String,
         category: ShortcutCategory = .custom,
         symbolName: String = "globe",
         colorHex: String = BrandPalette.all[0].hex,
         isBuiltIn: Bool = false,
         createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.category = category
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.isBuiltIn = isBuiltIn
        self.createdAt = createdAt
    }

    /// The address as a web URL, or nil when the text cannot be opened.
    var resolvedURL: URL? { Self.normalizedURL(from: urlString) }

    var displayHost: String {
        guard let host = resolvedURL?.host else { return urlString }
        if host.hasPrefix("www.") {
            return String(host.dropFirst(4))
        }
        return host
    }

    /// Accepts "example.com", "www.example.com" and full URLs; only http(s) survives.
    static func normalizedURL(from raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(" ") else { return nil }
        let candidate = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: candidate),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host,
              host.contains(".") else {
            return nil
        }
        return url
    }
}
