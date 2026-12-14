import SwiftUI

/// The drawer a light-weight web app lives in.
enum ShortcutCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case ai
    case web3
    case tools
    case social
    case reading
    case finance
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ai: return "AI 工具"
        case .web3: return "Web3"
        case .tools: return "效率工具"
        case .social: return "社交资讯"
        case .reading: return "阅读"
        case .finance: return "金融行情"
        case .custom: return "自定义"
        }
    }

    var symbolName: String {
        switch self {
        case .ai: return "sparkles"
        case .web3: return "hexagon"
        case .tools: return "wrench.and.screwdriver"
        case .social: return "bubble.left.and.bubble.right"
        case .reading: return "book"
        case .finance: return "chart.line.uptrend.xyaxis"
        case .custom: return "square.grid.2x2"
        }
    }

    /// Categories the user can pick in the editor, custom last.
    static var selectable: [ShortcutCategory] { allCases }
}
