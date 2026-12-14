import Foundation

/// A hand-picked slice of SF Symbols that reads well at icon size.
enum SymbolCatalog {
    static let all: [String] = [
        "globe", "sparkles", "wand.and.stars", "brain.head.profile",
        "bubble.left.and.bubble.right", "text.bubble", "at", "paperplane",
        "chart.line.uptrend.xyaxis", "chart.bar.xaxis", "chart.pie",
        "bitcoinsign.circle", "dollarsign.circle", "creditcard", "building.columns",
        "wallet.pass", "shield.lefthalf.filled", "lock.shield",
        "hexagon", "circle.hexagongrid", "cube", "shippingbox", "tray.full",
        "square.grid.2x2", "rectangle.stack", "arrow.left.arrow.right",
        "magnifyingglass", "link", "safari", "bolt", "flame", "crown",
        "play.rectangle", "video", "music.note", "headphones", "gamecontroller",
        "book", "newspaper", "doc.text", "folder", "checklist", "calendar", "clock",
        "camera", "photo", "map", "airplane", "cart", "bag", "tag",
        "cpu", "cloud", "terminal", "chevron.left.forwardslash.chevron.right",
        "star", "heart", "lightbulb", "person.2"
    ]

    /// 免费版可用的图标数量，其余属于 Pro。
    static let freeCount = 30

    static func isFree(_ symbolName: String) -> Bool {
        guard let index = all.firstIndex(of: symbolName) else { return true }
        return index < freeCount
    }
}
