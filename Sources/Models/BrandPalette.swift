import Foundation

/// One selectable icon colour.
struct BrandColor: Identifiable, Hashable, Sendable {
    let hex: String
    let name: String

    var id: String { hex }
}

enum BrandPalette {
    static let all: [BrandColor] = [
        BrandColor(hex: "#F08A24", name: "琥珀"),
        BrandColor(hex: "#E4453A", name: "赤榴"),
        BrandColor(hex: "#D64BA0", name: "品红"),
        BrandColor(hex: "#7B57E0", name: "紫罗兰"),
        BrandColor(hex: "#3C7BF0", name: "晴蓝"),
        BrandColor(hex: "#22A6C4", name: "湖青"),
        BrandColor(hex: "#1FA971", name: "松绿"),
        BrandColor(hex: "#8B8F2E", name: "橄榄"),
        BrandColor(hex: "#6B7280", name: "石墨"),
        BrandColor(hex: "#1F2937", name: "夜墨")
    ]

    static let fallbackHex = "#F08A24"

    /// 免费版可用的配色数量，其余属于 Pro。
    static let freeCount = 5

    static func color(for hex: String) -> BrandColor {
        all.first { $0.hex.caseInsensitiveCompare(hex) == .orderedSame } ?? all[0]
    }

    static func isFree(_ color: BrandColor) -> Bool {
        guard let index = all.firstIndex(of: color) else { return true }
        return index < freeCount
    }
}
